import { BadRequestException } from '@nestjs/common';
import {
  parsePhoneNumberFromString,
  type NumberType,
  type PhoneNumber,
} from 'libphonenumber-js/max';

/**
 * D158: the one phone rule of the server, on Google's metadata
 * (libphonenumber-js, `max` for number patterns and types). A number written
 * with `+` or `00` is read in its own country; one without is read as Yemeni
 * and never in another country (NEW-924). Two kinds:
 *
 * - [normalizeRequired], a number that opens an account or reaches one
 *   (sign-in, codes, an invite to a number, a provider's claim): a valid
 *   number a WhatsApp code can reach, stored E.164.
 * - [normalizeOptional], a contact (a guest, a quote's number, a provider's
 *   WhatsApp): E.164 when it carries its code and is valid; otherwise what
 *   the server took before, in the form it stored before. An old phone's
 *   queue stops at a 4xx, and a guest saved that way is found again, so
 *   nothing taken before is refused or read as another number now.
 *
 * Every number stored before keeps its identity: a Yemeni mobile's key is
 * unchanged, and [lookupVariants] still finds the older stored forms.
 */
export class PhoneNormalizer {
  static normalizeRequired(value: string, field = 'phone'): string {
    const compact = this.compact(value, field);
    if (!compact) throw this.invalidPhone(field);
    const parsed = this.parse(compact);
    if (parsed?.isValid() && this.reachable(parsed.getType())) {
      return parsed.number;
    }
    // Today's Yemeni mobile (7 and eight digits) stays a way in where the
    // metadata does not list its prefix yet (74, 75, 76, 79): accounts made
    // with them keep signing in.
    const legacy = this.legacyNormalize(compact, field);
    if (legacy && /^\+9677\d{8}$/.test(legacy)) return legacy;
    throw this.invalidPhone(field);
  }

  static normalizeOptional(
    value: string | null | undefined,
    field = 'phone',
  ): string | null {
    const compact = this.compact(value, field);
    if (!compact) return null;
    if (this.hasCountryCode(compact)) {
      const parsed = this.parse(compact);
      if (parsed?.isValid()) return parsed.number;
    }
    return this.legacyNormalize(compact, field);
  }

  static areEquivalent(
    first: string | null | undefined,
    second: string | null | undefined,
  ): boolean {
    try {
      const firstNormalized = this.normalizeOptional(first);
      const secondNormalized = this.normalizeOptional(second);
      return Boolean(
        firstNormalized &&
          secondNormalized &&
          firstNormalized === secondNormalized,
      );
    } catch {
      return false;
    }
  }

  /**
   * The forms a number may be stored in from before: the Yemeni local forms
   * older databases hold, `00` and bare digits for another country, and the
   * national trunk zero once kept after a country code (`+44 0…`).
   */
  static lookupVariants(value: string): string[] {
    const normalized = this.normalizeRequired(value);
    const variants = new Set<string>([normalized]);

    if (normalized.startsWith('+967')) {
      const local = normalized.slice(4);
      variants.add(`00967${local}`);
      variants.add(`967${local}`);
      variants.add(`0${local}`);
      variants.add(local);
    } else if (normalized.startsWith('+')) {
      const digits = normalized.slice(1);
      variants.add(`00${digits}`);
      variants.add(digits);
      const parsed = this.parse(normalized);
      if (parsed) {
        variants.add(
          `+${parsed.countryCallingCode}0${parsed.nationalNumber}`,
        );
      }
    }

    return [...variants];
  }

  static toAsciiDigits(value: string): string {
    let result = '';
    for (const char of value) {
      const codePoint = char.codePointAt(0);
      if (codePoint !== undefined && codePoint >= 0x0660 && codePoint <= 0x0669) {
        result += String.fromCharCode(0x30 + codePoint - 0x0660);
      } else if (
        codePoint !== undefined &&
        codePoint >= 0x06f0 &&
        codePoint <= 0x06f9
      ) {
        result += String.fromCharCode(0x30 + codePoint - 0x06f0);
      } else {
        result += char;
      }
    }
    return result;
  }

  /** Digits with an optional `+` or `00`; null when nothing is written. */
  private static compact(
    value: string | null | undefined,
    field: string,
  ): string | null {
    const raw = value?.trim() ?? '';
    if (!raw) return null;
    const compact = this.toAsciiDigits(raw).replace(/[\s\-()]/g, '');
    if (!/^(?:\+|00)?[0-9]+$/.test(compact)) {
      throw this.invalidPhone(field);
    }
    return compact;
  }

  private static hasCountryCode(compact: string): boolean {
    return compact.startsWith('+') || compact.startsWith('00');
  }

  /** In its own country with a code; as Yemeni without one. */
  private static parse(compact: string): PhoneNumber | undefined {
    if (compact.startsWith('00')) {
      return parsePhoneNumberFromString(`+${compact.slice(2)}`);
    }
    if (compact.startsWith('+')) return parsePhoneNumberFromString(compact);
    return parsePhoneNumberFromString(compact, 'YE');
  }

  /** A type a WhatsApp code can reach; unknown is left to the channel. */
  private static reachable(type: NumberType): boolean {
    return (
      type === undefined ||
      type === 'MOBILE' ||
      type === 'FIXED_LINE_OR_MOBILE'
    );
  }

  /**
   * The rule the server applied before D158, kept only for what it stored:
   * contacts it took, and Yemeni mobiles the metadata does not list. The
   * guest migration 20260726030000 wrote the same rule in SQL.
   */
  private static legacyNormalize(compact: string, field: string): string {
    const digits = compact.replace(/^(?:\+|00)/, '');
    const yemeniLocal = this.yemeniLocalDigits(compact, digits);
    if (yemeniLocal) {
      return `+967${yemeniLocal}`;
    }

    if (this.looksLikeMalformedYemeniNumber(compact, digits)) {
      throw this.invalidPhone(field);
    }

    if (digits.length < 7 || digits.length > 15) {
      throw this.invalidPhone(field);
    }

    if (this.hasCountryCode(compact)) {
      return `+${digits}`;
    }

    return digits;
  }

  private static yemeniLocalDigits(
    compact: string,
    digits: string,
  ): string | null {
    let local: string | null = null;

    if (compact.startsWith('+967') || compact.startsWith('00967')) {
      local = digits.slice(3);
    } else if (digits.startsWith('967')) {
      local = digits.slice(3);
    } else if (digits.length === 10 && digits.startsWith('0')) {
      local = digits.slice(1);
    } else if (digits.length === 9) {
      local = digits;
    }

    return local?.length === 8 || local?.length === 9 ? local : null;
  }

  private static looksLikeMalformedYemeniNumber(
    compact: string,
    digits: string,
  ): boolean {
    return (
      compact.startsWith('+967') ||
      compact.startsWith('00967') ||
      digits.startsWith('967')
    );
  }

  private static invalidPhone(field: string): BadRequestException {
    return new BadRequestException(`${field} must be a valid phone number`);
  }
}
