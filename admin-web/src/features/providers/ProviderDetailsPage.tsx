// a06 «تفاصيل مزود» and its suspension. «حجوزات جاية» waits for B-40 and
// «بلاغات» for A-21; the server counts every quote request, so the card says
// «طلبات العروض». The suspension window keeps only what the server does
// today: the two lines about bookings and open requests wait for B-42.
// D157: «تغيير القسم» for an approved provider sits with the decisions.
import { useCallback, useEffect, useState } from 'react';
import { useParams } from 'react-router-dom';
import { getProvider, type ProviderApplication, type ProviderCategoryProjection } from './api';
import { ProviderDecisions, providerStatusWord } from './providerHelpers';
import { ProviderCategoryChange } from './ProviderCategoryChange';
import {
  DeskHeader,
  DeskNote,
  DeskRetry,
  Stat,
  StatRow,
  grouped,
} from '../../design_system/Desk';
import { countWords } from '../../platform/i18n/countWords';
import { monthName } from '../../platform/i18n/deskTime';

const REVIEWS = {
  one: 'تقييم واحد',
  two: 'تقييمان',
  few: 'تقييمات',
  many: 'تقييمًا',
  hundred: 'تقييم',
};

export function ProviderDetailsPage({
  getCategories,
}: {
  /** The catalog's categories, handed in by the app (the providers feature does not read the catalog). */
  getCategories: () => Promise<ProviderCategoryProjection[]>;
}) {
  const { id = '' } = useParams();
  const [provider, setProvider] = useState<ProviderApplication | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setError(null);
    try {
      setProvider(await getProvider(id));
    } catch (value) {
      setError(value instanceof Error ? value.message : 'لم نتمكن من تحميل المزوّد.');
    }
  }, [id]);

  useEffect(() => {
    void load();
  }, [load]);

  if (!provider) {
    return error ? <DeskRetry message={error} onRetry={() => void load()} /> : <DeskNote>لحظة، نحمّل المزوّد…</DeskNote>;
  }

  const since = provider.reviewedAt ?? provider.createdAt;
  const sub = [
    provider.primaryCategory?.nameAr,
    provider.city?.nameAr,
    `${providerStatusWord(provider.status)} من ${monthName(since)}`,
  ]
    .filter(Boolean)
    .join(' · ');

  return (
    <section>
      <DeskHeader
        title={provider.businessName}
        sub={sub}
        // RA-AD-17: the server keeps the newest decision's notes only, so a
        // new «اطلب تعديل» carries the field notes he reads now.
        actions={
          <>
            <ProviderDecisions provider={provider} fieldNotes={provider.fieldNotes ?? []} onChanged={load} />
            <ProviderCategoryChange provider={provider} getCategories={getCategories} onChanged={load} />
          </>
        }
      />
      {error ? <DeskRetry message={error} onRetry={() => void load()} /> : null}
      <StatRow>
        <Stat value={grouped(provider.quoteRequestsCount)} label="طلبات العروض" />
        <Stat
          value={provider.ratingCount ? Number(provider.ratingAverage).toFixed(1) : '—'}
          label="التقييم"
          sub={provider.ratingCount ? countWords(provider.ratingCount, REVIEWS) : undefined}
        />
      </StatRow>
    </section>
  );
}
