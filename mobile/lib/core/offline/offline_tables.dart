class OfflineTables {
  const OfflineTables._();

  static const localMeta = 'local_meta';
  static const syncQueue = 'sync_queue';
  static const currentUserProfile = 'current_user_profile';
  static const cachedWeddingPlans = 'cached_wedding_plans';
  static const cachedDashboardSummaries = 'cached_dashboard_summaries';
  static const cachedPlanMembers = 'cached_plan_members';
  static const cachedGuests = 'cached_guests';
  static const cachedTasks = 'cached_tasks';
  static const cachedBudgetCategories = 'cached_budget_categories';
  static const cachedCosts = 'cached_costs';
  static const cachedCostPayments = 'cached_cost_payments';
  static const cachedPaymentSchedules = 'cached_payment_schedules';
  static const cachedProviderCategories = 'cached_provider_categories';
  static const cachedCities = 'cached_cities';
  static const cachedGovernorates = 'cached_governorates';
  static const cachedDistricts = 'cached_districts';
  static const cachedProviders = 'cached_providers';
  static const cachedProviderServices = 'cached_provider_services';
  static const cachedProviderPackages = 'cached_provider_packages';
  static const cachedBookings = 'cached_bookings';
  static const cachedFavoriteProviders = 'cached_favorite_providers';

  // D85: the plan's events, its funding sources and its guest groups are
  // written on the phone too.
  static const cachedPlanEvents = 'cached_plan_events';
  static const cachedFundingSources = 'cached_funding_sources';
  static const cachedGuestGroups = 'cached_guest_groups';

  static const cacheTables = [
    cachedPlanEvents,
    cachedFundingSources,
    cachedGuestGroups,
    currentUserProfile,
    cachedWeddingPlans,
    cachedDashboardSummaries,
    cachedPlanMembers,
    cachedGuests,
    cachedTasks,
    cachedBudgetCategories,
    cachedCosts,
    cachedCostPayments,
    cachedPaymentSchedules,
    cachedProviderCategories,
    cachedCities,
    cachedGovernorates,
    cachedDistricts,
    cachedProviders,
    cachedProviderServices,
    cachedProviderPackages,
    cachedBookings,
    cachedFavoriteProviders,
  ];

  static const planScopedCacheTables = [
    cachedPlanEvents,
    cachedFundingSources,
    cachedGuestGroups,
    cachedWeddingPlans,
    cachedDashboardSummaries,
    cachedPlanMembers,
    cachedGuests,
    cachedTasks,
    cachedBudgetCategories,
    cachedCosts,
    cachedCostPayments,
    cachedPaymentSchedules,
    cachedBookings,
  ];

  /// RA-MO-336: what a plan keeps of its money on the phone, apart from the
  /// plan itself: its budget, agreements, payments, dates, funding sources,
  /// and the home's summary (its figures are the money's).
  static const planMoneyCacheTables = [
    cachedBudgetCategories,
    cachedCosts,
    cachedCostPayments,
    cachedPaymentSchedules,
    cachedFundingSources,
    cachedDashboardSummaries,
  ];

  static const planScopedQueueEntityTypes = {
    'wedding_plan',
    'plan_member',
    'guest',
    'guest_group',
    'guest_invitation_card',
    'plan_event',
    'funding_source',
    'task',
    'budget_category',
    'money_budget',
    // B5 (D85): a06's mahr, kept on the phone until the server answers.
    'mahr',
    'cost',
    'cost_payment',
    'payment_schedule',
    'booking',
    'quote_request',
  };

  static String? tableForEntityType(String entityType) {
    return switch (entityType) {
      'user' => currentUserProfile,
      'wedding_plan' => cachedWeddingPlans,
      'plan_member' => cachedPlanMembers,
      'guest' => cachedGuests,
      'guest_group' => cachedGuestGroups,
      'plan_event' => cachedPlanEvents,
      'funding_source' => cachedFundingSources,
      'task' => cachedTasks,
      'budget_category' => cachedBudgetCategories,
      'cost' => cachedCosts,
      'cost_payment' => cachedCostPayments,
      'payment_schedule' => cachedPaymentSchedules,
      'provider_category' => cachedProviderCategories,
      'city' => cachedCities,
      'governorate' => cachedGovernorates,
      'district' => cachedDistricts,
      'provider' => cachedProviders,
      'provider_service' => cachedProviderServices,
      'provider_package' => cachedProviderPackages,
      'booking' || 'quote_request' => cachedBookings,
      'favorite_provider' => cachedFavoriteProviders,
      _ => null,
    };
  }
}
