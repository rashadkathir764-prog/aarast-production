import { Navigate, Route, Routes } from 'react-router-dom';
import { RequireAdmin } from './features/auth/api';
import { RequireAdminPermission } from './features/auth/api';
import { AdminPermission } from './features/auth/api';
import { AdminLayout } from './layout/AdminLayout';
import { LoginPage } from './features/auth/LoginPage';
import { AdminMethodsPage } from './features/auth/AdminMethodsPage';
import { DashboardPage } from './features/dashboard/DashboardPage';
import { getStats } from './features/dashboard/api';
import { getCategories, getCities } from './features/catalog/api';
import {
  getAssistantReports,
  getConversationReports,
  getPortfolioPhotos,
  getReviews,
} from './features/moderation/api';
import { getProvider } from './features/providers/api';
import { getDataRequests, getUser } from './features/users/api';
import { ProviderApplicationsPage } from './features/providers/ProviderApplicationsPage';
import { ProviderApplicationDetailsPage } from './features/providers/ProviderApplicationDetailsPage';
import { ProvidersPage } from './features/providers/ProvidersPage';
import { ProviderDetailsPage } from './features/providers/ProviderDetailsPage';
import { ProviderClaimsPage } from './features/providers/ProviderClaimsPage';
import { FeaturedPlacementsPage } from './features/providers/FeaturedPlacementsPage';
import { ProfileChangesPage } from './features/providers/ProfileChangesPage';
import { CategoriesPage } from './features/catalog/CategoriesPage';
import { CitiesPage } from './features/catalog/CitiesPage';
import { UsersPage } from './features/users/UsersPage';
import { UserDetailsPage } from './features/users/UserDetailsPage';
import { DataRequestsPage } from './features/users/DataRequestsPage';
import { ServicesPage } from './features/catalog/ServicesPage';
import { BookingsPage } from './features/moderation/BookingsPage';
import { PhotosPage } from './features/moderation/PhotosPage';
import { ReviewsPage } from './features/moderation/ReviewsPage';
import { ReportsPage } from './features/dashboard/ReportsPage';
import { ConversationReportsPage } from './features/moderation/ConversationReportsPage';
import { NotFoundPage } from './platform/routing/NotFoundPage';
import { AuditLogsPage } from './features/audit/AuditLogsPage';
import { ReferenceCatalogsPage } from './features/catalog/ReferenceCatalogsPage';
import { AdministrativeAreasPage } from './features/catalog/AdministrativeAreasPage';

// The audit page reads names through the owners' public reads (users,
// providers) instead of importing those features.
const userName = (id: string) => getUser(id).then((user) => user.name);
const providerName = (id: string) =>
  getProvider(id).then((provider) => provider.businessName);

export default function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route
        path="/"
        element={
          <RequireAdmin>
            <AdminLayout />
          </RequireAdmin>
        }
      >
        <Route path="account/sign-in" element={<AdminMethodsPage />} />
        <Route
          index
          element={
            <RequireAdminPermission permission={AdminPermission.DASHBOARD_READ}>
              <DashboardPage
                getOpenReports={getConversationReports}
                getOpenAssistantReports={getAssistantReports}
                getPendingPhotos={getPortfolioPhotos}
                getReportedReviews={getReviews}
                getDeletions={getDataRequests}
              />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers/applications"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProviderApplicationsPage getStats={getStats} />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers/applications/:id"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProviderApplicationDetailsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProvidersPage
                getCategories={getCategories}
                getCities={getCities}
                getStats={getStats}
              />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers/listed"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProviderClaimsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="featured"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <FeaturedPlacementsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers/new"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <Navigate to="/providers/applications" replace />
            </RequireAdminPermission>
          }
        />
        <Route
          path="providers/:id"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProviderDetailsPage getCategories={getCategories} />
            </RequireAdminPermission>
          }
        />
        <Route
          path="cities"
          element={
            <RequireAdminPermission permission={AdminPermission.CATALOG_READ}>
              <CitiesPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="cities/new"
          element={
            <RequireAdminPermission permission={AdminPermission.CATALOG_READ}>
              <Navigate to="/cities" replace />
            </RequireAdminPermission>
          }
        />
        <Route
          path="categories"
          element={
            <RequireAdminPermission permission={AdminPermission.CATALOG_READ}>
              <CategoriesPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="reference-catalogs"
          element={
            <RequireAdminPermission permission={AdminPermission.CATALOG_READ}>
              <ReferenceCatalogsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="administrative-areas"
          element={
            <RequireAdminPermission permission={AdminPermission.CATALOG_READ}>
              <AdministrativeAreasPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="users"
          element={
            <RequireAdminPermission permission={AdminPermission.USERS_READ}>
              <UsersPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="users/:id"
          element={
            <RequireAdminPermission permission={AdminPermission.USERS_READ}>
              <UserDetailsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="services"
          element={
            <RequireAdminPermission permission={AdminPermission.SERVICES_READ}>
              <ServicesPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="services/new"
          element={
            <RequireAdminPermission permission={AdminPermission.SERVICES_READ}>
              <Navigate to="/services" replace />
            </RequireAdminPermission>
          }
        />
        <Route
          path="reviews"
          element={
            <RequireAdminPermission permission={AdminPermission.REVIEWS_READ}>
              <ReviewsPage />
            </RequireAdminPermission>
          }
        />
        {/* RA-BE-152 (Q-39): approved providers' profile changes waiting for review. */}
        <Route
          path="profile-changes"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <ProfileChangesPage />
            </RequireAdminPermission>
          }
        />
        {/* n07 (B-16): portfolio photos waiting for review. */}
        <Route
          path="photos"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <PhotosPage />
            </RequireAdminPermission>
          }
        />
        {/* n06 (A-15, D63): pending deletions and data downloads. */}
        <Route
          path="data-requests"
          element={
            <RequireAdminPermission permission={AdminPermission.USERS_READ}>
              <DataRequestsPage />
            </RequireAdminPermission>
          }
        />
        {/* a12 (B-40): bookings, read only. */}
        <Route
          path="bookings"
          element={
            <RequireAdminPermission permission={AdminPermission.PROVIDERS_READ}>
              <BookingsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="conversation-reports"
          element={
            <RequireAdminPermission
              permission={AdminPermission.CONVERSATION_REPORTS_READ}
            >
              <ConversationReportsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="reports"
          element={
            <RequireAdminPermission permission={AdminPermission.REPORTS_READ}>
              <ReportsPage />
            </RequireAdminPermission>
          }
        />
        <Route
          path="audit-logs"
          element={
            <RequireAdminPermission permission={AdminPermission.AUDIT_READ}>
              <AuditLogsPage
                getUserName={userName}
                getProviderName={providerName}
              />
            </RequireAdminPermission>
          }
        />
      </Route>
      <Route path="/admin" element={<Navigate to="/" replace />} />
      <Route path="*" element={<NotFoundPage />} />
    </Routes>
  );
}
