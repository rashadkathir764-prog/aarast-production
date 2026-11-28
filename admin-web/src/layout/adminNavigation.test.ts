import { describe, expect, it } from 'vitest';
import {
  adminNavigationItems,
  resolveAdminLocation,
} from './adminNavigation';
import { AdminPermission } from '../features/auth/api';

function itemFor(route: string) {
  const item = adminNavigationItems.find((candidate) => candidate.route === route);
  if (!item) throw new Error(`Missing navigation item for ${route}`);
  return item;
}

describe('admin navigation', () => {
  it('keeps the provider directory inactive inside provider applications', () => {
    const providers = itemFor('/providers');
    const applications = itemFor('/providers/applications');

    expect(providers.isActive('/providers/applications')).toBe(false);
    expect(providers.isActive('/providers/applications/provider-1')).toBe(false);
    expect(applications.isActive('/providers/applications')).toBe(true);
    expect(applications.isActive('/providers/applications/provider-1')).toBe(true);
  });

  it('keeps directory links active for their own detail pages', () => {
    expect(itemFor('/providers').isActive('/providers/provider-1')).toBe(true);
    expect(itemFor('/providers').isActive('/providers/provider-1/')).toBe(true);
    expect(itemFor('/users').isActive('/users/user-1')).toBe(true);
    expect(itemFor('/users').isActive('/users-old')).toBe(false);
  });

  it('only counts the queues the server can size', () => {
    expect(
      adminNavigationItems.filter((item) => item.count).map((item) => item.route),
    ).toEqual([
      '/',
      '/providers/applications',
      // B-12: the claims waiting for review.
      '/providers/listed',
      // RA-AD-27: the providers' profile changes waiting for review.
      '/profile-changes',
      '/conversation-reports',
    ]);
  });

  it('keeps the claims page (a07) apart from the provider directory', () => {
    expect(resolveAdminLocation('/providers/listed')).toMatchObject({
      group: 'المزوّدون',
      title: 'ملفات بلا حساب',
      route: '/providers/listed',
      isDetail: false,
    });
  });

  it('puts the plans page (a17) under the providers, as drawn', () => {
    expect(resolveAdminLocation('/featured')).toMatchObject({
      group: 'المزوّدون',
      title: 'الباقات والظهور المميز',
      route: '/featured',
      crumb: ['المزوّدون'],
      isDetail: false,
    });
    expect(itemFor('/providers').isActive('/featured')).toBe(false);
  });

  // RA-BE-152 (Q-39): an approved provider's name, logo, cover, city and
  // category changes wait for the team on their own page.
  it('puts the profile changes page under the providers', () => {
    expect(resolveAdminLocation('/profile-changes')).toMatchObject({
      group: 'المزوّدون',
      title: 'تعديلات الملفات',
      route: '/profile-changes',
      isDetail: false,
    });
    expect(itemFor('/profile-changes').permission).toBe(AdminPermission.PROVIDERS_READ);
  });

  it('puts the photos page (n07) under the moderation, as drawn', () => {
    expect(resolveAdminLocation('/photos')).toMatchObject({
      group: 'الرقابة',
      title: 'صور تحتاج مراجعة',
      route: '/photos',
      isDetail: false,
    });
    expect(itemFor('/photos').permission).toBe(AdminPermission.PROVIDERS_READ);
  });

  it('puts the data requests page (n06) under the people, as drawn', () => {
    expect(resolveAdminLocation('/data-requests')).toMatchObject({
      group: 'الناس',
      title: 'طلبات البيانات',
      route: '/data-requests',
      isDetail: false,
    });
    expect(itemFor('/data-requests').permission).toBe(AdminPermission.USERS_READ);
  });

  it('puts the bookings page (a12) under the moderation, as drawn', () => {
    expect(resolveAdminLocation('/bookings')).toMatchObject({
      group: 'الرقابة',
      title: 'الحجوزات',
      route: '/bookings',
      isDetail: false,
    });
    expect(itemFor('/bookings').permission).toBe(AdminPermission.PROVIDERS_READ);
  });

  it('resolves the crumb the designs draw for list and detail routes', () => {
    expect(resolveAdminLocation('/')).toMatchObject({
      group: 'اليوم',
      title: 'الصندوق',
      crumb: ['اليوم'],
    });
    expect(resolveAdminLocation('/providers/applications')).toMatchObject({
      group: 'المزوّدون',
      title: 'طلبات الانضمام',
      route: '/providers/applications',
      crumb: ['المزوّدون'],
    });
    expect(resolveAdminLocation('/providers/applications/provider-1')).toMatchObject({
      title: 'تفاصيل طلب',
      route: '/providers/applications',
      crumb: ['المزوّدون', 'تفاصيل طلب'],
    });
    expect(resolveAdminLocation('/users/user-1')).toMatchObject({
      group: 'الناس',
      title: 'تفاصيل مستخدم',
      route: '/users',
    });
    expect(resolveAdminLocation('/providers/provider-1/')).toMatchObject({
      title: 'تفاصيل مزوّد',
      route: '/providers',
      isDetail: true,
      crumb: ['المزوّدون', 'تفاصيل مزوّد'],
    });
    expect(resolveAdminLocation('/categories')).toMatchObject({
      crumb: ['النظام', 'الكتالوج'],
    });
    // The old «الإشعارات» page was deleted (no design, D56).
    expect(resolveAdminLocation('/notifications')).toMatchObject({
      title: 'صفحة غير معروفة',
      crumb: [],
    });
    expect(resolveAdminLocation('/providers2')).toMatchObject({
      title: 'صفحة غير معروفة',
      route: '/',
      isDetail: false,
    });
  });
});
