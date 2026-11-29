import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_sync_service.dart';
import '../../../core/push/push_permission_moment.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../auth/auth_api.dart' show AuthController;
import '../data/local_plan_migration.dart';
import '../models/guest_onboarding_draft.dart' show GuestPersona;

/// w09 «عندك خطة على هذا الجوال»: right after sign-in, a plan made on this
/// phone before signing in meets the account.
///
/// When the account already owns an open plan, a sheet over the wordmark
/// shows both plans' counts and asks: keep it as a second plan (import-local
/// always makes a new plan; there is no merge) or drop it from this phone.
/// When the account owns none, or was just made to save this plan (a08b),
/// the plan is saved at once.
///
/// Trust rules:
/// - The phone's plan is deleted ONLY after the server confirms the import.
/// - Dropping it is confirmed twice: the choice, then a confirmation (C62).
class LocalPlanMigrationScreen extends StatefulWidget {
  const LocalPlanMigrationScreen({
    super.key,
    required this.snapshot,
    required this.migrationService,
    required this.onFinished,
    this.autoSave = false,
    this.localPlan,
    this.startLocally = false,
    this.onOpenedLocally,
    this.onKeptForOwner,
  });

  /// D112 (Q-13): the person answered that the plan is the other side's and
  /// stays on the phone for them. Told before [onFinished], so the answer
  /// can be remembered and the question not asked at every open.
  final VoidCallback? onKeptForOwner;

  final LocalPlanSnapshot snapshot;
  final LocalPlanMigrationService migrationService;

  /// Called with the account plan the local plan became, or null when the
  /// local plan was dropped.
  final ValueChanged<String?> onFinished;

  /// The account was just created to save this plan (a08b), so it is saved
  /// at once without looking for another plan.
  final bool autoSave;

  /// D77 (J1-01): the plan's home on this phone, for when the account could
  /// not take it: a failure never locks the app. Built with `saveNow`, the
  /// move into the account again, for its «ما انحفظت في حسابك بعد» strip.
  /// Without it the failure offers only trying again or dropping the plan.
  final Widget Function(BuildContext context, VoidCallback saveNow)? localPlan;

  /// The person opened the plan on the phone earlier in this session: it
  /// opens there again, and the move is tried quietly (now, and each time
  /// the app comes back) instead of locking the app again.
  final bool startLocally;

  /// Told when the person opens the plan on the phone, so the session can
  /// remember it ([startLocally]).
  final VoidCallback? onOpenedLocally;

  @override
  State<LocalPlanMigrationScreen> createState() =>
      _LocalPlanMigrationScreenState();
}

/// [_Phase.local]: the plan is open on the phone, not in the account yet.
enum _Phase { checking, saving, choosing, failed, local }

/// Fixed dimensions of this layout, not spacing steps (D74): where the
/// saving or failure sits on the page, and its mark.
const _outcomeTop = 140.0;
const _markSize = AarastV3Media.logoLarge;

/// Why saving into the account did not happen, in words for the user.
class _SaveFailure implements Exception {
  const _SaveFailure(this.message, {this.savedBefore = false});

  final String message;

  /// RA-BE-65: an earlier try reached the account and its answer was lost,
  /// and the plan changed on the phone since. The phone keeps it and asks.
  final bool savedBefore;
}

class _LocalPlanMigrationScreenState extends State<LocalPlanMigrationScreen> {
  _Phase _phase = _Phase.checking;
  String? _error;
  AccountPlanCounts? _account;
  bool _sheetOpen = false;
  bool _busy = false;

  /// The failure shown is «خطتك انحفظت في حسابك من محاولة قبل» (RA-BE-65).
  bool _savedBefore = false;
  late Future<void> Function() _retry = _start;

  /// The phone plan's owner: the colour and voice of this screen and its
  /// sheets.
  ///
  /// The words go to the one reading: the plan's owner, unless the plan is
  /// the other side's, when the account holder reads about someone else's.
  JourneyProfile get _owner => JourneyProfile.fromPersona(
    _otherSide
        ? _accountPersona
        : widget.snapshot.draft.persona == GuestPersona.bride
        ? 'BRIDE'
        : 'GROOM',
  );

  String? get _accountPersona {
    try {
      return context.read<AuthController>().user?.persona;
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Tries the move again whenever the app comes back while the plan is
  /// open on the phone (D77).
  AppLifecycleListener? _lifecycle;
  bool _tryingQuietly = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoSave) _phase = _Phase.saving;
    if (widget.startLocally && widget.localPlan != null) {
      _phase = _Phase.local;
      _lifecycle = AppLifecycleListener(onResume: _tryQuietly);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _phase == _Phase.local ? _tryQuietly() : _start();
    });
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  /// The plan opens on the phone (D77): the app goes on, and the session
  /// remembers it so the next home does not lock again.
  void _openLocally() {
    if (_busy) return;
    _lifecycle ??= AppLifecycleListener(onResume: _tryQuietly);
    setState(() => _phase = _Phase.local);
    widget.onOpenedLocally?.call();
  }

  /// «احفظها الحين» on the phone plan's strip: the move again, in view (the
  /// choice when the account has a plan, the failure if it fails again).
  void _saveFromPhone() {
    if (_tryingQuietly) return;
    _retry();
  }

  /// The migration is over. A plan saved to the account is the reason to say
  /// what the alerts are for (RA-MO-360); a dropped one ([planId] null) is not.
  void _finish(String? planId) {
    if (planId != null) context.reachPushPermissionMoment();
    widget.onFinished(planId);
  }

  /// The move again without a word on the screen while the plan is open on
  /// the phone. Only a plan with nothing to choose is saved on its own; a
  /// choice (an account with a plan, the other side's plan) stays the
  /// person's, from the strip.
  Future<void> _tryQuietly() async {
    if (_phase != _Phase.local || _tryingQuietly) return;
    _tryingQuietly = true;
    try {
      if (!widget.autoSave) {
        final account = await widget.migrationService.accountPlanCounts();
        if (account != null || _otherSide) return;
      }
      final planId = await _save();
      if (!mounted) return;
      _lifecycle?.dispose();
      _lifecycle = null;
      _finish(planId);
    } on Object {
      // Still offline, or refused: the plan stays open on the phone and its
      // strip still offers saving it.
    } finally {
      _tryingQuietly = false;
    }
  }

  /// «ما فيه نت الحين»: the failure said as it is when the phone is offline.
  static bool _isOffline(Object error) =>
      error is ApiException && error.isNetworkFailure;

  String get _offlineMessage => 'لا اتصال الآن، فلم نتمكن من الوصول إلى حسابك.';

  Future<void> _start() async {
    if (widget.autoSave) return _saveDirectly();
    setState(() {
      _phase = _Phase.checking;
      _error = null;
    });
    final AccountPlanCounts? account;
    try {
      account = await widget.migrationService.accountPlanCounts();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = _isOffline(error)
            ? _offlineMessage
            : _owner.say(
                'لم نتمكن من قراءة حسابك. تحقّق من الاتصال ثم أعد المحاولة.',
                'لم نتمكن من قراءة حسابك. تحقّقي من الاتصال ثم أعيدي المحاولة.',
              );
        _retry = _start;
      });
      return;
    }
    if (!mounted) return;
    // The other side's plan is never taken in on its own, even into an
    // account without a plan: its owner decides (D75).
    if (account == null && !_otherSide) return _saveDirectly();
    _account =
        account ??
        const AccountPlanCounts(items: 0, tasks: 0, title: _noAccountPlan);
    await _openChoice();
  }

  Future<void> _saveDirectly() async {
    setState(() {
      _phase = _Phase.saving;
      _error = null;
      _savedBefore = false;
    });
    try {
      final planId = await _save();
      if (!mounted) return;
      _finish(planId);
    } on _SaveFailure catch (failure) {
      if (!mounted) return;
      _showFailure(failure);
    }
  }

  void _showFailure(_SaveFailure failure) {
    setState(() {
      _phase = _Phase.failed;
      _error = failure.message;
      _savedBefore = failure.savedBefore;
      _retry = failure.savedBefore ? _saveAsSecondPlan : _saveDirectly;
    });
  }

  /// RA-BE-65: the account holds the plan as it was at an earlier try; the
  /// phone's plan, changed since, is saved next to it as a second plan, so
  /// nothing done between the two tries is lost. A new save with its own id,
  /// kept for every retry of it.
  Future<void> _saveAsSecondPlan() async {
    final guestPlanId = widget.snapshot.draft.guestPlanId;
    if (guestPlanId != null && guestPlanId.trim().isNotEmpty) {
      await widget.migrationService.guestStorage.startNewImport(guestPlanId);
    }
    if (!mounted) return;
    await _saveDirectly();
  }

  Future<void> _openChoice() async {
    final account = _account;
    if (account == null) return;
    setState(() {
      _phase = _Phase.choosing;
      _sheetOpen = true;
    });
    final outcome = await showJourneySheet<_ChoiceOutcome>(
      context: context,
      profile: _owner,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => _LocalPlanChoiceSheet(
        // RA-MO-327: both sides by the same facts, a name and the counts.
        local: (
          title: _localTitle,
          counts: _counts(
            widget.snapshot.itemNames.length,
            widget.snapshot.tasks.length,
          ),
        ),
        account: account.title == _noAccountPlan
            ? (title: account.title, counts: null)
            : (
                title: account.title,
                counts: _counts(account.items, account.tasks),
              ),
        otherSide: _otherSide,
        accountHasPlan:
            account.items > 0 ||
            account.tasks > 0 ||
            account.title != _noAccountPlan,
        save: _save,
        confirmDrop: _confirmDrop,
        drop: _drop,
      ),
    );
    if (!mounted) return;
    if (outcome == null) {
      setState(() => _sheetOpen = false);
      return;
    }
    if (outcome.savedBefore) {
      setState(() => _sheetOpen = false);
      _showFailure(_SaveFailure(_savedBeforeMessage ?? '', savedBefore: true));
      return;
    }
    if (outcome.keptForOwner) widget.onKeptForOwner?.call();
    _finish(outcome.planId);
  }

  /// The phone's plan is the other side's (the bride's plan on the groom's
  /// account, or the other way): each makes their own plan (D75), so it is
  /// not taken in; it stays on the phone for its owner to save in their account.
  bool get _otherSide {
    final account = _accountPersona;
    final plan = switch (widget.snapshot.draft.persona) {
      GuestPersona.bride => 'BRIDE',
      GuestPersona.groom => 'GROOM',
      _ => null,
    };
    return (account == 'BRIDE' || account == 'GROOM') &&
        plan != null &&
        account != plan;
  }

  /// The server's words for RA-BE-65, kept for the failure shown after the
  /// choice sheet closes.
  String? _savedBeforeMessage;

  /// Saves the plan into the account and only then clears it from this
  /// phone. Returns the account plan it became.
  ///
  /// The plan is read again from the phone first: it may have changed since
  /// this screen opened (opened on the phone after a failure, D77), and
  /// sending what was read then would save the old plan and clear the new.
  Future<String> _save() async {
    final authStorage = _read<AuthStorage>();
    final offlineSync = _read<OfflineSyncService>();
    try {
      final snapshot =
          await widget.migrationService.loadSnapshot() ?? widget.snapshot;
      final response = await widget.migrationService.migrate(snapshot);
      // The server confirmed: only now is it safe to clear the phone's plan.
      await authStorage?.saveActivePlanId(response.activePlanId);
      await _clearPhonePlan(offlineSync);
      return response.activePlanId;
    } on LocalPlanTooLarge catch (error) {
      throw _SaveFailure(error.message);
    } on ApiException catch (error) {
      if (error.isNetworkFailure) throw _SaveFailure(_offlineMessage);
      if (error.serverCode == 'LOCAL_PLAN_SAVED_BEFORE') {
        _savedBeforeMessage = error.message;
        throw _SaveFailure(error.message, savedBefore: true);
      }
      // J1-13: the server's checks (an English detail, so a generic line by
      // the time it is here) said no; trying again will not change that.
      final refused = error.statusCode == 400 || error.statusCode == 422;
      if (refused && error.serverCode == null) {
        throw const _SaveFailure('في خطتك شيء لم يقبله الحساب، فلم تُحفظ فيه.');
      }
      throw _SaveFailure(error.message);
    } on Object {
      throw _SaveFailure(
        _owner.say(
          'تحقّق من الاتصال ثم أعد المحاولة.',
          'تحقّقي من الاتصال ثم أعيدي المحاولة.',
        ),
      );
    }
  }

  Future<void> _drop() => _clearPhonePlan(_read<OfflineSyncService>());

  Future<void> _clearPhonePlan(OfflineSyncService? offlineSync) async {
    await widget.migrationService.guestStorage.clearDraft();
    final guestPlanId = widget.snapshot.draft.guestPlanId;
    if (guestPlanId != null && guestPlanId.trim().isNotEmpty) {
      await offlineSync?.database.deletePlanGraph(guestPlanId);
      await offlineSync?.refreshStatus();
    }
  }

  T? _read<T>() {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// The second confirmation before the phone's plan is dropped (C62).
  Future<bool> _confirmDrop(BuildContext context) async {
    final confirmed = await showJourneySheet<bool>(
      context: context,
      profile: _owner,
      builder: (sheetContext) => JourneySheetBody(
        title: _owner.say(
          'تحذف الخطة التي على الجوال؟',
          'تحذفين الخطة التي على الجوال؟',
        ),
        subtitle: _account == null
            ? 'تُحذف من هذا الجوال، ولا يمكن استرجاعها.'
            : 'تُحذف من هذا الجوال، ولا يمكن استرجاعها. خطتك التي في حسابك لا تتأثر.',
        children: [
          JourneyButton(
            key: const ValueKey('local-plan-drop-confirm'),
            label: _owner.say('نعم، احذفها', 'نعم، احذفيها'),
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton.quiet(
            label: _owner.say('لا، أبقِها', 'لا، أبقيها'),
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _dropFromFailure() async {
    if (_busy || !await _confirmDrop(context) || !mounted) return;
    setState(() => _busy = true);
    await _drop();
    if (!mounted) return;
    widget.onFinished(null);
  }

  /// «عرس محمد · صنعاء», the plan on this phone.
  String get _localTitle {
    final draft = widget.snapshot.draft;
    return factsLine([draft.planName?.trim() ?? '', draft.city?.trim() ?? '']);
  }

  @override
  Widget build(BuildContext context) {
    final persona = widget.snapshot.draft.persona == GuestPersona.bride
        ? 'BRIDE'
        : 'GROOM';
    final localPlan = widget.localPlan;
    return JourneyProfileScope(
      profile: JourneyProfile.fromPersona(persona),
      child: _phase == _Phase.local && localPlan != null
          ? Builder(builder: (context) => localPlan(context, _saveFromPhone))
          : Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final planName = widget.snapshot.draft.planName?.trim();
    final saving = planName == null || planName.isEmpty ? 'خطتك' : planName;
    final failed = _phase == _Phase.failed;
    final retry = JourneyButton(
      key: _savedBefore ? const ValueKey('local-plan-save-second') : null,
      label: _savedBefore
          ? context.say(
              'احفظ خطة الجوال خطةً ثانية',
              'احفظي خطة الجوال خطةً ثانية',
            )
          : context.say('أعد المحاولة', 'أعيدي المحاولة'),
      expand: true,
      large: true,
      onPressed: _busy ? null : _retry,
    );
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: JourneyPage(
        bottom: failed
            ? JourneyEntryActions(
                // D77: the third way out, so a failure never locks the app.
                primary: widget.localPlan == null
                    ? retry
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          retry,
                          const SizedBox(height: AarastV3Space.x2),
                          JourneyButton.outline(
                            key: const ValueKey('local-plan-open-on-phone'),
                            label: context.say(
                              'افتح خطتك على الجوال الآن',
                              'افتحي خطتك على الجوال الآن',
                            ),
                            expand: true,
                            large: true,
                            onPressed: _busy ? null : _openLocally,
                          ),
                        ],
                      ),
                secondary: JourneyTextAction(
                  label: context.say('احذفها من الجوال', 'احذفيها من الجوال'),
                  onPressed: _busy ? null : _dropFromFailure,
                ),
              )
            : _phase == _Phase.choosing && !_sheetOpen
            ? JourneyEntryActions(
                primary: JourneyButton(
                  label: 'متابعة',
                  expand: true,
                  large: true,
                  onPressed: _openChoice,
                ),
              )
            : null,
        children: [
          const SizedBox(height: _outcomeTop),
          if (failed)
            _Outcome(
              mark: Container(
                width: _markSize,
                height: _markSize,
                decoration: const BoxDecoration(
                  color: AarastV3Color.brandAccentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.alertCircle,
                  size: AarastV3Space.x8,
                  color: AarastV3Color.brandAccentStrong,
                ),
              ),
              title: _savedBefore
                  ? 'خطتك في حسابك من قبل'
                  : 'لم نتمكن من حفظها في حسابك',
              body: _savedBefore
                  ? '${_error ?? ''}\n'
                        'ما تغيّر بعدها باقٍ على هذا الجوال، ولا يُحذف إلا باختيارك.'
                  : '${_error ?? context.say('تحقّق من الاتصال ثم أعد المحاولة.', 'تحقّقي من الاتصال ثم أعيدي المحاولة.')}\n'
                        // RA-MO-327: «امسحها من الجوال» is under it.
                        'خطتك باقية على هذا الجوال، ولا تُحذف إلا باختيارك.',
            )
          else
            _Outcome(
              mark: AarastInlineSpinner(
                dimension: _markSize,
                color: context.accent.primary,
              ),
              title: _phase == _Phase.saving
                  ? 'نحفظ $saving في حسابك'
                  : 'نفتح حسابك',
              body: _phase == _Phase.saving
                  ? context.say(
                      'البنود والمهر والموعد، كما أعددتها.',
                      'البنود والمهر والموعد، كما أعددتِها.',
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

/// The middle of the page while saving, or when saving failed: a mark, a
/// title and what it means.
class _Outcome extends StatelessWidget {
  const _Outcome({required this.mark, required this.title, this.body});

  final Widget mark;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        mark,
        const SizedBox(height: AarastV3Space.x6),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: JourneyType.of(JourneyType.hero, weight: JourneyType.bold),
          ),
        ),
        if (body != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          Text(
            body!,
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.lead,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
        ],
      ],
    );
  }
}

/// «12 بند · 20 مهمة», when a plan has no name to show.
String _counts(int items, int tasks) {
  final itemsLine = arabicCount(
    items,
    one: 'بند واحد',
    two: 'بندان',
    few: 'بنود',
    many: 'بندًا',
  );
  final tasksLine = arabicCount(
    tasks,
    one: 'مهمة واحدة',
    two: 'مهمتان',
    few: 'مهام',
    many: 'مهمة',
  );
  return '$itemsLine · $tasksLine';
}

/// What the choice sheet closed with. [keptForOwner]: the plan stays on the
/// phone for the other side, and the question is not asked again (D112,
/// Q-13).
typedef _ChoiceOutcome = ({
  String? planId,
  bool savedBefore,
  bool keptForOwner,
});

/// The account side of the sheet when the account holds no plan yet.
const _noAccountPlan = 'لا خطة بعد';

/// The w09 sheet: both plans by their name and counts, saving the phone's
/// plan (or keeping it for the other side) as its action, and dropping it as
/// the quiet way out. It stays open while the plan saves, so a failure shows
/// here and the choice can be made again.
class _LocalPlanChoiceSheet extends StatefulWidget {
  const _LocalPlanChoiceSheet({
    required this.local,
    required this.account,
    required this.otherSide,
    required this.accountHasPlan,
    required this.save,
    required this.confirmDrop,
    required this.drop,
  });

  final _PlanFacts local;
  final _PlanFacts account;

  /// The phone's plan belongs to the other side: it is kept for its owner,
  /// not taken in as a second plan of this account.
  final bool otherSide;
  final bool accountHasPlan;
  final Future<String> Function() save;
  final Future<bool> Function(BuildContext context) confirmDrop;
  final Future<void> Function() drop;

  @override
  State<_LocalPlanChoiceSheet> createState() => _LocalPlanChoiceSheetState();
}

class _LocalPlanChoiceSheetState extends State<_LocalPlanChoiceSheet> {
  bool _busy = false;
  String? _error;

  void _close({String? planId, bool savedBefore = false, bool kept = false}) {
    Navigator.of(context).pop<_ChoiceOutcome>((
      planId: planId,
      savedBefore: savedBefore,
      keptForOwner: kept,
    ));
  }

  /// The second confirmation is the drop's own sheet (C62).
  Future<void> _drop() async {
    if (_busy || !await widget.confirmDrop(context) || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await widget.drop();
    if (!mounted) return;
    _close();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final planId = await widget.save();
      if (!mounted) return;
      _close(planId: planId);
    } on _SaveFailure catch (failure) {
      if (!mounted) return;
      // RA-BE-65: the choice it needs is the page's, not this sheet's.
      if (failure.savedBefore) {
        _close(savedBefore: true);
        return;
      }
      setState(() {
        _busy = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: JourneySheetBody(
        title: 'عندك خطة على هذا الجوال',
        subtitle: widget.accountHasPlan
            ? context.say(
                'أعددتها قبل أن تدخل. وفي حسابك خطة من قبل.',
                'أعددتِها قبل أن تدخلي. وفي حسابك خطة من قبل.',
              )
            : context.say('أعددتها قبل أن تدخل.', 'أعددتِها قبل أن تدخلي.'),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CountCard(label: 'على هذا الجوال', facts: widget.local),
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: _CountCard(label: 'في حسابك', facts: widget.account),
              ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x4),
          // RA-MO-327: the sheet's action leads; dropping the plan is the
          // quiet way out under it, not a choice of the same weight.
          Text(
            widget.otherSide
                // The reader's own side is not this plan's: a man holds
                // the bride's, a woman the groom's.
                ? context.text.otherSidePlanChoice(
                    context.journeyProfile.feminine ? 'groom' : 'bride',
                  )
                : 'مثلًا إن كانت لعرس أخيك',
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
          if (_error case final error?) ...[
            JourneyNote(
              text: error,
              icon: LucideIcons.alertCircle,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
          if (widget.otherSide)
            JourneyButton(
              key: const ValueKey('local-plan-keep-for-owner'),
              label: context.say(
                'أبقِها على الجوال لصاحبتها',
                'أبقيها على الجوال لصاحبها',
              ),
              expand: true,
              large: true,
              onPressed: _busy ? null : () => _close(kept: true),
            )
          else
            JourneyButton(
              key: const ValueKey('local-plan-second'),
              label: context.say('احفظها خطة ثانية', 'احفظيها خطة ثانية'),
              expand: true,
              large: true,
              loading: _busy,
              onPressed: _save,
            ),
          const SizedBox(height: AarastV3Space.x1),
          Center(
            child: JourneyTextAction(
              key: const ValueKey('local-plan-drop'),
              label: context.say('احذفها من الجوال', 'احذفيها من الجوال'),
              sub: 'تُحذف من الجوال فقط',
              onPressed: _busy ? null : _drop,
            ),
          ),
        ],
      ),
    );
  }
}

/// One side of the sheet: the plan's name (when it has one) and its counts.
typedef _PlanFacts = ({String title, String? counts});

class _CountCard extends StatelessWidget {
  const _CountCard({required this.label, required this.facts});

  final String label;
  final _PlanFacts facts;

  @override
  Widget build(BuildContext context) {
    final title = facts.title.trim();
    final counts = facts.counts;
    return JourneyBox(
      color: AarastV3Color.canvas,
      radius: AarastV3Radius.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AarastV3Space.x3,
        vertical: AarastV3Space.x2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          if (title.isNotEmpty)
            Text(
              title,
              style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
            ),
          if (counts != null)
            Text(
              counts,
              style: title.isEmpty
                  ? JourneyType.of(JourneyType.body, weight: JourneyType.bold)
                  : JourneyType.of(
                      JourneyType.small,
                      color: AarastV3Color.textMuted,
                    ),
            ),
        ],
      ),
    );
  }
}
