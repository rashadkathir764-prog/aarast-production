import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/pop_or_go.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../auth/auth_api.dart' show AuthActionGuard;
import '../../finance/finance_api.dart'
    show FinanceProvider, MahrFields, pickMahrDueDate;
import '../../onboarding/onboarding_api.dart'
    show DraftMahr, GuestOnboardingStorage;

/// a06 «اتفقتوا على المهر؟» for a plan that exists (b01's mahr step): the
/// mahr, what was handed over or received, and the day the rest is due. A
/// saved plan records it on the server once (C1); a plan still on the phone
/// keeps it with its draft until the account saves the plan.
class MahrScreen extends StatefulWidget {
  const MahrScreen({required this.weddingPlanId, super.key});

  final String weddingPlanId;

  @override
  State<MahrScreen> createState() => _MahrScreenState();
}

class _MahrScreenState extends State<MahrScreen> {
  /// D86: the plan's currency once its money is loaded; rial until then.
  String _currency(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    return finance.loadedPlanId == widget.weddingPlanId
        ? finance.summary.currency
        : 'YER';
  }

  final _total = TextEditingController();
  final _settled = TextEditingController();
  // D171, D174-2 (B5): «منه مؤخّر» and its optional day.
  final _deferred = TextEditingController();
  DateTime? _dueDate;
  DateTime? _deferredDueDate;
  String? _totalError;
  String? _settledError;
  String? _deferredError;
  String? _error;
  bool _saving = false;

  bool get _isLocalPlan =>
      AuthActionGuard.isLocalGuestPlanId(widget.weddingPlanId);

  @override
  void initState() {
    super.initState();
    // D114: the help says where the groom's mahr counts, so the plan's
    // money is read when it was not yet. A plan kept on the phone too: its
    // money is the one reading of the answer (the money tab's own save,
    // else the welcome's), where this page read the welcome's draft alone
    // and said the old answer after it was changed in the money tab.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final finance = context.read<FinanceProvider>();
      if (finance.loadedPlanId != widget.weddingPlanId && !finance.isLoading) {
        await finance.loadMoney(widget.weddingPlanId);
      }
    });
  }

  /// D114: the groom's budget holds the mahr.
  bool _inside(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    return finance.loadedPlanId == widget.weddingPlanId &&
        finance.summary.budget.includesMahr;
  }

  @override
  void dispose() {
    _total.dispose();
    _settled.dispose();
    _deferred.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await pickMahrDueDate(context, _dueDate);
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _pickDeferredDueDate() async {
    final picked = await pickMahrDueDate(context, _deferredDueDate);
    if (picked != null && mounted) setState(() => _deferredDueDate = picked);
  }

  Future<void> _save() async {
    final total = MahrFields.amountOf(_total) ?? 0;
    final settled = MahrFields.amountOf(_settled) ?? 0;
    final deferred = MahrFields.amountOf(_deferred) ?? 0;
    setState(() {
      _error = null;
      _totalError = total <= 0
          ? context.say('اكتب مبلغ المهر', 'اكتبي مبلغ المهر')
          : null;
      _settledError = settled > total ? 'أكثر من المهر نفسه' : null;
      // The server's rule (mahr-policy): within what was not handed over.
      _deferredError = _settledError == null && deferred > total - settled
          ? context.text.mahrDeferredTooMuch
          : null;
    });
    if (_totalError != null ||
        _settledError != null ||
        _deferredError != null) {
      return;
    }
    final due = settled + deferred < total ? _dueDate : null;
    final deferredAmount = deferred > 0 ? '$deferred' : null;
    final deferredDue = deferred > 0 ? _deferredDueDate : null;
    setState(() => _saving = true);
    var saved = false;
    if (_isLocalPlan) {
      final storage = context.read<GuestOnboardingStorage>();
      final finance = context.read<FinanceProvider>();
      final draft = await storage.loadDraft();
      if (draft != null) {
        await storage.saveDraft(
          draft.copyWith(
            mahr: DraftMahr(
              total: '$total',
              settled: '$settled',
              remainingDueDate: due,
              deferredAmount: deferredAmount,
              deferredDueDate: deferredDue,
            ),
          ),
        );
        saved = true;
        // The money this page opened with holds the mahr as it was.
        await finance.loadMoney(widget.weddingPlanId);
      }
    } else {
      final finance = context.read<FinanceProvider>();
      if (finance.loadedPlanId != widget.weddingPlanId) {
        await finance.loadMoney(widget.weddingPlanId);
      }
      saved = await finance.recordMahr(
        planId: widget.weddingPlanId,
        total: '$total',
        settled: '$settled',
        remainingDueDate: due,
        deferredAmount: deferredAmount,
        deferredDueDate: deferredDue,
      );
      if (saved && finance.mahrKeptOnPhone && mounted) {
        AarastToast.showSuccess(context, context.text.mahrSavedOnPhone);
      }
      if (!saved) {
        _error = finance.errorMessage;
        // D112 (Q-27): a refusal may leave the plan changed (its own
        // «المهر» item became the mahr), so the money is read again and the
        // home shows what the server holds.
        await finance.loadMoney(widget.weddingPlanId);
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      setState(
        () => _error ??= context.say(
          'لم نتمكن من حفظ المهر. أعد المحاولة.',
          'لم نتمكن من حفظ المهر. أعيدي المحاولة.',
        ),
      );
      return;
    }
    context.popOrGo(AppRouter.home);
  }

  @override
  Widget build(BuildContext context) {
    // The plan's side: the groom's plan pays it, the bride's receives it.
    final pays = !context.journeyProfile.isBride;
    // D114: in the home step's own words.
    final where = _inside(context)
        ? 'نحسبه من ميزانيتك، كما اخترت.'
        : 'نحسبه وحده، خارج ميزانية العرس.';
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: JourneyQuestionPage(
        step: 0,
        total: 1,
        question: 'هل اتفقتم على المهر؟',
        help: pays
            ? context.say(
                'ما تسلّمه لأهل العروس. $where ونذكّرك بموعد تسليمه.',
                'ما تسلّمينه لأهل العروس. $where ونذكّركِ بموعد تسليمه.',
              )
            : context.say(
                'ما تستلمه من العريس. نحسبه وحده ونذكّرك بموعد استلامه.',
                'ما تستلمينه من العريس. نحسبه وحده ونذكّركِ بموعد استلامه.',
              ),
        primaryLabel: 'حفظ المهر',
        loading: _saving,
        onPrimary: _saving ? null : _save,
        onBack: () => context.popOrGo(AppRouter.home),
        skipLabel: 'لم نتفق بعد',
        onSkip: () => context.popOrGo(AppRouter.home),
        children: [
          MahrFields(
            // D86: the plan's currency, as the money tab shows it.
            currency: _currency(context),
            pays: pays,
            totalController: _total,
            settledController: _settled,
            dueDate: _dueDate,
            onPickDueDate: _pickDueDate,
            onChanged: () => setState(() {}),
            totalError: _totalError,
            settledError: _settledError,
            deferredController: _deferred,
            deferredDueDate: _deferredDueDate,
            onPickDeferredDueDate: _pickDeferredDueDate,
            deferredError: _deferredError,
          ),
          if (_error != null) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              text: _error!,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
          ],
        ],
      ),
    );
  }
}
