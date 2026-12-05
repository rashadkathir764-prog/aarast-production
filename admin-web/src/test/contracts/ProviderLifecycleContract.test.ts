import { describe, expect, it } from 'vitest';
import applicationsSource from '../../features/providers/ProviderApplicationsPage.tsx?raw';
import providersSource from '../../features/providers/ProvidersPage.tsx?raw';
import reviewsSource from '../../features/moderation/ReviewsPage.tsx?raw';
import servicesSource from '../../features/catalog/ServicesPage.tsx?raw';
import usersSource from '../../features/users/UsersPage.tsx?raw';
import reportsSource from '../../features/moderation/ConversationReportsPage.tsx?raw';
import {
  providerActionVisibility,
  providerVerificationAction,
} from '../../features/providers/providerHelpers';

describe('provider administration lifecycle', () => {
  it('does not show approve and activate together for suspended providers', () => {
    expect(providerActionVisibility('SUSPENDED')).toEqual({
      approve: false,
      activate: true,
      requestChanges: false,
      reject: false,
      suspend: false,
      changeCategory: true,
    });
    expect(providerActionVisibility('ACTIVE')).toEqual({
      approve: false,
      activate: false,
      requestChanges: false,
      reject: false,
      suspend: true,
      changeCategory: true,
    });
  });

  // D157: the team changes the category past review only; an application
  // moves its own, and a refused one is not listed.
  it('offers the change of category only to a provider past review', () => {
    for (const status of ['PENDING', 'NEEDS_CHANGES', 'REJECTED']) {
      expect(providerActionVisibility(status).changeCategory).toBe(false);
    }
  });

  it('leaves a refused profile to its provider reopening it, and lets notes be rewritten (B-01, B-02)', () => {
    expect(providerActionVisibility('REJECTED')).toEqual({
      approve: false,
      activate: false,
      requestChanges: false,
      reject: false,
      suspend: false,
      changeCategory: false,
    });
    expect(providerActionVisibility('NEEDS_CHANGES')).toEqual({
      approve: true,
      activate: false,
      requestChanges: true,
      reject: true,
      suspend: false,
      changeCategory: false,
    });
  });

  it('offers verification only on active providers and clearing always', () => {
    expect(providerVerificationAction({ status: 'ACTIVE', verifiedAt: null })).toBe('verify');
    for (const status of ['PENDING', 'NEEDS_CHANGES', 'SUSPENDED', 'REJECTED']) {
      expect(providerVerificationAction({ status, verifiedAt: null })).toBeNull();
      expect(
        providerVerificationAction({ status, verifiedAt: '2026-10-11T00:00:00.000Z' }),
      ).toBe('unverify');
    }
  });

  it('keeps applications and provider directory defaults distinct', () => {
    // a03 opens on the new applications (not the ones sent back, B-01); a05
    // leaves the status to the server, which lists the active and suspended
    // providers.
    expect(applicationsSource).toContain("useState<Queue>('NEW')");
    expect(applicationsSource).toContain("NEW: { status: 'PENDING', resubmitted: false }");
    expect(applicationsSource).toContain('getProviderApplications');
    expect(providersSource).toContain('getProviders({ page, limit: 20 })');
  });

  it('shows directory totals from the server, never page-local sums', () => {
    // RA-AD-15: the server's own counts of what the directory lists (active
    // and suspended); totalProviders counted every status.
    expect(providersSource).toContain('counts.approvedProviders');
    expect(providersSource).toContain('counts.suspendedProviders');
    expect(providersSource).not.toContain('counts.totalProviders');
    expect(providersSource).not.toContain('في الصفحة');
    expect(applicationsSource).not.toContain('في الصفحة');
    // a10 and a11 draw no page counts at all.
    expect(reviewsSource).not.toContain('في الصفحة');
    expect(reportsSource).not.toContain('في الصفحة');
  });

  it('labels page-local aggregates honestly', () => {
    // On the desk kit (D56) the services and users pages show the server's
    // total only, like the designed lists, and no sum of the page in view.
    for (const source of [servicesSource, usersSource]) {
      expect(source).toContain('grouped(result.total)');
      expect(source).not.toContain('في الصفحة');
      expect(source).not.toContain('<StatCard');
    }
  });
});
