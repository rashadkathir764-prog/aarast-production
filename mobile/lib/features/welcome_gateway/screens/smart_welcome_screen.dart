import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart' show ApiClient;
import '../../../core/offline/offline_sync_service.dart';
import '../../../core/push/push_permission_moment.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/utils/amount_words.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/hijri_date.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContextController;
import '../../auth/auth_api.dart' show AuthController, AuthStatus;
import '../../catalogs/catalogs_api.dart' show ReferenceCatalogProvider;
import '../../finance/finance_api.dart'
    show
        FinanceApi,
        MahrBudgetChoice,
        MahrFields,
        mahrChoiceOnScreen,
        revealMahrChoice,
        MoneyInputFormatter,
        formatMoneyInputValue,
        moneyStarterPlanItemNames,
        pickMahrDueDate;
import '../../marketplace/marketplace_api.dart' show MarketplaceApi;
import '../../more/more_api.dart' show confirmSignOut;
import '../../sharing/sharing_api.dart' show SharingProvider;
import '../../onboarding/onboarding_api.dart'
    show
        DraftMahr,
        GuestOnboardingDraft,
        GuestOnboardingPath,
        GuestOnboardingStorage,
        GuestPersona,
        WeddingLocationDraft;
import '../../tasks/tasks_api.dart' show taskStarterCountFor;
import '../../wedding_plans/wedding_plans_api.dart'
    show OnboardingCompleteRequest, WeddingPlansProvider;

part 'smart_welcome_screen.start.dart';
part 'smart_welcome_screen.plan.dart';
part 'smart_welcome_screen.day.dart';
part 'smart_welcome_screen.mahr.dart';

/// The start of the journey (prototype a02 to a08): what you want to do,
/// whose wedding, your name and the date, the city and a rough budget, the
/// mahr (a06), and «خطتك جاهزة». The plan is kept on the phone first; the
/// account is asked for only when it is saved.
enum _WelcomeStep { start, whose, nameDate, placeBudget, mahr, ready }

/// The questions after «خطة مين؟»: the name and the day, the city and the
/// budget, the mahr. a06's «في اليمن ولا برا؟» is after V1 (y01).
const _questionCount = 3;

/// The months on the screen from this one; later ones are in a sheet.
const _monthsOnScreen = 6;

/// The cities seeded in the provider directory, used until the live list
/// arrives (or when offline with nothing cached).
const _fallbackCities = ['صنعاء', 'عدن', 'تعز', 'إب', 'الحديدة', 'المكلا'];

class SmartWelcomeScreen extends StatefulWidget {
  const SmartWelcomeScreen({this.newPlan = false, super.key});

  /// w11 «خطة جديدة»: a signed-in person adds another plan. The steps start
  /// at «خطة مين؟» (a02b), since «أهلًا فيك» offers signing in and the
  /// provider path, and a phone plan kept for later is left alone.
  final bool newPlan;

  @override
  State<SmartWelcomeScreen> createState() => _SmartWelcomeScreenState();
}

class _SmartWelcomeScreenState extends State<SmartWelcomeScreen>
    with WidgetsBindingObserver {
  late _WelcomeStep _step = widget.newPlan
      ? _WelcomeStep.whose
      : _WelcomeStep.start;
  GuestPersona _persona = GuestPersona.groom;

  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();

  /// D195: the plan's one currency, asked with its budget; every amount of
  /// the plan is in it, and it is fixed once money is recorded.
  String _currency = 'YER';
  // a06: the mahr, what was handed over or received, the rest's day.
  final _mahrTotalController = TextEditingController();
  final _mahrSettledController = TextEditingController();
  DateTime? _mahrDueDate;
  // D171, D174-2 (B5): «منه مؤخّر» and its optional day.
  final _mahrDeferredController = TextEditingController();
  DateTime? _mahrDeferredDueDate;
  String? _mahrDeferredError;

  /// «أكثر من المهر نفسه» belongs under the settled field, as on c-mahr.
  String? _mahrSettledError;
  DateTime? _date;
  bool _dateUnknown = false;
  String? _city;
  bool _budgetSkipped = false;
  List<String> _cities = _fallbackCities;

  /// The directory's id of each city, to count its providers on «جاهزة».
  Map<String, String> _cityIds = const {};

  /// How many providers the chosen city has; null while unknown (offline,
  /// a city typed by hand, or not asked yet).
  int? _providerCount;
  String? _providerCountCity;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.newPlan) _loadSavedDraft();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCities();
      _askWaitingInvites();
    });
  }

  /// RA-MO-337: who signed up or signed in after an invite was sent to his
  /// number had no way to it but the link; the invites waiting for the
  /// signed-in number are asked here (`GET /api/v1/invites/mine`), and the
  /// invite door opens the one waiting.
  void _askWaitingInvites() {
    if (!mounted || widget.newPlan || !_isAuthenticated()) return;
    _maybeRead<SharingProvider>()?.loadMyInvites();
  }

  /// RA-MO-114: what was typed inside a step was kept only as the step was
  /// left, and a change made after «جاهزة» only on its next tap; the system
  /// closing the app in the background lost both. Going to the background
  /// keeps them: the steps' progress, or the plan already kept.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden) {
      return;
    }
    if (widget.newPlan) return;
    if (_keptPlanId != null) {
      if (!_saving) unawaited(_keepPlan());
      return;
    }
    _keepProgress(_step);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameController.dispose();
    _budgetController.dispose();
    _mahrTotalController.dispose();
    _mahrSettledController.dispose();
    _mahrDeferredController.dispose();
    super.dispose();
  }

  /// a06's answer, or null for «ما اتفقنا بعد» (nothing typed).
  DraftMahr? get _mahr {
    final total = MahrFields.amountOf(_mahrTotalController);
    if (total == null || total <= 0) return null;
    final settled = MahrFields.amountOf(_mahrSettledController) ?? 0;
    final deferred = MahrFields.amountOf(_mahrDeferredController) ?? 0;
    return DraftMahr(
      total: '$total',
      settled: '$settled',
      remainingDueDate: settled + deferred < total ? _mahrDueDate : null,
      deferredAmount: deferred > 0 ? '$deferred' : null,
      deferredDueDate: deferred > 0 ? _mahrDeferredDueDate : null,
    );
  }

  /// Nothing worth saving as a mahr yet, so «التالي» has nothing to do.
  bool get _mahrTotalMissing =>
      (MahrFields.amountOf(_mahrTotalController) ?? 0) <= 0;

  /// D114: the groom's answer, the mahr on its own until he says otherwise.
  bool _mahrInBudget = false;

  /// The choice on a06; it is seen once before the step is left.
  final _mahrChoiceKey = GlobalKey();
  final _mahrFieldsKey = GlobalKey();
  bool _mahrChoiceSeen = false;
  bool _mahrChoiceAsked = false;

  /// D114: asked once both figures are typed on a groom's plan: until the
  /// mahr is typed the question has nothing in it, and there each answer
  /// can say what it means in his own numbers.
  bool get _asksMahrInBudget =>
      _persona != GuestPersona.bride &&
      !_budgetSkipped &&
      _budget != null &&
      !_mahrTotalMissing;

  /// What the plan is made with: «inside» only where it was asked and
  /// chosen; otherwise nothing, so the plan keeps the start (on its own).
  bool? get _budgetIncludesMahr =>
      _asksMahrInBudget && _mahrInBudget ? true : null;

  /// «التالي» on a06: what is typed must hold together. It is only enabled
  /// with an amount (_mahrTotalMissing), and the line under the fields says
  /// so while it is missing.
  void _confirmMahr() {
    final total = MahrFields.amountOf(_mahrTotalController) ?? 0;
    final settled = MahrFields.amountOf(_mahrSettledController) ?? 0;
    if (settled > total) {
      setState(() => _mahrSettledError = 'أكثر من المهر نفسه');
      return;
    }
    // The server's rule: the deferred part within what was not handed over.
    if ((MahrFields.amountOf(_mahrDeferredController) ?? 0) > total - settled) {
      setState(() => _mahrDeferredError = context.text.mahrDeferredTooMuch);
      return;
    }
    // D114: typed with the keyboard up, the choice sat under it and this
    // press left the step without it; the first press brings it into view.
    if (_asksMahrInBudget && !_mahrChoiceSeen) {
      _mahrChoiceSeen = true;
      if (!mahrChoiceOnScreen(_mahrChoiceKey)) {
        // The press went to showing the choice: it says so.
        setState(() => _mahrChoiceAsked = true);
        revealMahrChoice(_mahrChoiceKey, near: _mahrFieldsKey);
        return;
      }
    }
    _toReady();
  }

  /// «ما اتفقنا بعد»: a real answer; the home keeps the step to take later.
  void _skipMahr() {
    _mahrTotalController.clear();
    _mahrSettledController.clear();
    _mahrDeferredController.clear();
    _mahrDueDate = null;
    _mahrDeferredDueDate = null;
    _toReady();
  }

  Future<void> _pickMahrDeferredDueDate() async {
    final picked = await pickMahrDueDate(
      context,
      _mahrDeferredDueDate,
      accent: _profile.accent,
    );
    if (picked != null && mounted) {
      setState(() => _mahrDeferredDueDate = picked);
    }
  }

  Future<void> _pickMahrDueDate() async {
    final picked = await pickMahrDueDate(
      context,
      _mahrDueDate,
      accent: _profile.accent,
    );
    if (picked != null && mounted) setState(() => _mahrDueDate = picked);
  }

  String get _name => _nameController.text.trim();

  int? get _budget {
    final digits = _budgetController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(digits);
    return value == null || value <= 0 ? null : value;
  }

  String get _personaCode => _persona == GuestPersona.bride ? 'BRIDE' : 'GROOM';

  String get _planTitle => 'عرس $_name';

  void _goTo(_WelcomeStep step) {
    setState(() {
      _step = step;
      _error = null;
    });
    _keepProgress(step);
  }

  /// The step a closed app resumes at from the door («كمّل خطتي»), and the
  /// name it shows there; null when nothing was answered yet.
  _WelcomeStep? _resumeStep;

  /// The steps a closed app resumes at: each comes after the side (groom
  /// or bride) was chosen. The door, «خطة مين؟» and «جاهزة» hold no
  /// answer of their own (and «جاهزة» keeps the plan itself).
  static const _resumable = {
    _WelcomeStep.nameDate,
    _WelcomeStep.placeBudget,
    _WelcomeStep.mahr,
  };

  /// Phone writes in the order they were asked, so an older one never
  /// lands over a newer one.
  Future<void> _storageQueue = Future.value();

  void _queueStorage(Future<void> Function(GuestOnboardingStorage) write) {
    final storage = _maybeRead<GuestOnboardingStorage>();
    if (storage == null) return;
    _storageQueue = _storageQueue.then((_) async {
      try {
        await write(storage);
      } on Object {
        // The answers stay on the screen; only a resume after a closed app
        // is lost, which is no reason to stop the person here.
      }
    });
  }

  /// J1-02: every answered step is kept on the phone as it is left, so a
  /// closed app resumes there. A new plan (w11) is made on the server at
  /// once, and a plan already kept is saved again on «جاهزة» instead.
  void _keepProgress(_WelcomeStep step) {
    if (widget.newPlan || _keptPlanId != null) return;
    if (!_resumable.contains(step)) return;
    final answers = _progressDraft();
    _resumeStep = step;
    _queueStorage((storage) => storage.saveProgress(answers, step: step.name));
  }

  /// What was answered so far, unanswered questions left empty (not the
  /// «ما حددنا بعد» a finished plan reads them as).
  GuestOnboardingDraft _progressDraft() {
    return GuestOnboardingDraft(
      planName: _name.isEmpty ? null : _planTitle,
      selectedPath: GuestOnboardingPath.weddingUser,
      persona: _persona,
      governorate: _city,
      city: _city,
      district: null,
      neighborhood: null,
      street: null,
      addressNote: null,
      weddingDate: _dateUnknown ? null : _date,
      weddingDateUnknown: _dateUnknown,
      priorities: const [],
      currency: _currency,
      estimatedBudget: _budgetSkipped ? null : _budget?.toString(),
      budgetSkipped: _budgetSkipped,
      selectedCategoryKeys: const [],
      mahr: _mahr,
      budgetIncludesMahr: _budgetIncludesMahr,
    );
  }

  void _back() {
    switch (_step) {
      case _WelcomeStep.start:
        return;
      case _WelcomeStep.whose:
        if (widget.newPlan) {
          context.canPop() ? context.pop() : context.go(AppRouter.home);
        } else {
          _goTo(_WelcomeStep.start);
        }
      case _WelcomeStep.nameDate:
        _goTo(_WelcomeStep.whose);
      case _WelcomeStep.placeBudget:
        _goTo(_WelcomeStep.nameDate);
      case _WelcomeStep.mahr:
        _goTo(_WelcomeStep.placeBudget);
      case _WelcomeStep.ready:
        _goTo(_WelcomeStep.mahr);
    }
  }

  void _choosePersona(GuestPersona persona) {
    setState(() => _persona = persona);
    _goTo(_WelcomeStep.nameDate);
  }

  /// A link tapped before its question has what it needs says what is
  /// missing, rather than doing nothing.
  bool _nameMissing = false;
  bool _cityMissing = false;

  /// «ما حددنا الموعد بعد»: a full answer, the date is set later.
  void _skipDate() {
    if (_name.isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    setState(() {
      _dateUnknown = true;
      _date = null;
    });
    _goTo(_WelcomeStep.placeBudget);
  }

  /// «أكمل بدون ميزانية»: the plan starts without a total.
  void _skipBudget() {
    if (_city == null) {
      setState(() => _cityMissing = true);
      return;
    }
    _budgetController.clear();
    setState(() => _budgetSkipped = true);
    _goTo(_WelcomeStep.mahr);
  }

  void _toReady() {
    _goTo(_WelcomeStep.ready);
    _countProviders();
    // J1-02: «جاهزة» says the plan is on this phone, so it is, before any
    // button. Signed in, «افتح خطتي» makes it on the server instead.
    _planKept = false;
    _readyVisits += 1;
    if (!_isAuthenticated()) unawaited(_keepPlan());
  }

  /// The real number of providers in the chosen city, for «جاهزة». Nothing
  /// is said about a number the directory did not give.
  Future<void> _countProviders() async {
    final city = _city;
    final id = city == null ? null : _cityIds[city];
    final api = _maybeRead<MarketplaceApi>();
    if (city == _providerCountCity) return;
    setState(() {
      _providerCount = null;
      _providerCountCity = null;
    });
    if (id == null && _cityIds.isNotEmpty) {
      // The directory answered and this city (typed by hand) is not in it:
      // no providers there yet, which is a real answer, not «offline».
      setState(() {
        _providerCount = 0;
        _providerCountCity = city;
      });
      return;
    }
    if (id == null || api == null) return;
    try {
      final page = await api.getProvidersPage(cityId: id, limit: 1);
      if (!mounted || _city != city) return;
      setState(() {
        _providerCount = page.total;
        _providerCountCity = city;
      });
    } on Object {
      // Offline: the row names the city without a number.
    }
  }

  T? _maybeRead<T>() {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _loadCities() async {
    final api = _maybeRead<MarketplaceApi>();
    if (api == null) return;
    try {
      final cities = await api.getCities();
      final ids = {
        for (final city in cities)
          if (city.nameAr.trim().isNotEmpty) city.nameAr.trim(): city.id,
      };
      if (!mounted || ids.isEmpty) return;
      setState(() {
        _cities = ids.keys.toList();
        _cityIds = ids;
      });
    } on Object {
      // Offline with nothing cached: the seeded cities stay.
    }
  }

  /// A finished plan already on this phone («عرس محمد»): the door opens it
  /// instead of starting a second one over it (the phone keeps one).
  String? _phonePlanTitle;

  /// «مو خطتك؟»: the phone keeps one plan, so a new one takes its place,
  /// once the person said the other is dropped from this phone.
  Future<void> _replacePhonePlan() async {
    final title = _phonePlanTitle ?? 'الخطة التي على هذا الجوال';
    final confirmed = await showJourneySheet<bool>(
      context: context,
      profile: JourneyProfile.groom,
      builder: (sheetContext) => JourneySheetBody(
        title: 'بدء خطة جديدة مكان $title؟',
        subtitle: 'ستُحذف $title من هذا الجوال، ولا يمكن استرجاعها.',
        children: [
          JourneyButton(
            key: const ValueKey('door-replace-confirm'),
            label: context.say('نعم، ابدأ من جديد', 'نعم، ابدئي من جديد'),
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton.quiet(
            label: context.say('لا، أبقِها', 'لا، أبقيها'),
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final storage = context.read<GuestOnboardingStorage>();
    final draft = await storage.loadDraft();
    await storage.clearDraft();
    final planId = draft?.guestPlanId;
    final offline = _maybeRead<OfflineSyncService>();
    if (planId != null && planId.trim().isNotEmpty) {
      await offline?.database.deletePlanGraph(planId);
      await offline?.refreshStatus();
    }
    if (!mounted) return;
    setState(() {
      _phonePlanTitle = null;
      _resumeStep = null;
    });
    _goTo(_WelcomeStep.whose);
  }

  Future<void> _loadSavedDraft() async {
    final storage = context.read<GuestOnboardingStorage>();
    final draft = await storage.loadDraft();
    if (!mounted) return;
    if (draft != null && draft.isCompleteGuestPlan) {
      setState(() => _phonePlanTitle = draft.planName?.trim() ?? 'خطتك');
      return;
    }
    if (draft?.selectedPath == GuestOnboardingPath.provider) {
      context.go(AppRouter.providerApply);
      return;
    }
    // J1-02: the steps answered before the app closed; the door offers
    // them back («كمّل خطتي») at the step reached.
    final progress = await storage.loadProgress();
    if (!mounted) return;
    final answers = progress?.draft ?? draft;
    if (answers == null || !answers.hasPersona) return;
    final dayPassed = _restore(answers);
    final step = _WelcomeStep.values.asNameMap()[progress?.step];
    setState(
      // A day that passed is asked for again, at its own step.
      () => _resumeStep = !dayPassed && _resumable.contains(step)
          ? step
          : _WelcomeStep.nameDate,
    );
  }

  /// Puts the kept answers back; true when the wedding day among them has
  /// passed and was left out (D112, Q-16: the progress stays, a past day
  /// does not; it came back as it was, a plan dated in the past).
  bool _restore(GuestOnboardingDraft draft) {
    final kept = draft.weddingDate;
    // D11: today in Sana'a, as every day of the plan is counted.
    final dayPassed = kept != null && daysUntilPlanDay(kept) < 0;
    final name = draft.planName?.trim() ?? '';
    _nameController.text = name.startsWith('عرس ') ? name.substring(4) : name;
    _budgetController.text = formatMoneyInputValue(draft.estimatedBudget);
    setState(() {
      _persona = draft.persona == GuestPersona.bride
          ? GuestPersona.bride
          : GuestPersona.groom;
      _date = dayPassed ? null : kept;
      _dateUnknown = draft.weddingDateUnknown;
      _city = draft.city;
      _currency = switch (draft.currency?.trim().toUpperCase()) {
        final code? when code == 'SAR' || code == 'USD' => code,
        _ => 'YER',
      };
      _budgetSkipped = draft.budgetSkipped;
      final mahr = draft.mahr;
      if (mahr != null) {
        _mahrTotalController.text = formatMoneyInputValue(mahr.total);
        _mahrSettledController.text = formatMoneyInputValue(mahr.settled);
        _mahrDueDate = mahr.remainingDueDate;
        if (mahr.deferredAmount case final deferred?) {
          _mahrDeferredController.text = formatMoneyInputValue(deferred);
        }
        _mahrDeferredDueDate = mahr.deferredDueDate;
      }
      _mahrInBudget = draft.budgetIncludesMahr ?? false;
    });
    return dayPassed;
  }

  ReferenceCatalogData _catalogs() {
    final catalogs = _maybeRead<ReferenceCatalogProvider>();
    final items = moneyStarterPlanItemNames(
      catalogs?.catalogFor('money.starter.categories'),
      _personaCode,
    );
    final tasks = taskStarterCountFor(
      catalogs?.catalogFor('tasks.starter'),
      _personaCode,
    );
    return (items: items, taskCount: tasks);
  }

  WeddingLocationDraft get _location =>
      WeddingLocationDraft.fromLegacyFields(governorate: _city, city: _city);

  GuestOnboardingDraft _draft() {
    return GuestOnboardingDraft.quickLocalPlanSetup(
      planName: _planTitle,
      persona: _persona,
      location: _location,
      weddingDate: _dateUnknown ? null : _date,
      currency: _currency,
      estimatedBudget: _budgetSkipped ? null : _budget?.toString(),
      startingItemNames: _catalogs().items,
      mahr: _mahr,
      budgetIncludesMahr: _budgetIncludesMahr,
    );
  }

  /// RA-MO-337: the invite waiting for the signed-in number, if any: its id
  /// and «من محمد · عرس محمد» (who asks, and for which wedding).
  ({String id, String line})? _waitingInvite(BuildContext context) {
    if (!_isAuthenticated()) return null;
    final SharingProvider sharing;
    try {
      sharing = context.watch<SharingProvider>();
    } on ProviderNotFoundException {
      return null;
    }
    final invite = sharing.waitingInvite;
    if (invite == null) return null;
    final from = invite.inviterName?.trim() ?? '';
    final plan = invite.weddingPlanTitle?.trim() ?? '';
    return (
      id: invite.id,
      line: factsLine([
        if (from.isNotEmpty) 'من $from',
        if (plan.isNotEmpty) plan,
      ]),
    );
  }

  bool _isAuthenticated() {
    final auth = _maybeRead<AuthController>();
    return auth?.status == AuthStatus.authenticated;
  }

  /// The phone plan kept from «جاهزة», so going back and saving again
  /// keeps the same plan, not a second one.
  String? _keptPlanId;
  DateTime? _keptAt;

  /// The answers on «جاهزة» now are the ones kept on the phone.
  bool _planKept = false;

  /// Each arrival on «جاهزة», so a save that began on an earlier one does
  /// not count for answers changed since.
  int _readyVisits = 0;

  /// Keeps the plan on the phone, then opens [route]; a plan «جاهزة»
  /// already kept opens at once. Saving with the number opens over this
  /// screen, so its back arrow returns to «جاهزة» with every answer.
  Future<void> _keepOnPhone(String route, {bool over = false}) async {
    if (!_planKept && !await _keepPlan()) return;
    if (!mounted) return;
    if (over) {
      context.push(route);
    } else {
      context.go(route);
    }
  }

  /// Keeps the plan on the phone under one id. The items «جاهزة» promised
  /// («12 بند لعرسك») go into its money at once, as an account plan gets
  /// them from the server. False when the phone could not keep it (said on
  /// the screen).
  Future<bool> _keepPlan() async {
    if (_saving) return false;
    final visit = _readyVisits;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = _keptAt ?? appNow();
    final planId = _keptPlanId ?? 'local-guest-${now.microsecondsSinceEpoch}';
    final draft = _draft().copyWith(
      guestPlanId: planId,
      createdAt: now,
      isGuestPlan: true,
      needsSync: true,
    );
    try {
      await _maybeRead<FinanceApi>()?.replaceMoneyBudget(
        planId: planId,
        totalBudget: draft.estimatedBudget,
        currency: draft.currency ?? 'YER',
        // D114: the plan's money reads it from the budget it keeps.
        budgetIncludesMahr: draft.budgetIncludesMahr,
        categories: [
          for (final name in draft.selectedCategoryKeys)
            (id: null, name: name, allocatedAmount: null),
        ],
      );
      if (!mounted) return false;
      await context.read<GuestOnboardingStorage>().saveDraft(draft);
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _saving = false;
        _error = _profile.say(
          'لم نتمكن من حفظ الخطة على جوالك. أعد المحاولة.',
          'لم نتمكن من حفظ الخطة على جوالك. أعيدي المحاولة.',
        );
      });
      return false;
    }
    // The plan holds every answer now; the steps' copy gives way to it.
    _queueStorage((storage) => storage.clearProgress());
    if (!mounted) return false;
    setState(() {
      _saving = false;
      _keptPlanId = planId;
      _keptAt = now;
      // Answers changed while it was saving are kept by the next tap.
      _planKept = visit == _readyVisits;
    });
    return true;
  }

  /// RA-BE-71: the key of the plan being made, with the request it was made
  /// for. Every try of the same plan keeps it, so a retry after a lost answer
  /// is the same plan; changed answers are a new plan, with a new key.
  ({String body, String key})? _createKey;

  String _createKeyFor(OnboardingCompleteRequest request) {
    final body = jsonEncode(request.toJson());
    final current = _createKey;
    if (current != null && current.body == body) return current.key;
    final key = ApiClient.newClientRequestId();
    _createKey = (body: body, key: key);
    return key;
  }

  /// A signed-in person creating another plan gets it on the server at once.
  Future<void> _createAccountPlan() async {
    final plans = _maybeRead<WeddingPlansProvider>();
    if (plans == null) {
      setState(
        () => _error = _profile.say(
          'لم نتمكن من إنشاء الخطة. أعد المحاولة.',
          'لم نتمكن من إنشاء الخطة. أعيدي المحاولة.',
        ),
      );
      return;
    }
    final authStorage = _maybeRead<AuthStorage>();
    final guestStorage = context.read<GuestOnboardingStorage>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final request = OnboardingCompleteRequest(
      path: 'USER',
      persona: _personaCode,
      title: _planTitle,
      city: _city,
      location: _location.toJson(),
      // RA-MO-124: the day as the server reads every plan day («2027-01-21»);
      // a time with no zone was read in the server's own zone.
      weddingDate: _dateUnknown || _date == null ? null : planDayToJson(_date!),
      estimatedBudget: _budgetSkipped ? null : _budget?.toString(),
      currency: _currency,
      selectedCategories: _catalogs().items,
      mahr: _mahr?.toRequestJson(),
      budgetIncludesMahr: _budgetIncludesMahr,
    );
    final response = await plans.completeOnboarding(
      request,
      clientRequestId: _createKeyFor(request),
    );
    if (!mounted) return;
    if (response == null) {
      setState(() {
        _saving = false;
        _error =
            plans.errorMessage ??
            _profile.say(
              'لم نتمكن من إنشاء الخطة. تحقّق من الاتصال ثم أعد المحاولة.',
              'لم نتمكن من إنشاء الخطة. تحقّقي من الاتصال ثم أعيدي المحاولة.',
            );
      });
      return;
    }
    await authStorage?.saveActivePlanId(response.activePlanId);
    // The plan was made from the steps just answered; a phone plan kept
    // for later stays when this is another plan (w11).
    if (!widget.newPlan) await guestStorage.clearDraft();
    if (!mounted) return;
    await _maybeRead<AccountContextController>()?.refresh(
      allowInitialSingleContext: true,
    );
    if (!mounted) return;
    // RA-MO-360: a plan made is the reason to say what the alerts are for.
    context.reachPushPermissionMoment();
    context.go(AppRouter.home);
  }

  @override
  Widget build(BuildContext context) {
    // The start and «خطة مين؟» are the same for everyone. From a03 on the
    // plan being made already has its owner, so its steps take that
    // profile (the bride's rose and voice) before the plan exists.
    final shared = _step == _WelcomeStep.start || _step == _WelcomeStep.whose;
    // System back walks the steps like the arrow does. Only the first step
    // leaves the page, so answers are not lost to the phone's back key.
    final leavesPage =
        _step == _WelcomeStep.start ||
        (widget.newPlan && _step == _WelcomeStep.whose);
    return PopScope<Object?>(
      canPop: leavesPage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AarastScreenFrame(
        safeAreaBottom: false,
        backgroundColor: AarastV3Color.canvas,
        child: JourneyProfileScope(
          profile: shared ? JourneyProfile.groom : _profile,
          // Built under the scope, so every word is in the plan owner's
          // voice (the bride reads «تسمحين», not «تسمح»).
          child: Builder(
            builder: (context) => AnimatedSwitcher(
              duration: AarastV3Motion.standard,
              child: KeyedSubtree(key: ValueKey(_step), child: _page(context)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final waiting = _step == _WelcomeStep.start
        ? _waitingInvite(context)
        : null;
    return switch (_step) {
      _WelcomeStep.start => _StartStep(
        phonePlanTitle: _phonePlanTitle,
        resumeLine: _resumeStep == null
            ? null
            : _name.isEmpty
            ? _profile.say('من حيث توقفت', 'من حيث توقفتِ')
            : _profile.say(
                '$_planTitle، من حيث توقفت',
                '$_planTitle، من حيث توقفتِ',
              ),
        onPlan: () => _phonePlanTitle != null
            ? context.go(AppRouter.home)
            : _goTo(_resumeStep ?? _WelcomeStep.whose),
        onReplacePlan: _replacePhonePlan,
        waitingInvite: waiting?.line,
        onInvite: () => context.go(
          waiting == null
              ? AppRouter.inviteAccess
              : AppRouter.inviteDecision(waiting.id),
        ),
        // A provider without an account goes straight to their own
        // sign-up, never to a wall written for couples (D75).
        onProvider: () => context.go(
          _isAuthenticated()
              ? AppRouter.providerApply
              : '${AppRouter.register}?type=provider',
        ),
        // NEW-957: an account already in with no path lands here; signing
        // in again led back here, so its way out is signing out.
        signedIn: _isAuthenticated(),
        onLogin: () => context.go(AppRouter.login),
        onLogout: () => confirmSignOut(context),
      ),
      _WelcomeStep.whose => _WhoseStep(onChoose: _choosePersona, onBack: _back),
      _WelcomeStep.nameDate => _NameDateStep(
        controller: _nameController,
        date: _date,
        nameError: _nameMissing
            ? context.say('اكتب اسمك أولًا', 'اكتبي اسمك أولًا')
            : null,
        onNameChanged: () => setState(() => _nameMissing = false),
        onPickMonth: _pickDayInMonth,
        onLaterMonths: _pickLaterMonth,
        // J1-18: a waiting «التالي» says what it waits for.
        missing: switch ((_name.isEmpty, _date == null)) {
          (true, true) => context.say(
            'اكتب اسمك واختر الشهر',
            'اكتبي اسمك واختاري الشهر',
          ),
          (true, false) => context.say('اكتب اسمك', 'اكتبي اسمك'),
          (false, true) => context.say('اختر الشهر', 'اختاري الشهر'),
          (false, false) => null,
        },
        onNext: _name.isEmpty || _date == null
            ? null
            : () => _goTo(_WelcomeStep.placeBudget),
        onSkipDate: _skipDate,
        onBack: _back,
      ),
      _WelcomeStep.placeBudget => _PlaceBudgetStep(
        cities: _cities,
        city: _city,
        budgetController: _budgetController,
        cityError: _cityMissing
            ? context.say('اختر المدينة أولًا', 'اختاري المدينة أولًا')
            : null,
        onCity: (city) => setState(() {
          _city = city;
          _cityMissing = false;
        }),
        onMoreCities: _pickOtherCity,
        onBudgetChanged: () => setState(() => _budgetSkipped = false),
        currency: _currency,
        onCurrency: (code) {
          setState(() => _currency = code);
          _keepProgress(_step);
        },
        missing: switch ((_city == null, _budget == null)) {
          (true, true) => context.say(
            'اختر المدينة واكتب الميزانية',
            'اختاري المدينة واكتبي الميزانية',
          ),
          (true, false) => context.say('اختر المدينة', 'اختاري المدينة'),
          (false, true) => context.say('اكتب الميزانية', 'اكتبي الميزانية'),
          (false, false) => null,
        },
        onNext: _city == null || _budget == null
            ? null
            : () => _goTo(_WelcomeStep.mahr),
        onSkipBudget: _skipBudget,
        onBack: _back,
      ),
      _WelcomeStep.mahr => _MahrStep(
        bride: _persona == GuestPersona.bride,
        totalController: _mahrTotalController,
        settledController: _mahrSettledController,
        dueDate: _mahrDueDate,
        onPickDueDate: _pickMahrDueDate,
        onChanged: () => setState(() {
          _mahrSettledError = null;
          _mahrDeferredError = null;
        }),
        settledError: _mahrSettledError,
        deferredController: _mahrDeferredController,
        deferredDueDate: _mahrDeferredDueDate,
        onPickDeferredDueDate: _pickMahrDeferredDueDate,
        deferredError: _mahrDeferredError,
        currency: _currency,
        remindsOfRest:
            _persona != GuestPersona.bride &&
            _mahrDueDate != null &&
            _mahrRemaining > 0,
        signedIn: _isAuthenticated(),
        totalMissing: _mahrTotalMissing,
        askInside: _asksMahrInBudget,
        choiceKey: _mahrChoiceKey,
        fieldsKey: _mahrFieldsKey,
        inside: _mahrInBudget,
        choiceAsked: _mahrChoiceAsked,
        budget: _budget,
        onInside: (inside) => setState(() {
          _mahrInBudget = inside;
          _mahrChoiceAsked = false;
          // Answered is seen (walks 2026-11-18): «التالي» stopped him to
          // show a choice he had just made when it sat half off screen.
          _mahrChoiceSeen = true;
        }),
        onNext: _confirmMahr,
        onSkip: _skipMahr,
        onBack: _back,
      ),
      _WelcomeStep.ready => _ReadyStep(
        name: _name,
        subtitle: _readySubtitle(),
        moneyLine: _readyMoneyLine(),
        city: _city ?? '',
        providerCount: _providerCountCity == _city ? _providerCount : null,
        hasDate: !_dateUnknown && _date != null,
        catalogs: _catalogs(),
        signedIn: _isAuthenticated(),
        saving: _saving,
        error: _error,
        onSavePlan: () => _keepOnPhone(AppRouter.register, over: true),
        onLookFirst: () => _keepOnPhone(AppRouter.home),
        onOpenPlan: _createAccountPlan,
        onBack: _back,
      ),
    };
  }

  JourneyProfile get _profile => JourneyProfile.fromPersona(_personaCode);

  /// What is left of the advance: the deferred part has its own day.
  int get _mahrRemaining =>
      MahrFields.advanceLeftOf(
        _mahrTotalController,
        _mahrSettledController,
        _mahrDeferredController,
      ) ??
      0;

  String _readySubtitle() {
    final parts = <String>[_planTitle, ?_city];
    if (!_dateUnknown && _date != null) {
      parts.add(formatArabicWeekdayDayMonth(_date!));
      final hijri = HijriDate.fromGregorian(_date!);
      if (hijri != null) parts.add(hijri.dayAndMonth);
    }
    return factsLine(parts);
  }

  /// What the plan's money starts with, only what was typed. Each amount
  /// names its currency: no field sits beside this line («الميزانية
  /// 6,000,000» read bare, seen on a phone, 2026-12-06).
  String? _readyMoneyLine() {
    String mahrWords(num amount) =>
        formatFullMoney(amount, currencyCode: _currency);
    final parts = <String>[];
    final budget = _budgetSkipped ? null : _budget;
    if (budget != null) {
      parts.add(
        _budgetIncludesMahr == true
            ? 'الميزانية ${mahrWords(budget)}، تشمل المهر'
            : 'الميزانية ${mahrWords(budget)}',
      );
    }
    final mahr = MahrFields.amountOf(_mahrTotalController);
    if (mahr != null && mahr > 0) {
      // All that is left of it, the deferred part's included.
      final rest =
          MahrFields.remainingOf(
            _mahrTotalController,
            _mahrSettledController,
          ) ??
          0;
      parts.add(
        rest > 0
            ? 'المهر ${mahrWords(mahr)}، الباقي ${mahrWords(rest)}'
            : 'المهر ${mahrWords(mahr)}',
      );
    }
    return parts.isEmpty ? null : factsLine(parts);
  }

  Future<void> _pickDayInMonth(DateTime month) async {
    releaseFieldFocus();
    final picked = await showJourneySheet<DateTime>(
      context: context,
      profile: _profile,
      builder: (sheetContext) => _DaySheet(
        month: DateTime(month.year, month.month),
        selected: _date,
        today: DateUtils.dateOnly(appNow()),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dateUnknown = false;
    });
  }

  /// «موعدنا بعد ...»: the eighteen months after the six on the screen.
  Future<void> _pickLaterMonth() async {
    releaseFieldFocus();
    final today = DateUtils.dateOnly(appNow());
    final month = await showJourneySheet<DateTime>(
      context: context,
      profile: _profile,
      builder: (sheetContext) => _LaterMonthsSheet(
        first: DateTime(today.year, today.month + _monthsOnScreen),
        selected: _date,
      ),
    );
    if (month == null || !mounted) return;
    await _pickDayInMonth(month);
  }

  Future<void> _pickOtherCity() async {
    final picked = await showJourneySheet<String>(
      context: context,
      profile: _profile,
      builder: (sheetContext) => _CitySheet(cities: _cities, selected: _city),
    );
    if (picked == null || !mounted) return;
    // J1-14: a city from the sheet answers «اختر المدينة أول» like a chip.
    setState(() {
      _city = picked;
      _cityMissing = false;
    });
  }
}

typedef ReferenceCatalogData = ({List<String> items, int taskCount});
