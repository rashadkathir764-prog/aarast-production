import type { ReactNode } from 'react';
import {
  activateProvider,
  approveProvider,
  rejectProvider,
  requestProviderChanges,
  setProviderVerified,
  suspendProvider,
  type ProviderApplication,
  type ProviderFieldNote,
} from './api';

const NOTED_FIELDS = {
  one: 'الحقل',
  two: 'الحقلين',
  few: 'حقول',
  many: 'حقلًا',
  hundred: 'حقل',
};

function fieldNotesWord(count: number): string {
  const word = count === 1 ? 'ملاحظتك' : 'ملاحظاتك';
  return `${word} على ${countWords(count, NOTED_FIELDS)}`;
}
import { ConfirmDialog } from '../../design_system/ConfirmDialog';
import { DeskButton, Tag } from '../../design_system/Desk';
import { ApiError } from '../../platform/api/client';
import { countWords } from '../../platform/i18n/countWords';
import { AdminPermission, Can } from '../auth/api';

/**
 * What the reviewer reads, and does next, when the server refuses a
 * provider action for a known reason. The API client keeps the server's
 * code on the error and leaves its meaning to the pages that act on it;
 * every provider page reads it here.
 */
const PROVIDER_ERROR_MESSAGES: Record<string, string> = {
  PROVIDER_PHONE_TAKEN: 'هذا الرقم مسجّل لمزوّد آخر. ابحث عنه في القائمة بدل إضافته من جديد.',
  // B-12: a claim that can no longer be honoured.
  PROVIDER_CLAIM_LISTING_TAKEN: 'صار للملف صاحب، أو لم يعد نشطًا. ارفض الطلب.',
  PROVIDER_CLAIM_ACCOUNT_INACTIVE: 'حساب صاحب الطلب موقوف. ارفض الطلب.',
  PROVIDER_CLAIM_ACCOUNT_HAS_PROVIDER: 'لصاحب الطلب ملف مزوّد آخر. ارفض الطلب.',
  PROVIDER_CLAIM_PHONE_CHANGED:
    'تغيّر رقم صاحب الطلب ولم يعد رقم الملف نفسه. ارفض الطلب، ويمكنه أن يطلبه من جديد من رقم الملف.',
  PROVIDER_CLAIM_NOT_PENDING: 'حُسم هذا الطلب من قبل. حدّث الصفحة.',
  // D41 (B-10): approval needs an active service with its price.
  PROVIDER_SERVICE_REQUIRED:
    'ليست له خدمة نشطة بسعرها. اطلب منه تعديلًا يضيف خدمته وسعرها، ثم اعتمده.',
  // Q-59 (D127): and three work photos the team has not refused.
  PROVIDER_PHOTOS_REQUIRED:
    'ليست له 3 صور من عمله لم تُحذف. اطلب منه تعديلًا يضيف صورًا، ثم اعتمده.',
  // B-43: what a featured placement may cover.
  FEATURED_PROVIDER_UNCLAIMED: 'لم يستلم صاحبه هذا الملف، فلا يستقبل طلبات. لا نميّزه حتى يستلمه.',
  FEATURED_PROVIDER_NOT_ACTIVE: 'المزوّد غير نشط الآن. لا نميّز إلا مزوّدًا نشطًا.',
  FEATURED_PROVIDER_NOT_LISTED:
    'المزوّد لا يظهر للعرسان: ليست له خدمة مفعّلة. بعد أن يفعّل خدمة، فعّل له الظهور المميز.',
  FEATURED_PERIOD_OVERLAP: 'عنده ظهور مميز في الأيام نفسها. اجعل الجديد يبدأ بعد آخر يوم في الحالي.',
  FEATURED_PERIOD_START_PAST: 'لا نسجّل ظهورًا بتاريخ مضى. اجعله يبدأ اليوم أو بعده.',
  FEATURED_PERIOD_TOO_LONG: 'الظهور المميز سنة على الأكثر. سجّل سنة، وجدّدها لاحقًا.',
  FEATURED_PERIOD_INVALID: 'يجب أن يكون آخر يوم بعد يوم البداية، وألا يكون قد مضى.',
  FEATURED_PERIOD_FINISHED: 'انتهى هذا الظهور أو أُوقف من قبل. حدّث الصفحة.',
  // D157: what a change of an approved provider's category may do.
  PROVIDER_CATEGORY_CHANGE_PENDING: 'له طلب تغيير قسم ينتظر في «تعديلات الملفات». احسمه هناك أولًا.',
  PROVIDER_CATEGORY_UNCHANGED: 'هو في هذا القسم الآن. اختر قسمًا آخر.',
  PROVIDER_CATEGORY_UNAVAILABLE: 'هذا القسم لم يعد مفعّلًا. حدّث الصفحة واختر قسمًا آخر.',
  PROVIDER_CATEGORY_NOT_APPROVED: 'ملفه ليس معتمدًا الآن، فلا يتغير قسمه من هنا. حدّث الصفحة.',
  PROVIDER_CATEGORY_REASON_REQUIRED: 'اكتب السبب في 10 أحرف على الأقل.',
  PROVIDER_OWN_LISTING: 'هذا ملفك أنت، فلا تغيّره بنفسك. يغيّره زميل لك.',
};

export function providerErrorMessage(error: unknown, fallback = 'لم نتمكن من تنفيذ الطلب.'): string {
  if (error instanceof ApiError && error.code) {
    const known = PROVIDER_ERROR_MESSAGES[error.code];
    if (known) return known;
  }
  return error instanceof Error ? error.message : fallback;
}

/**
 * The server's lifecycle matrix: a refused profile leaves REJECTED only by
 * its provider reopening it (B-02), and the notes can be rewritten while the
 * provider is still fixing (B-01).
 */
export function providerActionVisibility(
  status: ProviderApplication['status'],
) {
  return {
    approve: ['PENDING', 'NEEDS_CHANGES'].includes(status),
    activate: status === 'SUSPENDED',
    requestChanges: ['PENDING', 'NEEDS_CHANGES'].includes(status),
    reject: ['PENDING', 'NEEDS_CHANGES'].includes(status),
    suspend: status === 'ACTIVE',
    // D157: past review only; an application moves its own category.
    changeCategory: ['ACTIVE', 'SUSPENDED'].includes(status),
  };
}

/** Verify is offered on an active provider; clearing the badge always is. */
export function providerVerificationAction(
  provider: Pick<ProviderApplication, 'status' | 'verifiedAt'>,
): 'verify' | 'unverify' | null {
  if (provider.verifiedAt) return 'unverify';
  return provider.status === 'ACTIVE' ? 'verify' : null;
}

const STATUS_TAGS: Record<string, { label: string; tone: 'green' | 'coral' | 'saffron' | 'sky' | 'muted' }> = {
  ACTIVE: { label: 'نشط', tone: 'green' },
  SUSPENDED: { label: 'موقوف', tone: 'coral' },
  PENDING: { label: 'جديد', tone: 'sky' },
  NEEDS_CHANGES: { label: 'يحتاج تعديل', tone: 'saffron' },
  REJECTED: { label: 'مرفوض', tone: 'muted' },
};

/** The provider's state as a design tag («نشط», «موقوف»…). */
export function ProviderStatusTag({ status }: { status: string }) {
  const tag = STATUS_TAGS[status] ?? { label: status, tone: 'muted' as const };
  return <Tag tone={tag.tone}>{tag.label}</Tag>;
}

/** The status word inside a sentence: «نشط من مارس». */
export function providerStatusWord(status: string): string {
  return STATUS_TAGS[status]?.label ?? status;
}

type Decision = {
  key: string;
  button: ReactNode;
  dialog: (trigger: ReactNode) => ReactNode;
};

/**
 * The decisions an admin with PROVIDERS_WRITE can take on a provider, as the
 * designs draw them (a04 review: «اطلب تعديل · اعتماد · رفض»; a06 details:
 * «إيقاف · إلغاء التوثيق»). Each confirms first and says only what the
 * server really does.
 */
export function ProviderDecisions({
  provider,
  fieldNotes = [],
  onChanged,
}: {
  provider: ProviderApplication;
  /** The notes written on the fields (a04), sent with «اطلب تعديل» (B-01). */
  fieldNotes?: ProviderFieldNote[];
  onChanged: () => Promise<void> | void;
}) {
  const actions = providerActionVisibility(provider.status);
  const verification = providerVerificationAction(provider);
  const name = provider.businessName;

  async function run(action: () => Promise<ProviderApplication>) {
    await action();
    await onChanged();
  }

  const decisions: Decision[] = [];
  if (actions.requestChanges) {
    decisions.push({
      key: 'changes',
      button: <DeskButton tone="saffron">اطلب تعديل</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`اطلب تعديل من ${name}`}
          effects={[
            'يبقى مخفيًا عن العرسان حتى يعدّل.',
            fieldNotes.length > 0
              ? `${fieldNotesWord(fieldNotes.length)} تظهر له بجانب الحقل نفسه.`
              : 'اكتب ملاحظة عامة هنا، أو اضغط «ملاحظة» على الحقل الذي يحتاج إلى تعديل.',
            provider.status === 'NEEDS_CHANGES'
              ? 'ما ترسله الآن يحل محل كل ملاحظاته: الملاحظة العامة هنا، وملاحظات الحقول بجانب كل حقل. ما تحذفه لا يصله.'
              : 'حين يصلح ما طُلب ويرسل التعديل، يعود إلى قائمة «أُعيد إرسالها».',
          ]}
          needsNote
          noteMaxLength={2000} // AdminRequestChangesDto.note
          noteRequired={fieldNotes.length === 0}
          noteLabel="ملاحظة عامة (تصل إلى المزوّد)"
          // While he fixes, the box opens with the note he reads now, so
          // sending replaces what the reviewer sees (B-01).
          initialNote={provider.status === 'NEEDS_CHANGES' ? (provider.reviewNote ?? '') : ''}
          describeError={(error) => providerErrorMessage(error)}
          confirmLabel="أرسل الملاحظات"
          confirmTone="saffron"
          trigger={trigger}
          onConfirm={(note) =>
            run(() => requestProviderChanges(provider.id, { note, fieldNotes }))
          }
        />
      ),
    });
  }
  if (actions.approve) {
    decisions.push({
      key: 'approve',
      button: <DeskButton tone="green">اعتماد</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`اعتماد ${name}`}
          effects={[
            'يظهر للعرسان في الدليل حين تكون عنده خدمة نشطة.',
            'يصله إشعار بأن طلبه قُبل.',
          ]}
          confirmLabel="اعتمد"
          confirmTone="green"
          trigger={trigger}
          describeError={(error) => providerErrorMessage(error)}
          onConfirm={() => run(() => approveProvider(provider.id))}
        />
      ),
    });
  }
  if (actions.reject) {
    decisions.push({
      key: 'reject',
      button: <DeskButton tone="white-coral">رفض</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`رفض ${name}`}
          effects={['لا يظهر للعرسان.', 'يصله السبب في إشعار.']}
          needsNote
          noteMaxLength={2000} // AdminReviewActionDto.reason
          noteLabel="السبب (يصل إلى المزوّد)"
          confirmLabel="ارفض"
          confirmTone="coral"
          trigger={trigger}
          onConfirm={(reason) => run(() => rejectProvider(provider.id, reason))}
        />
      ),
    });
  }
  if (actions.suspend) {
    decisions.push({
      key: 'suspend',
      button: <DeskButton tone="coral">إيقاف</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`إيقاف ${name}`}
          effects={[
            'يختفي من الدليل ولا تصله طلبات جديدة.',
            'يصله السبب، ويمكنه التواصل مع الدعم.',
          ]}
          needsNote
          noteMaxLength={2000} // AdminReviewActionDto.reason
          noteLabel="السبب (يصل إلى المزوّد)"
          confirmLabel="أوقف"
          confirmTone="coral"
          trigger={trigger}
          onConfirm={(reason) => run(() => suspendProvider(provider.id, reason))}
        />
      ),
    });
  }
  if (actions.activate) {
    decisions.push({
      key: 'activate',
      button: <DeskButton tone="teal">تفعيل</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`تفعيل ${name}`}
          effects={['يعود إلى الدليل ويستقبل طلبات.', 'يصله إشعار بأن حسابه عاد.']}
          confirmLabel="فعّله"
          trigger={trigger}
          onConfirm={() => run(() => activateProvider(provider.id))}
        />
      ),
    });
  }
  if (verification === 'verify') {
    decisions.push({
      key: 'verify',
      button: <DeskButton tone="soft">توثيق</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`توثيق ${name}`}
          effects={[
            'تأكد أنك راجعت السجل التجاري أو الهوية.',
            'تظهر علامة «موثّق» للعرسان.',
          ]}
          confirmLabel="وثّقه"
          confirmTone="green"
          trigger={trigger}
          onConfirm={() => run(() => setProviderVerified(provider.id, true))}
        />
      ),
    });
  }
  if (verification === 'unverify') {
    decisions.push({
      key: 'unverify',
      button: <DeskButton tone="soft">إلغاء التوثيق</DeskButton>,
      dialog: (trigger) => (
        <ConfirmDialog          title={`إلغاء توثيق ${name}`}
          effects={['تختفي علامة «موثّق» من ملفه.']}
          confirmLabel="ألغِ التوثيق"
          confirmTone="coral"
          trigger={trigger}
          onConfirm={() => run(() => setProviderVerified(provider.id, false))}
        />
      ),
    });
  }

  if (decisions.length === 0) return null;
  return (
    <Can permission={AdminPermission.PROVIDERS_WRITE}>
      {decisions.map((decision) => (
        <span key={decision.key} className="desk-contents">
          {decision.dialog(decision.button)}
        </span>
      ))}
    </Can>
  );
}
