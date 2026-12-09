// n07 «صور تحتاج مراجعة» (D62). Every new portfolio photo waits here, the oldest first; the
// moderation team approves it («سليمة») or refuses it with its reason
// («شِل»), and the provider is told either way. A women's-album photo is
// approved only after the reviewer confirms it shows no faces. Not built
// (recorded): the drawn automatic face hints («آلي: وجه واضح») and the
// brides' reports («بلاغ من عروسة»), which have no source; the drawn
// two-hour promise; the search box.
import { useCallback, useEffect, useState } from 'react';
import { decidePortfolioPhoto, getPortfolioPhotos, type PortfolioPhoto } from './api';
import { AdminPermission, Can } from '../auth/api';
import { ConfirmDialog } from '../../design_system/ConfirmDialog';
import {
  DeskHeader,
  DeskNote,
  DeskPager,
  DeskPhotoImage,
  DeskRetry,
  Panel,
  SoftAction,
} from '../../design_system/Desk';
import { pageToShow } from '../../platform/api/query';

type Page = {
  items: PortfolioPhoto[];
  page: number;
  limit: number;
  total: number;
  totalPages: number;
};

export function PhotosPage() {
  const [page, setPage] = useState(1);
  const [result, setResult] = useState<Page | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);
  // A photo the reviewer could not see is not approved: «سليمة» said yes to
  // an empty frame (seen in the browser, 2026-12-06). Refusing stays open.
  const [unseen, setUnseen] = useState<ReadonlySet<string>>(new Set());
  // And one still loading is not seen either: «سليمة» waits for the image
  // to be drawn, not only for it not to have failed (review, 2026-12-09).
  const [drawn, setDrawn] = useState<ReadonlySet<string>>(new Set());

  const load = useCallback(async () => {
    setError(null);
    try {
      const next = await getPortfolioPhotos({ status: 'PENDING', page, limit: 24 });
      // RA-AD-12: past the last page after its last photo was decided.
      const shown = pageToShow(page, next.totalPages);
      if (shown !== page) {
        setPage(shown);
        return;
      }
      setResult(next);
    } catch (value) {
      setError(value instanceof Error ? value.message : 'لم نتمكن من تحميل الصور.');
    }
  }, [page]);

  useEffect(() => {
    void load();
  }, [load]);

  async function approve(photo: PortfolioPhoto) {
    setBusyId(photo.id);
    setActionError(null);
    try {
      await decidePortfolioPhoto(photo.id, { decision: 'APPROVE' });
      await load();
    } catch (value) {
      setActionError(value instanceof Error ? value.message : 'لم نتمكن من قبول الصورة.');
    } finally {
      setBusyId(null);
    }
  }

  async function decide(photo: PortfolioPhoto, decision: Parameters<typeof decidePortfolioPhoto>[1]) {
    setActionError(null);
    await decidePortfolioPhoto(photo.id, decision);
    await load();
  }

  return (
    <section>
      <DeskHeader title="صور تحتاج مراجعة" sub="كل صورة جديدة في معارض المزوّدين · الأقدم أولًا" />
      {error ? <DeskRetry message={error} onRetry={() => void load()} /> : null}
      {actionError ? (
        // RA-AD-18: trying again starts clean.
        <DeskRetry
          message={actionError}
          onRetry={() => {
            setActionError(null);
            void load();
          }}
        />
      ) : null}
      {result === null && !error ? <DeskNote>لحظة، نحمّل الصور…</DeskNote> : null}
      {result && result.items.length === 0 ? (
        <Panel>
          <DeskNote>لا صور تنتظر المراجعة.</DeskNote>
        </Panel>
      ) : null}
      {result && result.items.length > 0 ? (
        <>
          <ul className="desk-photos" aria-label="صور تحتاج مراجعة">
            {result.items.map((photo) => {
              const broken = !photo.imageUrl || unseen.has(photo.id);
              const notSeen = broken || !drawn.has(photo.id);
              return (
              <li key={photo.id} className="desk-photo">
                <DeskPhotoImage
                  src={photo.imageUrl}
                  alt={`صورة من معرض ${photo.provider.businessName}`}
                  onBroken={() => setUnseen((ids) => new Set(ids).add(photo.id))}
                  onLoaded={() =>
                    setDrawn((ids) => (ids.has(photo.id) ? ids : new Set(ids).add(photo.id)))
                  }
                />
                {broken ? (
                  <DeskNote tone="coral">لم تظهر الصورة. أعد فتح الصفحة قبل أن تقبلها.</DeskNote>
                ) : null}
                <strong>
                  {photo.album ? `${photo.provider.businessName} · ${photo.album}` : photo.provider.businessName}
                </strong>
                <small className={photo.forWomen ? 'desk-photo__flag' : undefined}>
                  {photo.forWomen ? 'للعرائس فقط · أكّد المزوّد: بلا وجوه' : 'للعرسان والعرائس'}
                </small>
                <Can permission={AdminPermission.REVIEWS_WRITE}>
                  <span className="desk-actions">
                    <ConfirmDialog                      title={`حذف صورة من معرض ${photo.provider.businessName}`}
                      effects={[
                        'لا تظهر الصورة لأحد، وتُحذف من التخزين.',
                        'يصل إلى المزوّد أنها حُذفت، مع السبب الذي تكتبه.',
                      ]}
                      needsNote
                      noteMaxLength={400} // AdminPortfolioDecisionDto.reason
                      noteLabel="لماذا حُذفت؟ (يقرؤه المزوّد)"
                      confirmLabel="احذف"
                      confirmTone="coral"
                      trigger={<SoftAction tone="coral">احذف</SoftAction>}
                      onConfirm={(reason) => decide(photo, { decision: 'REJECT', reason })}
                    />
                    {photo.forWomen ? (
                      <ConfirmDialog                        title="صورة من «حفلات النساء»"
                        effects={[
                          'تأكدت أنها بلا أي وجه، ولا انعكاس وجه.',
                          'تظهر للعرائس فقط.',
                        ]}
                        confirmLabel="سليمة، بلا وجوه"
                        confirmTone="green"
                        trigger={
                          <SoftAction tone="green" disabled={notSeen}>
                            سليمة
                          </SoftAction>
                        }
                        onConfirm={() => decide(photo, { decision: 'APPROVE', noFacesChecked: true })}
                      />
                    ) : (
                      <SoftAction
                        tone="green"
                        disabled={notSeen || busyId === photo.id}
                        onClick={() => void approve(photo)}
                      >
                        سليمة
                      </SoftAction>
                    )}
                  </span>
                </Can>
              </li>
              );
            })}
          </ul>
          <DeskPager
            page={result.page}
            limit={result.limit}
            total={result.total}
            totalPages={result.totalPages}
            onPageChange={setPage}
          />
        </>
      ) : null}
      <DeskNote>لا تظهر الصورة للعرسان حتى تُراجَع. ويصل إلى المزوّد سبب حذفها.</DeskNote>
    </section>
  );
}
