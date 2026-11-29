import {
  BarChart3,
  BookOpen,
  Crown,
  EyeOff,
  FileLock,
  FilePen,
  Flag,
  History,
  Inbox,
  LayoutGrid,
  Package,
  Scale,
  Star,
  Store,
  UserPlus,
  Users,
  type LucideIcon,
} from 'lucide-react';
import { AdminPermission } from '../features/auth/api';

/** A queue whose size the sidebar shows beside its link. */
export type AdminQueueCount = 'inbox' | 'applications' | 'claims' | 'profileChanges' | 'reports';

export type AdminNavigationItem = {
  route: string;
  label: string;
  permission: AdminPermission;
  icon: LucideIcon;
  isActive: (pathname: string) => boolean;
  count?: AdminQueueCount;
  /** A hot count is coral (akit `hot`), the others are quiet. */
  hot?: boolean;
};

export type AdminNavigationGroup = {
  label: string;
  links: AdminNavigationItem[];
};

export type AdminLocation = {
  group: string;
  title: string;
  parentTitle: string;
  route: string;
  isDetail: boolean;
  /** «لوحة الإدارة / …» after the group, as drawn. */
  crumb: string[];
};

function normalizePathname(pathname: string) {
  const normalized = pathname.replace(/\/+$/, '');
  return normalized || '/';
}

function matchesRoute(pathname: string, route: string) {
  const normalizedPathname = normalizePathname(pathname);
  return (
    normalizedPathname === route ||
    normalizedPathname.startsWith(`${route}/`)
  );
}

function exactRoute(route: string) {
  return (pathname: string) => normalizePathname(pathname) === route;
}

function nestedRoute(...routes: string[]) {
  return (pathname: string) => routes.some((route) => matchesRoute(pathname, route));
}

function providerDirectoryRoute(pathname: string) {
  return (
    matchesRoute(pathname, '/providers') &&
    !matchesRoute(pathname, '/providers/applications') &&
    !matchesRoute(pathname, '/providers/listed')
  );
}

export const CATALOG_ROUTES = [
  '/categories',
  '/reference-catalogs',
  '/cities',
  '/administrative-areas',
] as const;

/**
 * The seven sections of the admin designs (akit `nav`), holding only the
 * pages that are built. Links for designs that wait for the server are left
 * out until their page exists.
 */
export const adminNavigationGroups: AdminNavigationGroup[] = [
  {
    label: 'اليوم',
    links: [
      {
        route: '/',
        label: 'الصندوق',
        permission: AdminPermission.DASHBOARD_READ,
        icon: Inbox,
        isActive: exactRoute('/'),
        count: 'inbox',
        hot: true,
      },
    ],
  },
  {
    label: 'السوق',
    links: [
      {
        route: '/reports',
        label: 'التقارير',
        permission: AdminPermission.REPORTS_READ,
        icon: BarChart3,
        isActive: nestedRoute('/reports'),
      },
    ],
  },
  {
    label: 'المزوّدون',
    links: [
      {
        route: '/providers/applications',
        label: 'طلبات الانضمام',
        permission: AdminPermission.PROVIDERS_READ,
        icon: UserPlus,
        isActive: nestedRoute('/providers/applications'),
        count: 'applications',
      },
      {
        route: '/providers',
        label: 'دليل المزوّدين',
        permission: AdminPermission.PROVIDERS_READ,
        icon: Store,
        isActive: providerDirectoryRoute,
      },
      {
        // a07: the claims of a listing the back office made (B-12).
        route: '/providers/listed',
        label: 'ملفات بلا حساب',
        permission: AdminPermission.PROVIDERS_READ,
        icon: BookOpen,
        isActive: nestedRoute('/providers/listed'),
        count: 'claims',
      },
      {
        // RA-BE-152 (Q-39): an approved provider's new name, logo, cover,
        // city or category, waiting for the team.
        route: '/profile-changes',
        label: 'تعديلات الملفات',
        permission: AdminPermission.PROVIDERS_READ,
        icon: FilePen,
        isActive: nestedRoute('/profile-changes'),
        // RA-AD-27: the changes waiting for whom decides them.
        count: 'profileChanges',
      },
      {
        route: '/services',
        label: 'الخدمات',
        permission: AdminPermission.SERVICES_READ,
        icon: Package,
        isActive: nestedRoute('/services'),
      },
      {
        // a17: featured placement recorded after a payment outside the app (B-43).
        route: '/featured',
        label: 'الباقات والظهور المميز',
        permission: AdminPermission.PROVIDERS_READ,
        icon: Crown,
        isActive: nestedRoute('/featured'),
      },
    ],
  },
  {
    label: 'الناس',
    links: [
      {
        route: '/users',
        label: 'المستخدمون',
        permission: AdminPermission.USERS_READ,
        icon: Users,
        isActive: nestedRoute('/users'),
      },
      // n06 (A-15, D63): pending deletions and data downloads.
      {
        route: '/data-requests',
        label: 'طلبات البيانات',
        permission: AdminPermission.USERS_READ,
        icon: FileLock,
        isActive: nestedRoute('/data-requests'),
      },
    ],
  },
  {
    label: 'الرقابة',
    links: [
      {
        route: '/conversation-reports',
        label: 'البلاغات',
        permission: AdminPermission.CONVERSATION_REPORTS_READ,
        icon: Flag,
        isActive: nestedRoute('/conversation-reports'),
        count: 'reports',
        hot: true,
      },
      {
        route: '/reviews',
        label: 'التقييمات',
        permission: AdminPermission.REVIEWS_READ,
        icon: Star,
        isActive: nestedRoute('/reviews'),
      },
      // n07 (B-16): portfolio photos waiting for review.
      {
        route: '/photos',
        label: 'صور تحتاج مراجعة',
        permission: AdminPermission.PROVIDERS_READ,
        icon: EyeOff,
        isActive: nestedRoute('/photos'),
      },
      // a12 (B-40): read only; «الخلافات» wait for B-22.
      {
        route: '/bookings',
        label: 'الحجوزات',
        permission: AdminPermission.PROVIDERS_READ,
        icon: Scale,
        isActive: nestedRoute('/bookings'),
      },
    ],
  },
  {
    label: 'النظام',
    links: [
      {
        route: '/categories',
        label: 'الكتالوج',
        permission: AdminPermission.CATALOG_READ,
        icon: LayoutGrid,
        isActive: nestedRoute(...CATALOG_ROUTES),
      },
    ],
  },
  {
    label: 'الفريق',
    links: [
      {
        route: '/audit-logs',
        label: 'سجل التدقيق',
        permission: AdminPermission.AUDIT_READ,
        icon: History,
        isActive: nestedRoute('/audit-logs'),
      },
    ],
  },
];

export const adminNavigationItems = adminNavigationGroups.flatMap(
  (group) => group.links.map((link) => ({ ...link, group: group.label })),
);

const detailLocations = [
  {
    route: '/providers/applications',
    title: 'تفاصيل طلب',
    matches: (pathname: string) =>
      /^\/providers\/applications\/[^/]+$/.test(pathname),
  },
  {
    route: '/providers',
    title: 'تفاصيل مزوّد',
    matches: (pathname: string) =>
      /^\/providers\/(?!applications(?:\/|$)|new$|listed$)[^/]+$/.test(pathname),
  },
  {
    route: '/users',
    title: 'تفاصيل مستخدم',
    matches: (pathname: string) => /^\/users\/[^/]+$/.test(pathname),
  },
];

export function resolveAdminLocation(pathname: string): AdminLocation {
  const normalizedPathname = normalizePathname(pathname);
  if (normalizedPathname === '/account/sign-in') {
    return {
      group: 'لوحة الإدارة', title: 'طرق الدخول', parentTitle: 'طرق الدخول',
      route: normalizedPathname, isDetail: false, crumb: ['طرق الدخول'],
    };
  }
  const detail = detailLocations.find((location) =>
    location.matches(normalizedPathname),
  );
  const item = adminNavigationItems.find((candidate) =>
    candidate.isActive(detail?.route ?? normalizedPathname),
  );

  if (!item) {
    return {
      group: 'لوحة الإدارة',
      title: 'صفحة غير معروفة',
      parentTitle: 'الصندوق',
      route: '/',
      isDetail: false,
      crumb: [],
    };
  }

  const crumb = [item.group];
  if (item.route === '/categories') crumb.push(item.label);
  if (detail) crumb.push(detail.title);

  return {
    group: item.group,
    title: detail?.title ?? item.label,
    parentTitle: item.label,
    route: item.route,
    isDetail: Boolean(detail),
    crumb,
  };
}
