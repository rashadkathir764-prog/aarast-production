// D157 «تغيير القسم»: the team moves an approved provider to another
// category, with a written reason the audit log keeps. The server allows it
// past review only (ACTIVE, SUSPENDED), never over his own waiting request
// for a category, and leaves his services where they are.
import { useState } from 'react';
import { ConfirmDialog } from '../../design_system/ConfirmDialog';
import { DeskButton } from '../../design_system/Desk';
import { AdminPermission, Can } from '../auth/api';
import {
  changeProviderCategory,
  type ProviderApplication,
  type ProviderCategoryProjection,
} from './api';
import { providerActionVisibility, providerErrorMessage } from './providerHelpers';

/** AdminProviderCategoryDto: the reason's shortest and longest. */
const REASON_MIN = 10;
const REASON_MAX = 2000;

export function ProviderCategoryChange({
  provider,
  getCategories,
  onChanged,
}: {
  provider: ProviderApplication;
  getCategories: () => Promise<ProviderCategoryProjection[]>;
  onChanged: () => Promise<void> | void;
}) {
  const [categories, setCategories] = useState<ProviderCategoryProjection[] | null>(null);
  const [loadFailed, setLoadFailed] = useState(false);
  const [categoryId, setCategoryId] = useState('');

  if (!providerActionVisibility(provider.status).changeCategory) return null;

  async function load() {
    setCategoryId('');
    if (categories) return;
    setLoadFailed(false);
    try {
      setCategories(await getCategories());
    } catch {
      setLoadFailed(true);
    }
  }

  // The active ones he can move to: not the one he is in now.
  const choices = (categories ?? []).filter(
    (category) => category.isActive && category.id !== provider.primaryCategory?.id,
  );

  return (
    <Can permission={AdminPermission.PROVIDERS_WRITE}>
      <ConfirmDialog
        title={`تغيير قسم ${provider.businessName}`}
        effects={[
          'يصير في الدليل تحت القسم الجديد، ويبقى تحت القديم ما دامت له فيه خدمة مفعّلة.',
          'لا يصله إشعار بالتغيير.',
          'يُحفظ السبب في سجل التدقيق.',
        ]}
        onOpen={() => void load()}
        fields={
          <label className="desk-field">
            القسم الجديد
            <select
              value={categoryId}
              onChange={(event) => setCategoryId(event.target.value)}
              disabled={!categories}
              required
            >
              <option value="">
                {categories ? 'اختر القسم' : loadFailed ? 'لم نتمكن من تحميل الأقسام. أغلق النافذة وافتحها من جديد.' : 'لحظة، نحمّل الأقسام…'}
              </option>
              {choices.map((category) => (
                <option key={category.id} value={category.id}>
                  {category.nameAr}
                </option>
              ))}
            </select>
          </label>
        }
        confirmBlocked={!categoryId}
        needsNote
        noteMaxLength={REASON_MAX}
        noteMinLength={REASON_MIN}
        noteLabel="السبب (10 أحرف على الأقل، لا يصل إلى المزوّد)"
        confirmLabel="غيّر القسم"
        describeError={(error) => providerErrorMessage(error)}
        trigger={<DeskButton tone="soft">تغيير القسم</DeskButton>}
        onConfirm={async (reason) => {
          await changeProviderCategory(provider.id, categoryId, reason);
          await onChanged();
        }}
      />
    </Can>
  );
}
