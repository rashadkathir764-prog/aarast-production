# جرد الواجهة: الشاشات والنوافذ والأوراق المنبثقة

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30.
- الاستخراج بسكربت قراءة حتمي (`scripts/inventory.mjs`)، لا يكتب في المنتج. الحالات في الجداول رموز بحث لا حكم نهائي، وحدودها في آخر الملف.

## الأرقام

- ملفات الجوال في `mobile/lib`: 571، وأصناف الواجهة (widgets): 693.
- مسارات `GoRoute`: 90 (كلها فريدة). وهي تفتح 77 صنفًا (76 منها داخل الأصناف أدناه، والباقي ConversationListView لا يطابق قاعدة الاسم).
- أصناف باسم `*Screen` أو `*Page` أو داخل `/screens/`: 111. منها 76 بمسار و35 بلا مسار (تُبنى من `app.dart` أو داخل شاشة أخرى). شاشة مستعملة في أي مكان: كلها (بلا يتيمة): 0 يتيمة.
- النوافذ والأوراق المنبثقة: 148 موضع فتح مميز من 158 نداء (بعد حذف غلافات النظام الداخلية). بلا مدخل (دالة فتح لا يناديها أحد): 0.
- حسب النوع: ورقة (رحلة) 110، ورقة (غلاف أعرست) 3، قائمة منبثقة 5، منتقي تاريخ 17، نافذة 8، ورقة مشاركة 2، نافذة (غلاف أعرست) 1، منتقي وقت 2.
- مسارات تُحلّ إلى عقد `unmapped` في فهرس عقود الشاشات: 15. وإلى عقد `plan-detail` الاحتياطي: 12.

## الأدوار وبوابات الوصول (عدد المسارات)

| من يفتحها | الحارس | عدد المسارات |
|---|---|---|
| عريس، عروسة (مسجّل الدخول) | `-` | 16 |
| زائر وكل المستخدمين (قبل الدخول) | `-` | 10 |
| مزود | `registerAsProvider+providerAccountRequired+providerOperationsRequired` | 9 |
| عريس، عروسة، مشارك بحق رؤية المال | `WeddingPlanContextGate:viewMoney` | 8 |
| عريس، عروسة، مشارك (كل الأدوار) | `WeddingPlanContextGate(explicit):viewPlan` | 7 |
| عريس، عروسة، مشارك (كل الأدوار) | `WeddingPlanContextGate:viewPlan` | 4 |
| عريس، عروسة، مشارك بحق تعديل الضيوف | `WeddingPlanContextGate(explicit):manageGuests` | 4 |
| عريس، عروسة، مشارك بحق إدارة المال | `WeddingPlanContextGate:manageMoney` | 4 |
| عريس، عروسة، مشارك بحق تعديل المزودين | `WeddingPlanContextGate(explicit):manageProviders` | 4 |
| حسب الحارس | `ProviderAuthGate` | 3 |
| مزود | `registerAsProvider+providerAccountRequired` | 3 |
| عريس، عروسة، مشارك بحق دعوة المشاركين | `WeddingPlanContextGate(explicit):inviteMembers` | 3 |
| عريس، عروسة، مشارك بحق تعديل المهام | `WeddingPlanContextGate(explicit):manageTasks` | 3 |
| مزود | `registerAsProvider+providerAccountRequired+providerProfileManageRequired` | 2 |
| عريس، عروسة، مشارك بحق تعديل الضيوف | `WeddingPlanContextGate:manageGuests` | 2 |
| عريس، عروسة، مشارك بحق إدارة المال، وصاحب الذكرى | `WeddingPlanContextGate:settleMoney` | 2 |
| عريس، عروسة (صاحب الخطة) بحق رؤية المال | `WeddingPlanContextGate:ownerMoney` | 2 |
| مزود | `registerAsProvider` | 1 |
| حسب الحارس | `WeddingPlanContextGate` | 1 |
| حسب الحارس | `ProviderAuthGate+SelectedWeddingPlanContextGate` | 1 |
| عريس، عروسة (صاحب الخطة) بحق إدارة المال | `WeddingPlanContextGate:ownerManageMoney` | 1 |

الأدوار الأربعة: العريس والعروسة (صاحب الخطة، والجنس من `JourneyProfile`)، والمشارك (`contributor`) بحقوقه السبعة (`canViewPlan` و`canViewMoney` و`canManageMoney` و`canManageTasks` و`canManageGuests` و`canManageProviders` و`canInviteMembers`)، وصاحب الذكرى (خطة منتهية تُقرأ فقط)، والمزود (`ProviderAuthGate` بأعلامه الثلاثة). المسارات التي تحت `/wedding-plans/:id/` تمر كلها بـ`WeddingPlanContextGate`؛ وجدول الحقوق من `weddingPlanRouteAccessForPath` في `app_router.dart:581`، وتحققنا من نسخة السكربت بتشغيل التطبيق نفسه على الـ90 مسارًا (`route-contracts.txt`، `port-check.txt`).

## جدول المسارات والحالات

الرموز: D في ملف الشاشة أو أجزائه، I في ملف تستورده الشاشة (مستوى واحد)، `-` لم يُعثر على الرمز. الأعمدة: تح تحميل، فر فراغ، خط خطأ ظاهر، إع إعادة محاولة أو سحب للتحديث، صل صلاحية أو دور، رس حماية الإرسال من التكرار.

| المسار | الشاشة | من يفتحها | العقد المعلن | تح | فر | خط | إع | صل | رس |
|---|---|---|---|---|---|---|---|---|---|
| `/` | SplashScreen | زائر وكل المستخدمين (قبل الدخول) | startup | - | - | I | - | - | I |
| `/conversations` | ConversationListView | حسب الحارس (ProviderAuthGate) | conversations | D | D | D | D | D | - |
| `/conversations/:id` | ChatScreen | حسب الحارس (ProviderAuthGate) | conversation | D | D | D | D | D | D |
| `/dev/guest-onboarding` | SmartWelcomeScreen | زائر وكل المستخدمين (قبل الدخول) | welcome | - | D | D | D | D | D |
| `/home` | DashboardEntryScreen | عريس، عروسة (مسجّل الدخول) | context-selection | D | D | - | - | I | - |
| `/invites` | FromFamilyScreen | زائر وكل المستخدمين (قبل الدخول) | sharing | - | D | - | - | - | - |
| `/invites/:token` | InviteDecisionScreen | زائر وكل المستخدمين (قبل الدخول) | sharing | D | D | D | D | D | D |
| `/login` | LoginScreen | زائر وكل المستخدمين (قبل الدخول) | auth | - | D | D | D | D | D |
| `/more` | MoreScreen | عريس، عروسة (مسجّل الدخول) | utility | D | D | D | I | D | D |
| `/notifications` | NotificationsScreen | عريس، عروسة (مسجّل الدخول) | notifications | D | D | D | D | D | D |
| `/onboarding` | SmartWelcomeScreen | زائر وكل المستخدمين (قبل الدخول) | welcome | - | D | D | D | D | D |
| `/otp` | OtpScreen | زائر وكل المستخدمين (قبل الدخول) | auth | - | D | D | D | D | D |
| `/provider/apply` | ProviderApplyScreen | مزود (registerAsProvider) | provider-form | D | D | D | D | D | D |
| `/provider/dashboard` | ProviderPortalScreen | مزود (registerAsProvider+providerAccountRequired) | provider-workspace | I | D | D | D | D | D |
| `/provider/gallery` | ProviderGalleryScreen | مزود (registerAsProvider+providerAccountRequired+providerProfileManageRequired) | unmapped | D | D | D | D | D | D |
| `/provider/ledger` | ProviderLedgerScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | D | I | I |
| `/provider/notifications` | ProviderNotificationsScreen | مزود (registerAsProvider+providerAccountRequired) | unmapped | D | D | D | D | I | I |
| `/provider/packages/new` | AddProviderPackageScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | provider-form | D | D | D | I | D | D |
| `/provider/performance` | ProviderPerformanceScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | I | D | D | I | I |
| `/provider/profile/edit` | EditProviderProfileScreen | مزود (registerAsProvider+providerAccountRequired+providerProfileManageRequired) | provider-form | D | D | D | D | D | D |
| `/provider/requests/:id` | ProviderRequestScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | D | D | I |
| `/provider/requests/:id/offer` | ProviderOfferScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | D | D | D |
| `/provider/reviews/:id` | ProviderReviewScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | D | I | D |
| `/provider/services` | ProviderServicesScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | D | I | I |
| `/provider/services/new` | AddProviderServiceScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | provider-form | D | D | D | I | D | D |
| `/provider/settings` | ProviderSettingsScreen | مزود (registerAsProvider+providerAccountRequired) | unmapped | I | I | I | D | I | D |
| `/provider/share` | ProviderShareScreen | مزود (registerAsProvider+providerAccountRequired+providerOperationsRequired) | unmapped | D | D | D | I | I | I |
| `/providers` | ProviderMarketplaceScreen | عريس، عروسة (مسجّل الدخول) | providers | D | D | D | D | D | D |
| `/providers/:id` | ProviderDetailsScreen | حسب الحارس (خطة) | provider-detail | D | D | D | D | D | I |
| `/providers/:id/quote` | QuoteRequestScreen | حسب الحارس (ProviderAuthGate+Selectedخطة) | provider-form | I | D | D | I | I | D |
| `/providers/:id/quote-request` | تحويل بلا شاشة | عريس، عروسة (مسجّل الدخول) | provider-form |  |  |  |  |  |  |
| `/providers/favorites` | FavoriteProvidersScreen | عريس، عروسة (مسجّل الدخول) | providers | D | D | D | D | D | I |
| `/quotes/:id/conversation` | QuoteConversationEntryScreen | حسب الحارس (ProviderAuthGate) | conversation | D | D | D | D | I | I |
| `/register` | ProviderRegisterScreen، RegisterScreen | زائر وكل المستخدمين (قبل الدخول) | auth | - | D | D | I | D | D |
| `/reset-password` | ResetPasswordScreen | زائر وكل المستخدمين (قبل الدخول) | auth | - | D | I | D | D | D |
| `/settings` | SettingsScreen | عريس، عروسة (مسجّل الدخول) | utility | I | I | I | D | D | D |
| `/settings/connection` | ConnectionCheckScreen | عريس، عروسة (مسجّل الدخول) | unmapped | - | - | - | - | - | - |
| `/settings/delete-account` | DeleteAccountScreen | عريس، عروسة (مسجّل الدخول) | unmapped | D | D | D | D | D | D |
| `/settings/lock` | LockSettingsScreen | عريس، عروسة (مسجّل الدخول) | unmapped | - | - | - | D | D | - |
| `/settings/privacy` | PrivacyScreen | عريس، عروسة (مسجّل الدخول) | unmapped | D | D | D | I | D | - |
| `/shared/wedding-plans` | تحويل بلا شاشة | عريس، عروسة (مسجّل الدخول) | plans |  |  |  |  |  |  |
| `/shared/wedding-plans/:id` | ParticipantPlanStateScreen | عريس، عروسة (مسجّل الدخول) | unmapped | D | D | D | D | D | - |
| `/support` | SupportScreen | عريس، عروسة (مسجّل الدخول) | utility | - | - | D | D | D | - |
| `/wedding-plans` | MyWeddingPlansScreen | عريس، عروسة (مسجّل الدخول) | plans | D | D | D | D | D | I |
| `/wedding-plans/:id/assistant` | PlanAssistantScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan [path-map says unknown]) | plan-detail (احتياطي) | D | D | D | D | D | - |
| `/wedding-plans/:id/contributions` | ContributionHistoryScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | contribution-history | D | D | D | D | D | I |
| `/wedding-plans/:id/dashboard` | WeddingPlanDashboardScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة:viewPlan) | home | D | D | D | D | D | - |
| `/wedding-plans/:id/events` | PlanEventsScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | plan-events | D | I | D | D | D | I |
| `/wedding-plans/:id/guests` | GuestListScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة:viewPlan) | guests | D | D | D | D | I | D |
| `/wedding-plans/:id/guests/add` | GuestListScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة:manageGuests) | guest-form | D | D | D | D | I | D |
| `/wedding-plans/:id/guests/attendance` | GuestAttendanceScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة:manageGuests) | plan-detail (احتياطي) | D | D | D | D | D | - |
| `/wedding-plans/:id/guests/import` | GuestImportScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة(explicit):manageGuests) | plan-detail (احتياطي) | D | D | D | D | I | D |
| `/wedding-plans/:id/guests/invite` | GuestSendScreen، GuestInviteScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة(explicit):manageGuests) | plan-detail (احتياطي) | D | D | D | D | I | I |
| `/wedding-plans/:id/guests/send` | GuestSendScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة(explicit):manageGuests) | plan-detail (احتياطي) | D | D | D | D | I | I |
| `/wedding-plans/:id/guests/view/:guestId` | GuestDetailsScreen | عريس، عروسة، مشارك بحق تعديل الضيوف (خطة(explicit):manageGuests) | plan-detail (احتياطي) | D | D | D | D | I | D |
| `/wedding-plans/:id/money` | MoneyOverviewScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money | D | D | D | D | D | I |
| `/wedding-plans/:id/money/budget` | MoneyBudgetScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-form | D | D | D | D | I | D |
| `/wedding-plans/:id/money/categories/:categoryId` | BudgetCategoryDetailsScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail | D | D | D | D | D | D |
| `/wedding-plans/:id/money/categories/:categoryId/edit` | BudgetCategoryDetailsScreen، BudgetCategoryFormScreen | عريس، عروسة، مشارك بحق إدارة المال (خطة:manageMoney) | money-form | D | D | D | D | D | D |
| `/wedding-plans/:id/money/categories/create` | BudgetCategoryFormScreen | عريس، عروسة، مشارك بحق إدارة المال (خطة:manageMoney) | money-form | I | D | D | D | I | D |
| `/wedding-plans/:id/money/costs/:costId` | CostDetailsScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail | D | D | D | D | D | D |
| `/wedding-plans/:id/money/costs/:costId/edit` | CostDetailsScreen، CostFormScreen | عريس، عروسة، مشارك بحق إدارة المال (خطة:manageMoney) | money-form | D | D | D | D | D | D |
| `/wedding-plans/:id/money/costs/:costId/payments/create` | RecordCostPaymentScreen | عريس، عروسة، مشارك بحق إدارة المال، وصاحب الذكرى (خطة:settleMoney) | money-form | D | D | D | D | D | D |
| `/wedding-plans/:id/money/costs/:costId/schedules/:scheduleId` | تحويل بلا شاشة | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail |  |  |  |  |  |  |
| `/wedding-plans/:id/money/costs/:costId/schedules/:scheduleId/pay` | PayPaymentScheduleScreen | عريس، عروسة، مشارك بحق إدارة المال، وصاحب الذكرى (خطة:settleMoney) | money-form | D | D | D | D | D | D |
| `/wedding-plans/:id/money/costs/create` | CostFormScreen | عريس، عروسة، مشارك بحق إدارة المال (خطة:manageMoney) | money-form | D | D | D | D | D | D |
| `/wedding-plans/:id/money/funding` | FundingSourcesScreen | عريس، عروسة (صاحب الخطة) بحق رؤية المال (خطة:ownerMoney) | money-detail | D | D | D | D | D | D |
| `/wedding-plans/:id/money/mahr` | MahrScreen | عريس، عروسة (صاحب الخطة) بحق إدارة المال (خطة:ownerManageMoney) | money-detail | D | - | D | D | - | D |
| `/wedding-plans/:id/money/mahr/moment` | MahrMomentScreen | عريس، عروسة (صاحب الخطة) بحق رؤية المال (خطة:ownerMoney) | money-detail | D | - | - | - | - | - |
| `/wedding-plans/:id/money/payers` | PayerPaymentsScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail | D | D | D | D | I | I |
| `/wedding-plans/:id/money/payments/:paymentId` | CostPaymentDetailsScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail | D | D | D | D | D | D |
| `/wedding-plans/:id/money/receipts` | MoneyReceiptsScreen | عريس، عروسة، مشارك بحق رؤية المال (خطة:viewMoney) | money-detail | D | D | D | D | D | D |
| `/wedding-plans/:id/notifications` | NotificationsScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | notifications | D | D | D | D | D | D |
| `/wedding-plans/:id/plan-center` | PlanCenterScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | plan-detail | D | D | D | D | D | I |
| `/wedding-plans/:id/providers` | ProviderMarketplaceScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة:viewPlan) | providers | D | D | D | D | D | D |
| `/wedding-plans/:id/providers/booked/:quoteId` | BookingMomentScreen | عريس، عروسة، مشارك بحق تعديل المزودين (خطة(explicit):manageProviders) | plan-detail (احتياطي) | D | D | D | D | D | I |
| `/wedding-plans/:id/providers/bookings` | PlanBookingsScreen | عريس، عروسة، مشارك بحق تعديل المزودين (خطة(explicit):manageProviders) | plan-detail (احتياطي) | D | D | D | D | D | D |
| `/wedding-plans/:id/providers/requests` | ProviderRequestsScreen | عريس، عروسة، مشارك بحق تعديل المزودين (خطة(explicit):manageProviders) | plan-detail (احتياطي) | D | D | D | D | D | D |
| `/wedding-plans/:id/providers/reviews` | ProviderReviewsScreen | عريس، عروسة، مشارك بحق تعديل المزودين (خطة(explicit):manageProviders) | plan-detail (احتياطي) | D | D | D | D | D | D |
| `/wedding-plans/:id/sharing` | SharingScreen | عريس، عروسة، مشارك بحق دعوة المشاركين (خطة(explicit):inviteMembers) | sharing | D | D | D | D | D | D |
| `/wedding-plans/:id/sharing/:memberId/edit` | EditSharedMemberScreen | عريس، عروسة، مشارك بحق دعوة المشاركين (خطة(explicit):inviteMembers) | sharing-form | D | D | D | D | D | D |
| `/wedding-plans/:id/sharing/add` | SharingScreen | عريس، عروسة، مشارك بحق دعوة المشاركين (خطة(explicit):inviteMembers) | sharing-form | D | D | D | D | D | D |
| `/wedding-plans/:id/tasks` | TaskTimelineScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة:viewPlan) | tasks | D | D | D | D | I | D |
| `/wedding-plans/:id/tasks/:taskId` | TaskDetailsScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | plan-detail (احتياطي) | D | D | D | D | D | D |
| `/wedding-plans/:id/tasks/:taskId/edit` | CreateTaskScreen | عريس، عروسة، مشارك بحق تعديل المهام (خطة(explicit):manageTasks) | task-form | D | D | D | D | D | D |
| `/wedding-plans/:id/tasks/create` | CreateTaskScreen | عريس، عروسة، مشارك بحق تعديل المهام (خطة(explicit):manageTasks) | task-form | D | D | D | D | D | D |
| `/wedding-plans/:id/timeline` | TaskTimelineScreen | عريس، عروسة، مشارك بحق تعديل المهام (خطة(explicit):manageTasks) | tasks | D | D | D | D | I | D |
| `/wedding-plans/:id/week` | WeddingWeekScreen | عريس، عروسة، مشارك (كل الأدوار) (خطة(explicit):viewPlan) | plan-detail (احتياطي) | D | I | D | D | D | - |
| `/wedding-plans/create` | SmartWelcomeScreen | عريس، عروسة (مسجّل الدخول) | plan-form | - | D | D | D | D | D |
| `/welcome` | SmartWelcomeScreen | زائر وكل المستخدمين (قبل الدخول) | welcome | - | D | D | D | D | D |

## شاشات بلا مسار خاص (تُعرض داخل شاشة أخرى)

| الصنف | الملف | استعمالات في lib | مراجع في الاختبارات |
|---|---|---|---|
| AarastBuildErrorScreen | `app.dart:660` | 1 | 0 |
| AccountContextSelectionScreen | `features/account_contexts/screens/account_context_selection_screen.dart:13` | 2 | 7 |
| AppLockScreen | `core/security/app_lock_gate.dart:54` | 1 | 2 |
| AppUpdateRequiredScreen | `core/widgets/app_update_gate.dart:27` | 1 | 0 |
| ContextGateHeldPage | `features/account_contexts/widgets/wedding_plan_context_gate.dart:190` | 3 | 0 |
| DeletionPendingScreen | `features/settings/screens/deletion_pending_screen.dart:20` | 3 | 3 |
| EmailSignInScreen | `features/auth/screens/email_sign_in_screen.dart:17` | 1 | 2 |
| JourneyPage | `core/experience_v3/aarast_journey.dart:1806` | 11 | 0 |
| JourneyQuestionPage | `core/experience_v3/aarast_journey.dart:1851` | 4 | 2 |
| LocalGuestDashboardScreen | `features/home/screens/local_guest_dashboard_screen.dart:28` | 3 | 18 |
| LocalPlanMigrationScreen | `features/onboarding/screens/local_plan_migration_screen.dart:30` | 3 | 7 |
| ParticipantGuestsScreen | `features/guests/screens/participant_guests_screen.dart:19` | 3 | 3 |
| ParticipantHomeScreen | `features/wedding_plans/screens/participant_home_screen.dart:45` | 3 | 6 |
| ParticipantLockedScreen | `features/shell/screens/participant_locked_screen.dart:11` | 1 | 3 |
| ParticipantPlanShell | `features/shell/screens/participant_plan_shell.dart:132` | 3 | 2 |
| ParticipantProvidersScreen | `features/marketplace/screens/participant_providers_screen.dart:16` | 3 | 3 |
| ParticipantTasksScreen | `features/tasks/screens/participant_tasks_screen.dart:35` | 3 | 3 |
| ProviderApprovedScreen | `features/provider_portal/screens/provider_approved_screen.dart:19` | 1 | 6 |
| ProviderBookingEndedScreen | `features/provider_portal/screens/provider_booking_screen.dart:255` | 1 | 1 |
| ProviderBookingScreen | `features/provider_portal/screens/provider_booking_screen.dart:33` | 1 | 4 |
| ProviderCalendarTab | `features/provider_portal/screens/provider_calendar_tab.dart:19` | 1 | 1 |
| ProviderChangesScreen | `features/provider_portal/screens/provider_changes_screen.dart:33` | 4 | 7 |
| ProviderChatRow | `features/provider_portal/screens/provider_chats_tab.dart:134` | 1 | 0 |
| ProviderChatsTab | `features/provider_portal/screens/provider_chats_tab.dart:21` | 1 | 3 |
| ProviderClaimPendingScreen | `features/provider_portal/screens/provider_claim_screen.dart:168` | 1 | 1 |
| ProviderClaimScreen | `features/provider_portal/screens/provider_claim_screen.dart:21` | 1 | 2 |
| ProviderHomeTab | `features/provider_portal/screens/provider_home_tab.dart:26` | 1 | 6 |
| ProviderPendingScreen | `features/provider_portal/screens/provider_pending_screen.dart:14` | 1 | 6 |
| ProviderProfileTab | `features/provider_portal/screens/provider_profile_tab.dart:25` | 1 | 11 |
| ProviderRejectedScreen | `features/provider_portal/screens/provider_rejected_screen.dart:16` | 1 | 2 |
| ProviderRequestsTab | `features/provider_portal/screens/provider_requests_tab.dart:56` | 1 | 4 |
| ProviderShareCard | `features/provider_portal/screens/provider_share_screen.dart:126` | 1 | 0 |
| ProviderSuspendedScreen | `features/provider_portal/screens/provider_suspended_screen.dart:16` | 1 | 1 |
| RouterErrorScreen | `core/routing/app_router.dart:668` | 1 | 0 |
| WeddingPlanShell | `features/shell/screens/wedding_plan_shell.dart:21` | 3 | 4 |

## النوافذ والأوراق والمنتقيات (موضع الفتح)

| الموضع | النوع | الواجهة | داخل | مداخل الدالة |
|---|---|---|---|---|
| `core/contacts/contact_picker_service.dart:51` | ورقة (رحلة) | `showJourneySheet` | method confirmAccess | 5 |
| `core/contacts/contact_picker_service.dart:161` | ورقة (غلاف أعرست) | `showAarastBottomSheet` | method _selectPhone | 1 |
| `core/experience_v3/aarast_journey_sheet.dart:56` | ورقة (رحلة) | `showJourneySheet` | fn confirmLeaveUnsaved | 3 |
| `core/offline/offline_status_widgets.dart:324` | ورقة (رحلة) | `showJourneySheet` | fn showPendingChangesSheet | 2 |
| `core/offline/offline_status_widgets.dart:467` | ورقة (رحلة) | `showJourneySheet` | fn _confirmDiscard | 1 |
| `core/push/push_permission_sheet.dart:32` | ورقة (رحلة) | `showJourneySheet` | fn showPushPermissionSheet | 1 |
| `core/widgets/aarast_share_sheet.dart:21` | ورقة (غلاف أعرست) | `showAarastBottomSheet` | fn showAarastShareSheet | 2 |
| `core/widgets/report_reason_sheet.dart:21` | ورقة (رحلة) | `showJourneySheet` | fn showReportReasonSheet | 2 |
| `features/auth/screens/otp_screen.dart:311` | ورقة (رحلة) | `showJourneySheet` | method _showCodeHelp | 2 |
| `features/auth/utils/auth_action_guard.dart:90` | ورقة (رحلة) | `showJourneySheet` | method requireAccount | 7 |
| `features/auth/widgets/account_methods_sheet.dart:25` | ورقة (رحلة) | `showJourneySheet` | fn showAccountMethods | 1 |
| `features/auth/widgets/account_methods_sheet.dart:39` | ورقة (رحلة) | `showJourneySheet` | fn showLinkPhoneSheet | 1 |
| `features/auth/widgets/unsent_switch_sheet.dart:13` | ورقة (رحلة) | `showJourneySheet` | fn askBeforeDroppingUnsent | 1 |
| `features/chat/screens/chat_screen.dart:469` | ورقة (رحلة) | `showJourneySheet` | method _openOptions | 2 |
| `features/chat/screens/chat_screen.dart:481` | ورقة (رحلة) | `showJourneySheet` | method _openOptions | 2 |
| `features/finance/screens/budget_category_details_screen.dart:423` | ورقة (رحلة) | `showJourneySheet` | method _pay | 1 |
| `features/finance/screens/budget_category_details_screen.dart:461` | ورقة (رحلة) | `showJourneySheet` | method _estimate | 1 |
| `features/finance/screens/budget_category_details_screen.dart:542` | ورقة (رحلة) | `showJourneySheet` | method _remove | 4 |
| `features/finance/screens/budget_category_details_screen.sheets.dart:165` | قائمة منبثقة | `PopupMenuButton` | method build | 4 |
| `features/finance/screens/cost_details_screen.dart:415` | ورقة (رحلة) | `showJourneySheet` | method _shareWithPlan | 2 |
| `features/finance/screens/cost_details_screen.dart:507` | ورقة (رحلة) | `showJourneySheet` | method _remove | 4 |
| `features/finance/screens/cost_details_screen.parts.dart:414` | قائمة منبثقة | `PopupMenuButton` | method build | 4 |
| `features/finance/screens/cost_form_screen.dart:633` | ورقة (رحلة) | `showJourneySheet` | method _pickProvider | 2 |
| `features/finance/screens/cost_form_screen.dart:656` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/finance/screens/cost_payment_screens.dart:186` | ورقة (رحلة) | `showJourneySheet` | method _move | 5 |
| `features/finance/screens/cost_payment_screens.dart:208` | ورقة (رحلة) | `showJourneySheet` | method _remind | 1 |
| `features/finance/screens/cost_payment_screens.details.dart:299` | ورقة (رحلة) | `showJourneySheet` | method _reverse | 1 |
| `features/finance/screens/funding_sources_screen.dart:303` | نافذة | `showDialog` | method _confirmDelete | 2 |
| `features/finance/screens/funding_sources_screen.dart:362` | ورقة (رحلة) | `showJourneySheet` | method _openSourceSheet | 4 |
| `features/finance/screens/funding_sources_screen.dart:466` | ورقة (رحلة) | `showJourneySheet` | method _checkPledge | 1 |
| `features/finance/screens/funding_sources_screen.dart:535` | ورقة (رحلة) | `showJourneySheet` | method _showLoan | 1 |
| `features/finance/screens/money_budget_screen.dart:293` | ورقة (رحلة) | `showJourneySheet` | method _editTotal | 1 |
| `features/finance/screens/money_budget_screen.dart:406` | ورقة (رحلة) | `showJourneySheet` | method _editShare | 1 |
| `features/finance/screens/money_overview_screen.dart:180` | ورقة مشاركة | `showAarastShareSheet` | method build | 4 |
| `features/finance/screens/money_overview_screen.dart:459` | ورقة (رحلة) | `showJourneySheet` | method _showHowCounted | 2 |
| `features/finance/screens/money_overview_screen.dart:692` | ورقة (رحلة) | `showJourneySheet` | method _moveDue | 1 |
| `features/finance/screens/money_overview_screen.funding.dart:48` | ورقة (رحلة) | `showJourneySheet` | method _arrived | 1 |
| `features/finance/screens/money_overview_screen.items.dart:339` | ورقة (رحلة) | `showJourneySheet` | method build | 4 |
| `features/finance/screens/money_overview_screen.pieces.dart:92` | قائمة منبثقة | `PopupMenuButton` | method build | 4 |
| `features/finance/widgets/due_date_sheets.dart:44` | منتقي تاريخ | `showDatePicker` | method _pick | 6 |
| `features/finance/widgets/due_date_sheets.dart:165` | منتقي تاريخ | `showDatePicker` | method _pick | 6 |
| `features/finance/widgets/funding_sheets.dart:64` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/finance/widgets/funding_widgets.dart:214` | منتقي تاريخ | `showDatePicker` | method _pickFirstRepayment | 1 |
| `features/finance/widgets/funding_widgets.dart:228` | منتقي تاريخ | `showDatePicker` | method _pickExpectedAt | 1 |
| `features/finance/widgets/mahr_fields.dart:171` | منتقي تاريخ | `showDatePicker` | fn pickMahrDueDate | 5 |
| `features/finance/widgets/money_cost_action_picker.dart:47` | ورقة (رحلة) | `showJourneySheet` | fn showMoneyCostActionPicker | 1 |
| `features/finance/widgets/payment_entry_form.dart:180` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/finance/widgets/payment_schedule_sheet.dart:34` | ورقة (رحلة) | `showJourneySheet` | fn showPaymentScheduleSheet | 2 |
| `features/finance/widgets/payment_schedule_sheet.dart:122` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/finance/widgets/payment_schedule_sheet.dart:185` | ورقة (رحلة) | `showJourneySheet` | method _remove | 4 |
| `features/finance/widgets/receipt_flows.dart:21` | ورقة (رحلة) | `showJourneySheet` | fn pickReceiptImage | 3 |
| `features/finance/widgets/receipt_flows.dart:113` | نافذة | `showDialog` | fn confirmRemoveReceipt | 2 |
| `features/finance/widgets/receipt_flows.dart:157` | نافذة | `showDialog` | fn showReceiptViewer | 2 |
| `features/guests/screens/guest_details_screen.dart:200` | قائمة منبثقة | `PopupMenuButton` | method build | 4 |
| `features/guests/screens/guest_details_screen.dart:632` | ورقة (رحلة) | `showJourneySheet` | method _sendInvitation | 1 |
| `features/guests/screens/guest_details_screen.dart:646` | ورقة (رحلة) | `showJourneySheet` | method _replaceLink | 1 |
| `features/guests/screens/guest_details_screen.dart:694` | ورقة (رحلة) | `showJourneySheet` | method _edit | 4 |
| `features/guests/screens/guest_details_screen.dart:778` | ورقة (رحلة) | `showJourneySheet` | method _delete | 3 |
| `features/guests/screens/guest_invite_screen.card.dart:297` | ورقة (رحلة) | `showJourneySheet` | fn _showPhotoSheet | 1 |
| `features/guests/screens/guest_list_screen.dart:505` | ورقة (رحلة) | `showJourneySheet` | method _overview | 1 |
| `features/guests/screens/guest_list_screen.dart:765` | ورقة (رحلة) | `showJourneySheet` | method _showGroupsSheet | 2 |
| `features/guests/screens/guest_list_screen.dart:814` | ورقة (رحلة) | `showJourneySheet` | method _showGuestSheet | 6 |
| `features/guests/screens/guest_list_screen.occasions.dart:329` | ورقة (رحلة) | `showJourneySheet` | fn _showAddMenu | 1 |
| `features/guests/screens/guest_send_screen.dart:437` | ورقة (رحلة) | `showJourneySheet` | method _start | 13 |
| `features/guests/widgets/guest_form_sheet.dart:257` | ورقة (رحلة) | `showJourneySheet` | method _createGroup | 2 |
| `features/guests/widgets/guest_groups_sheet.dart:59` | نافذة | `showDialog` | method _rename | 2 |
| `features/guests/widgets/guest_groups_sheet.dart:70` | نافذة | `showDialog` | method _delete | 3 |
| `features/guests/widgets/guest_groups_sheet.dart:227` | نافذة (غلاف أعرست) | `AarastDialog` | method build | 4 |
| `features/marketplace/screens/plan_bookings_screen.dart:159` | ورقة (رحلة) | `showJourneySheet` | method _askAgain | 1 |
| `features/marketplace/screens/provider_marketplace_screen.sections.dart:210` | ورقة (رحلة) | `showJourneySheet` | fn _openFilterSheet | 2 |
| `features/marketplace/screens/provider_marketplace_screen.sections.dart:405` | ورقة (رحلة) | `showJourneySheet` | fn _openSortSheet | 2 |
| `features/marketplace/screens/provider_requests_screen.dart:488` | ورقة (رحلة) | `showJourneySheet` | method _confirmChoice | 1 |
| `features/marketplace/screens/provider_requests_screen.dart:524` | ورقة (رحلة) | `showJourneySheet` | method _book | 2 |
| `features/marketplace/screens/provider_requests_screen.dart:570` | ورقة (رحلة) | `showJourneySheet` | method _decline | 2 |
| `features/marketplace/screens/provider_requests_screen.dart:617` | منتقي تاريخ | `showDatePicker` | method _changeDay | 2 |
| `features/marketplace/screens/provider_requests_screen.dart:687` | ورقة (رحلة) | `showJourneySheet` | method _cancelBooking | 1 |
| `features/marketplace/screens/quote_request_screen.dart:618` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/marketplace/screens/quote_request_screen.dart:659` | ورقة (رحلة) | `showJourneySheet` | method _pickGuests | 1 |
| `features/marketplace/screens/quote_request_screen.dart:676` | ورقة (رحلة) | `showJourneySheet` | method _pickGuests | 1 |
| `features/marketplace/widgets/provider_photo_gallery.dart:14` | نافذة | `showDialog` | fn showProviderPhotoGallery | 2 |
| `features/marketplace/widgets/provider_result_card.dart:1079` | ورقة (رحلة) | `showJourneySheet` | fn showProviderFeaturedSheet | 1 |
| `features/marketplace/widgets/quote_decision_sheets.dart:79` | منتقي تاريخ | `showDatePicker` | method _platformPicker | 1 |
| `features/more/screens/more_screen.dart:354` | ورقة (رحلة) | `showJourneySheet` | method _logout | 2 |
| `features/more/screens/more_screen.dart:377` | ورقة (رحلة) | `showJourneySheet` | method _changeAvatar | 1 |
| `features/more/widgets/participant_account_sections.dart:114` | ورقة (رحلة) | `showJourneySheet` | method _leave | 9 |
| `features/onboarding/screens/local_plan_migration_screen.dart:287` | ورقة (رحلة) | `showJourneySheet` | method _openChoice | 2 |
| `features/onboarding/screens/local_plan_migration_screen.dart:413` | ورقة (رحلة) | `showJourneySheet` | method _confirmDrop | 2 |
| `features/provider_portal/screens/provider_changes_screen.dart:184` | ورقة (رحلة) | `showJourneySheet` | method _send | 16 |
| `features/provider_portal/screens/provider_gallery_screen.dart:285` | ورقة (رحلة) | `showJourneySheet` | method _openPhoto | 1 |
| `features/provider_portal/screens/provider_offer_screen.dart:368` | ورقة (رحلة) | `showJourneySheet` | method _preview | 2 |
| `features/provider_portal/screens/provider_pending_screen.dart:112` | ورقة (رحلة) | `showJourneySheet` | method _preview | 2 |
| `features/provider_portal/screens/provider_profile_tab.dart:245` | ورقة (رحلة) | `showJourneySheet` | method build | 4 |
| `features/provider_portal/screens/provider_profile_tab.dart:286` | ورقة (رحلة) | `showJourneySheet` | method build | 4 |
| `features/provider_portal/screens/provider_profile_tab.dart:368` | ورقة (رحلة) | `showJourneySheet` | method _openEdit | 1 |
| `features/provider_portal/screens/provider_settings_screen.dart:167` | ورقة (رحلة) | `showJourneySheet` | method _confirm | 7 |
| `features/provider_portal/screens/provider_suspended_screen.dart:40` | ورقة (رحلة) | `showJourneySheet` | method _openBookings | 2 |
| `features/provider_portal/widgets/provider_booking_aftercare.dart:233` | ورقة (رحلة) | `showJourneySheet` | method _outcome | 2 |
| `features/provider_portal/widgets/provider_booking_aftercare.dart:311` | ورقة (رحلة) | `showJourneySheet` | fn _askText | 2 |
| `features/provider_portal/widgets/provider_booking_sheets.dart:24` | ورقة (رحلة) | `showJourneySheet` | fn showProviderConfirmSheet | 2 |
| `features/provider_portal/widgets/provider_booking_sheets.dart:37` | ورقة (رحلة) | `showJourneySheet` | fn showProviderCancelSheet | 1 |
| `features/provider_portal/widgets/provider_day_sheet.dart:23` | ورقة (رحلة) | `showJourneySheet` | fn showProviderDaySheet | 1 |
| `features/provider_portal/widgets/provider_decline_sheet.dart:54` | ورقة (رحلة) | `showJourneySheet` | fn showProviderDeclineSheet | 1 |
| `features/provider_portal/widgets/provider_join_parts.dart:21` | ورقة (رحلة) | `showJourneySheet` | fn providerPickOption | 5 |
| `features/provider_portal/widgets/provider_joining_service_sheet.dart:27` | ورقة (رحلة) | `showJourneySheet` | fn showProviderJoiningServiceSheet | 1 |
| `features/provider_portal/widgets/provider_listing_sheet.dart:23` | ورقة (رحلة) | `showJourneySheet` | fn showProviderListingSheet | 1 |
| `features/provider_portal/widgets/provider_quick_offer_sheet.dart:38` | ورقة (رحلة) | `showJourneySheet` | fn showProviderQuickOffer | 1 |
| `features/provider_portal/widgets/provider_withdraw_sheet.dart:19` | ورقة (رحلة) | `showJourneySheet` | fn showProviderWithdrawSheet | 1 |
| `features/settings/screens/deletion_pending_screen.dart:44` | ورقة (رحلة) | `showJourneySheet` | method _signOut | 1 |
| `features/settings/widgets/change_phone_sheet.dart:35` | ورقة (رحلة) | `showJourneySheet` | fn showChangePhoneSheet | 3 |
| `features/settings/widgets/set_password_sheet.dart:24` | ورقة (رحلة) | `showJourneySheet` | fn showSetPasswordSheet | 3 |
| `features/sharing/screens/edit_shared_member_screen.dart:407` | ورقة (رحلة) | `showJourneySheet` | method _confirmRemove | 1 |
| `features/sharing/screens/invite_decision_screen.dart:370` | ورقة (رحلة) | `showJourneySheet` | method _confirmDecline | 1 |
| `features/sharing/screens/invite_decision_screen.dart:476` | ورقة (رحلة) | `showJourneySheet` | method _showCodeHelp | 2 |
| `features/sharing/screens/sharing_screen.dart:319` | ورقة (رحلة) | `showJourneySheet` | method _confirmCancel | 1 |
| `features/sharing/widgets/add_participant_sheet.dart:35` | ورقة (رحلة) | `showJourneySheet` | fn showAddParticipantSheet | 3 |
| `features/sharing/widgets/invite_link_copy.dart:32` | ورقة (رحلة) | `showJourneySheet` | fn _showManualCopy | 1 |
| `features/shell/widgets/plan_quick_add_sheet.dart:95` | ورقة (رحلة) | `showJourneySheet` | fn showPlanQuickAddSheet | 1 |
| `features/support/screens/support_screen.dart:371` | نافذة | `showDialog` | method _confirmAndSend | 1 |
| `features/tasks/screens/create_task_screen_privacy.dart:86` | نافذة | `showDialog` | method _shareWithPlan | 2 |
| `features/tasks/screens/create_task_screen.dart:382` | منتقي تاريخ | `showDatePicker` | method _pickDate | 9 |
| `features/tasks/screens/task_details_screen.dart:653` | ورقة (رحلة) | `showJourneySheet` | method _onMenu | 2 |
| `features/tasks/screens/task_details_screen.reminder.dart:45` | منتقي وقت | `showTimePicker` | method _pickReminder | 1 |
| `features/tasks/screens/task_details_screen.sheets.dart:313` | قائمة منبثقة | `PopupMenuButton` | method build | 4 |
| `features/tasks/screens/task_timeline_screen.dart:516` | ورقة مشاركة | `showAarastShareSheet` | method _share | 1 |
| `features/tasks/screens/task_timeline_screen.starter.dart:56` | ورقة (رحلة) | `showJourneySheet` | fn _openTaskStarterSheet | 1 |
| `features/tasks/widgets/task_checklist_section.dart:52` | ورقة (رحلة) | `showJourneySheet` | method _rename | 2 |
| `features/tasks/widgets/task_link_sheet.dart:21` | ورقة (رحلة) | `showJourneySheet` | fn showTaskLinkSheet | 1 |
| `features/tasks/widgets/task_message_offer.dart:47` | ورقة (رحلة) | `showJourneySheet` | fn offerTaskMessage | 1 |
| `features/tasks/widgets/task_postpone.dart:16` | منتقي تاريخ | `showDatePicker` | fn pickTaskDate | 3 |
| `features/tasks/widgets/task_postpone.dart:30` | ورقة (رحلة) | `showJourneySheet` | fn showTaskPostponeSheet | 2 |
| `features/wedding_day/widgets/plan_event_sheet.dart:25` | ورقة (رحلة) | `showJourneySheet` | fn showPlanEventSheet | 6 |
| `features/wedding_day/widgets/plan_event_sheet.dart:107` | منتقي تاريخ | `showDatePicker` | method _pickDay | 1 |
| `features/wedding_day/widgets/plan_event_sheet.dart:129` | منتقي وقت | `showTimePicker` | method _pickSlot | 1 |
| `features/wedding_plans/screens/my_wedding_plans_screen.dart:46` | ورقة (رحلة) | `showJourneySheet` | fn showPlanSwitcherSheet | 3 |
| `features/wedding_plans/screens/plan_assistant_screen.dart:131` | ورقة (رحلة) | `showJourneySheet` | method _ensureConsent | 1 |
| `features/wedding_plans/screens/plan_management_screen.plan_edit.dart:167` | ورقة (رحلة) | `showJourneySheet` | method _confirmArchive | 1 |
| `features/wedding_plans/screens/plan_management_screen.plan_edit.dart:222` | ورقة (رحلة) | `showJourneySheet` | method _confirmDelete | 2 |
| `features/wedding_plans/screens/plan_management_screen.plan_edit.dart:253` | ورقة (رحلة) | `showJourneySheet` | method _confirmDelete | 2 |
| `features/wedding_plans/widgets/dashboard/aarast_dashboard_moments.dart:63` | ورقة (رحلة) | `showJourneySheet` | fn _showMoments | 1 |
| `features/wedding_plans/widgets/dashboard/aarast_dashboard_suggestions.dart:107` | ورقة (رحلة) | `showJourneySheet` | method _answer | 7 |
| `features/wedding_plans/widgets/plan_details_view.dart:160` | منتقي تاريخ | `showDatePicker` | method _pickFirstDay | 2 |
| `features/wedding_plans/widgets/postpone_sheet.dart:33` | ورقة (رحلة) | `showJourneySheet` | fn showPostponeSheet | 6 |
| `features/wedding_plans/widgets/postpone_sheet.dart:115` | منتقي تاريخ | `showDatePicker` | method _pick | 6 |
| `features/welcome_gateway/screens/smart_welcome_screen.dart:467` | ورقة (رحلة) | `showJourneySheet` | method _replacePhonePlan | 1 |
| `features/welcome_gateway/screens/smart_welcome_screen.dart:996` | ورقة (رحلة) | `showJourneySheet` | method _pickDayInMonth | 2 |
| `features/welcome_gateway/screens/smart_welcome_screen.dart:1016` | ورقة (رحلة) | `showJourneySheet` | method _pickLaterMonth | 1 |
| `features/welcome_gateway/screens/smart_welcome_screen.dart:1029` | ورقة (رحلة) | `showJourneySheet` | method _pickOtherCity | 1 |
| `shared/widgets/contact_phone_field.dart:198` | ورقة (غلاف أعرست) | `showAarastBottomSheet` | method _pickPlanContact | 1 |

## ما يغطي الحالات الستة من خارج الشاشة (قرئ في الكود)

- الجلسة المنتهية: في مكان واحد، `app.dart:815-895` (يحوّل إلى `/login?expired=1` ومعه مكان الرجوع)، ولا تتولاها شاشة بنفسها.
- بلا اتصال: طبقة البيانات (`OfflineReads` و`OfflineWrites` و`readCachedFirst`، قرار D85) وشريط `OfflineStatusBanner`؛ والقياس الأعمق في جانب العمل بلا اتصال (13د).
- بلا صلاحية: الحارسان `WeddingPlanContextGate` و`ProviderAuthGate`، وشاشة `ParticipantLockedScreen` وتبويبات المشارك المقفلة (`participantPlanTab`)، ورسالة القسم المغلق مع من يفتحه (`wedding_plan_context_gate.dart:137-160`).
- البيانات الكثيرة: قوائم المهام والضيوف والإشعارات والمحادثات تُبنى بالطلب، وشاشات المال (`money_overview_screen.items.dart`) تعرض ما حُمّل بـ`Column` مع زر «المزيد» (21 موضع `map` أو `for`).
- النص الطويل: `maxLines` و`TextOverflow` و`FittedBox` و`Flexible`؛ وفحص 2.0 و1.3 لم يظهر فيه فيض في 12 شاشة (`a11y/raw-extra-scale2.txt`: لا سطر `PUMP`).

## الناقص المؤكد، بملف:سطر

الفحص بالرموز يعطي `D` أو `I` في أغلب الخانات، فالقراءة هي التي كشفت النقص:

| الناقص | الشاشة أو العنصر | الدليل |
|---|---|---|
| هدف لمس أقل من 48 | وسم البطاقة العليا (الرئيسية «اعرض المراحل» والمال «سجّل من أين مالك»، وموضعان قابلان للنقر غيرهما لم يُشغَّلا) | `aarast_journey_hero.dart:266-284`، قيس 104×38 و161×38 بخط 1.3 و92×33 و136×33 بخط 1.0 |
| هدف لمس أقل من 48 عرضًا | الشريحة ذات الاسم القصير («أنا» في إضافة مهمة) | `aarast_journey.dart:444-449` (حد الارتفاع 48 دون حد للعرض)، قيس 42.2×48 |
| هدف لمس 40 | رابطا «الخصوصية» و«الشروط» في المساعدة | `support_screen.dart:297` (`AarastV3Size.mark`)، قيس 160×40 |
| هدف لمس 46 بخط عادي | صف البند في الميزانية | `money_budget_screen.rows.dart:138`، قيس 328×46 بخط 1.0 |
| زر بلا اسم | صورة الحساب في «المزيد» (تلميح بلا وسم) | `more_screen.dart:555-562` |
| تباين الوردي دون 4.5 | لون العروسة على الخلفية وعلى لونه الفاتح | `aarast_journey_profile.dart:192-196`؛ `money_budget_screen.dart:242`؛ `chat_screen.dart:858` |
| اسم الشاشة لقارئ الشاشة | 15 مسارًا بلا عقد، و12 تحت عقد عام | `aarast_v3_adaptive.dart:351-421` |
| فقدان ما كُتب عند الرجوع | عرض المزود وردّه على التقييم | `provider_offer_screen.dart:45-46`، `provider_review_screen.dart:30` (لا مسودة ولا تأكيد خروج) |
| مسار الاستئناف | المساعد `/wedding-plans/:id/assistant` يقرؤه الحارس `viewPlan` وتقرؤه خريطة الاستئناف `unknown` | `app_router.wedding_plans.dart:25-30` و`app_router.dart:633` |

## الحدود

- الأدوار الأربعة من حقوق الحارس في الكود، وما مُشي كل دور على التطبيق الحقيقي (لا رحلات ولا محاكٍ في هذه المرحلة).
- فحوص سهولة الاستعمال شُغّلت على 12 شاشة رئيسية بحالة بيانات واحدة (ممتلئة)، لا على حالات الفراغ والخطأ ولا على الأوراق والنوافذ الـ148.
- الرموز D وI و`-` بحث نصي عن أسماء المكونات والحقول، لا تثبت أن الحالة تعمل.
