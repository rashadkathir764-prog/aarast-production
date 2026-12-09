// a12 «الحجوزات», read only (B-40). The drawn «الخلافات» card and its
// actions are the «ما صار» reports of B-22, which are not built, so the page
// lists the bookings with their filters and opens one: the day, the two
// sides, who ended it and why. No amount, offer or payment is shown: أعرست
// keeps no money, and the customer's money is his.
import { useCallback, useEffect, useRef, useState } from 'react';
import { getBooking, getBookings, type AdminBooking } from './api';
import { getProviders, type ProviderApplication } from '../providers/api';
import {
  DeskButton,
  DeskHeader,
  DeskNote,
  DeskPager,
  DeskRetry,
  DeskTable,
  Panel,
  Tag,
  TwoLine,
} from '../../design_system/Desk';
import { everyPage } from '../../platform/api/query';
import { countWords } from '../../platform/i18n/countWords';
import { dayMonth } from '../../platform/i18n/deskTime';

const GUESTS = {
  one: 'ضيف واحد',
  two: 'ضيفان',
  few: 'ضيوف',
  many: 'ضيفًا',
  hundred: 'ضيف',
};

type Page = {
  items: AdminBooking[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;
};

type Filters = { providerId: string; status: string; from: string; to: string };

const NO_FILTERS: Filters = { providerId: '', status: '', from: '', to: '' };

/**
 * B-22: why the provider said it did not happen, in the desk's words (the
 * provider's own sheet says them in the first person). A reason the desk
 * does not know yet is shown as it came.
 */
const NOT_HAPPENED_REASONS: Record<string, string> = {
  CUSTOMER_NO_SHOW: 'العرس لم يتمّ في موعده',
  WE_DID_NOT_ATTEND: 'لم يتمكّن المزوّد من الحضور',
  FORCE_MAJEURE: 'ظرف قاهر',
  OFFICIAL_DECISION: 'قرار رسمي',
};

export function notHappenedReasonLabel(reason: string): string {
  return NOT_HAPPENED_REASONS[reason] ?? reason;
}

/** The booking's state as the desk says it. */
export function bookingStateLabel(booking: AdminBooking): {
  label: string;
  tone: 'green' | 'saffron' | 'coral' | 'muted' | 'teal';
} {
  switch (booking.lifecycleStatus) {
    case 'REQUESTED':
      return { label: 'ينتظر المزوّد', tone: 'saffron' };
    case 'CONFIRMED':
      return { label: 'مؤكد', tone: 'green' };
    case 'COMPLETED':
      return { label: 'اكتمل', tone: 'teal' };
    // B-22: the provider reported «ما صار»; the desk reviews its reason.
    case 'NOT_HAPPENED':
      return { label: 'لم يتمّ', tone: 'coral' };
    case 'DECLINED':
      return { label: 'اعتذر المزوّد', tone: 'muted' };
    case 'CANCELLED':
      return {
        label: booking.cancelledBy === 'PROVIDER' ? 'ألغاه المزوّد' : 'ألغاه العميل',
        tone: 'coral',
      };
    case 'EXPIRED':
      // Stored EXPIRED is the provider's suspension (B-42); a request whose
      // day passed unanswered is still REQUESTED and only reads EXPIRED.
      return booking.status === 'REQUESTED'
        ? { label: 'مرّ يومه ولم يردّ المزوّد', tone: 'muted' }
        : { label: 'انتهى مع إيقاف المزوّد', tone: 'muted' };
    default:
      // A state the desk does not know yet is shown, never a broken page.
      return { label: String(booking.lifecycleStatus), tone: 'muted' };
  }
}

function endedLine(booking: AdminBooking): string | null {
  if (booking.lifecycleStatus === 'NOT_HAPPENED' && booking.notHappenedAt) {
    return `سجّل المزوّد أنه لم يتمّ ${dayMonth(booking.notHappenedAt)}`;
  }
  const at = booking.cancelledAt ?? booking.declinedAt ?? booking.expiredAt;
  if (!at) return null;
  const who =
    booking.status === 'DECLINED'
      ? 'اعتذر المزوّد'
      : booking.status === 'EXPIRED'
        ? 'انتهى حين أُوقف المزوّد'
        : booking.cancelledBy === 'PROVIDER'
          ? 'ألغاه المزوّد'
          : 'ألغاه العميل';
  return `${who} ${dayMonth(at)}`;
}

export function BookingsPage() {
  const [filters, setFilters] = useState<Filters>(NO_FILTERS);
  const [page, setPage] = useState(1);
  const [result, setResult] = useState<Page | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [providers, setProviders] = useState<ProviderApplication[]>([]);
  const [open, setOpen] = useState<AdminBooking | null>(null);
  const [openError, setOpenError] = useState<string | null>(null);

  // RA-AD-16: the server refuses «من يوم» after «إلى يوم»; the desk says so
  // itself rather than asking. ISO days compare as text.
  const backwards = filters.from !== '' && filters.to !== '' && filters.from > filters.to;
  // RA-AD-19: by value; the reset makes a new object equal to NO_FILTERS.
  const filtered = Object.values(filters).some((value) => value !== '');

  // Review 2026-12-09: on a slow line an older answer landed after a newer
  // one and replaced the list, or reopened a booking he had closed. Only the
  // latest list request, and the booking still open, are written.
  const listRequest = useRef(0);
  const openRequest = useRef<string | null>(null);

  const load = useCallback(async () => {
    const asked = ++listRequest.current;
    setError(null);
    if (filters.from !== '' && filters.to !== '' && filters.from > filters.to) return;
    try {
      const next = await getBookings({
        providerId: filters.providerId || undefined,
        status: filters.status || undefined,
        from: filters.from || undefined,
        to: filters.to || undefined,
        page,
        limit: 20,
      });
      if (asked === listRequest.current) setResult(next);
    } catch (value) {
      if (asked !== listRequest.current) return;
      setError(value instanceof Error ? value.message : 'لم نتمكن من تحميل الحجوزات.');
    }
  }, [filters, page]);

  useEffect(() => {
    void load();
  }, [load]);

  // RA-AD-18: an approved provider is active or suspended, the list the
  // server gives with no status; all of it, so the suspended one behind
  // «انتهى مع إيقاف المزود» can be picked too.
  useEffect(() => {
    everyPage((page, limit) => getProviders({ page, limit }))
      .then((list) =>
        setProviders([...list.items].sort((a, b) => a.businessName.localeCompare(b.businessName, 'ar'))),
      )
      .catch(() => setProviders([]));
  }, []);

  function filter(next: Partial<Filters>) {
    setFilters((current) => ({ ...current, ...next }));
    setPage(1);
    setResult(null);
  }

  async function show(booking: AdminBooking) {
    openRequest.current = booking.id;
    setOpen(booking);
    setOpenError(null);
    try {
      const read = await getBooking(booking.id);
      if (openRequest.current === booking.id) setOpen(read);
    } catch (value) {
      if (openRequest.current !== booking.id) return;
      setOpenError(value instanceof Error ? value.message : 'لم نتمكن من قراءة الحجز.');
    }
  }

  function close() {
    openRequest.current = null;
    setOpen(null);
  }

  return (
    <section>
      <DeskHeader
        title="الحجوزات"
        sub="أعرست لا يمسك أموالًا: نرى الحجز ومن أنهاه ولماذا، دون مبالغ"
        actions={
          filtered ? (
            <DeskButton tone="soft" onClick={() => filter(NO_FILTERS)}>
              كل الحجوزات
            </DeskButton>
          ) : null
        }
      />
      <div className="desk-row" role="search" style={{ alignItems: 'flex-end' }}>
        <label className="desk-field">
          المزوّد
          <select
            aria-label="المزوّد"
            value={filters.providerId}
            onChange={(event) => filter({ providerId: event.target.value })}
          >
            <option value="">كل المزوّدين</option>
            {providers.map((provider) => (
              <option key={provider.id} value={provider.id}>
                {provider.status === 'SUSPENDED' ? `${provider.businessName} (موقوف)` : provider.businessName}
              </option>
            ))}
          </select>
        </label>
        <label className="desk-field">
          الحالة
          <select
            aria-label="الحالة"
            value={filters.status}
            onChange={(event) => filter({ status: event.target.value })}
          >
            <option value="">الكل</option>
            <option value="REQUESTED">ينتظر المزوّد</option>
            <option value="CONFIRMED">مؤكد</option>
            <option value="COMPLETED">اكتمل</option>
            <option value="NOT_HAPPENED">لم يتمّ</option>
            <option value="DECLINED">اعتذر المزوّد</option>
            <option value="CANCELLED">ملغى</option>
            <option value="EXPIRED">انتهى بلا تأكيد</option>
          </select>
        </label>
        <label className="desk-field">
          من يوم
          <input
            type="date"
            aria-label="من يوم"
            value={filters.from}
            onChange={(event) => filter({ from: event.target.value })}
          />
        </label>
        <label className="desk-field">
          إلى يوم
          <input
            type="date"
            aria-label="إلى يوم"
            value={filters.to}
            min={filters.from || undefined}
            onChange={(event) => filter({ to: event.target.value })}
          />
        </label>
      </div>
      {open ? (
        <Panel border="teal">
          <TwoLine
            main={`${open.provider.businessName} مع ${open.customer.name ?? 'العميل'}`}
            sub={[
              dayMonth(`${open.eventDate}T12:00:00Z`),
              ...(open.guestCount ? [`${countWords(open.guestCount, GUESTS)} تقريبًا`] : []),
              `طلبه ${dayMonth(open.requestedAt)}`,
              ...(open.confirmedAt ? [`أكّده المزوّد ${dayMonth(open.confirmedAt)}`] : []),
            ].join(' · ')}
          />
          <p>
            <Tag tone={bookingStateLabel(open).tone}>{bookingStateLabel(open).label}</Tag>{' '}
            {endedLine(open) ?? ''}
          </p>
          {open.note ? <p>السبب: «{open.note}»</p> : null}
          {open.notHappenedReason ? <p>السبب: {notHappenedReasonLabel(open.notHappenedReason)}</p> : null}
          {openError ? <DeskNote tone="coral">{openError}</DeskNote> : null}
          <DeskButton tone="soft" onClick={close}>
            أغلق
          </DeskButton>
        </Panel>
      ) : null}
      {backwards ? <DeskNote tone="coral">«من يوم» بعد «إلى يوم»: غيّر أحدهما.</DeskNote> : null}
      {error ? <DeskRetry message={error} onRetry={() => void load()} /> : null}
      {result === null && !error && !backwards ? <DeskNote>لحظة، نحمّل الحجوزات…</DeskNote> : null}
      {result && result.items.length === 0 ? (
        <Panel>
          <DeskNote>لا حجز بهذه التصفية.</DeskNote>
        </Panel>
      ) : null}
      {result && result.items.length > 0 ? (
        <>
          <DeskTable
            caption="الحجوزات"
            columns={[
              { label: 'الحجز', flex: 4 },
              { label: 'المزوّد', flex: 3 },
              { label: 'اليوم', flex: 2 },
              { label: 'الحالة', flex: 2 },
            ]}
            rows={result.items}
            rowKey={(booking) => booking.id}
            onRowClick={(booking) => void show(booking)}
            rowLabel={(booking) =>
              `حجز ${booking.customer.name ?? 'العميل'} مع ${booking.provider.businessName}`
            }
            renderRow={(booking) => {
              const state = bookingStateLabel(booking);
              return [
                <TwoLine
                  key="b"
                  main={booking.customer.name ?? 'العميل'}
                  sub={endedLine(booking) ?? undefined}
                />,
                booking.provider.businessName,
                dayMonth(`${booking.eventDate}T12:00:00Z`),
                <Tag key="s" tone={state.tone}>
                  {state.label}
                </Tag>,
              ];
            }}
          />
          <DeskPager
            page={result.page}
            limit={result.limit}
            total={result.total}
            totalPages={result.totalPages}
            onPageChange={setPage}
          />
        </>
      ) : null}
    </section>
  );
}
