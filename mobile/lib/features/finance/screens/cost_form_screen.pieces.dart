part of 'cost_form_screen.dart';

/// What the item keeps after this agreement (an edited agreement's old
/// amount counted back when it stays in the same item).
num _leftInCategory(BudgetCategory category, WeddingCost? editing, int total) {
  final left = moneyValue(category.remainingAllocation);
  final previous = editing?.budgetCategoryId == category.id
      ? moneyValue(editing?.totalAmount)
      : 0;
  return left + previous - total;
}

/// The agreement's name when none is typed: who it is with, else the item.
String? _titleFallback(
  _PartyKind kind,
  String? providerName,
  String partyName,
  BudgetCategory? category,
) {
  if (kind == _PartyKind.provider && providerName != null) return providerName;
  final party = partyName.trim();
  if (kind == _PartyKind.external && party.isNotEmpty) return party;
  return category?.name;
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AarastV3Space.x2),
      child: Text(
        text,
        style: JourneyType.of(
          JourneyType.small,
          weight: JourneyType.bold,
          color: AarastV3Color.textMuted,
        ),
      ),
    );
  }
}

/// «البند»: the plan's items as chips, and a new one.
class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.error,
    required this.onSelect,
    required this.onCreate,
  });

  final List<BudgetCategory> categories;
  final String? selectedId;
  final String? error;
  final ValueChanged<String> onSelect;

  /// A new item, for the plan's owner; null for every other member.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('البند'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              JourneyChip(
                key: ValueKey('cost-category-${category.id}'),
                label: category.name,
                selected: category.id == selectedId,
                onTap: () => onSelect(category.id),
              ),
            if (onCreate case final create?)
              JourneyChip(
                key: const ValueKey('cost-category-create'),
                label: 'بند جديد',
                icon: LucideIcons.plus,
                onTap: create,
              ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AarastV3Space.x1),
            child: Text(
              error!,
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
                color: AarastV3Color.danger,
              ),
            ),
          ),
      ],
    );
  }
}

/// «مع مين؟»: a provider on Aarast, someone outside it, or nobody yet.
class _PartySection extends StatelessWidget {
  const _PartySection({
    required this.kind,
    required this.onKind,
    required this.providerName,
    required this.onPickProvider,
    required this.nameController,
    required this.phoneController,
    required this.error,
  });

  final _PartyKind kind;
  final ValueChanged<_PartyKind> onKind;
  final String? providerName;
  final VoidCallback onPickProvider;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('مع من؟'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Each chip says who the agreement is with, under «مع مين؟»:
            // «من اعّرست / برا اعّرست / بدون» named a place, not a party.
            for (final (value, label) in const [
              (_PartyKind.provider, 'مزوّد من التطبيق'),
              (_PartyKind.external, 'مزوّد من خارجه'),
              (_PartyKind.none, 'بلا مزوّد'),
            ])
              JourneyChip(
                key: ValueKey('cost-party-${value.name}'),
                label: label,
                selected: kind == value,
                onTap: () => onKind(value),
              ),
          ],
        ),
        if (kind == _PartyKind.provider) ...[
          const SizedBox(height: AarastV3Space.x2),
          JourneyBox(
            key: const ValueKey('cost-provider-card'),
            padding: EdgeInsets.zero,
            child: JourneyListRow(
              icon: LucideIcons.store,
              color: AarastV3Color.cobalt,
              soft: AarastV3Color.cobaltSoft,
              title:
                  providerName ?? context.say('اختر المزوّد', 'اختاري المزوّد'),
              subtitle: providerName == null ? 'من دليل اعّرست' : 'من اعّرست',
              trailing: Text(
                providerName == null ? context.say('اختر', 'اختاري') : 'تغيير',
                style: JourneyType.of(
                  JourneyType.body,
                  weight: JourneyType.bold,
                  color: context.accent.primary,
                ),
              ),
              onTap: onPickProvider,
            ),
          ),
        ],
        if (kind == _PartyKind.external) ...[
          const SizedBox(height: AarastV3Space.x2),
          JourneyTextField(
            key: const ValueKey('cost-party-name'),
            label: 'اسمه',
            hint: 'مثلًا: محل الورد',
            controller: nameController,
            icon: LucideIcons.user,
            textInputAction: TextInputAction.next,
            // D86: the server's own limit, so nothing waits to be refused.
            maxLength: 160,
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyTextField(
            key: const ValueKey('cost-party-phone'),
            label: context.say('رقمه (إن أردت)', 'رقمه (إن أردتِ)'),
            controller: phoneController,
            icon: LucideIcons.phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            maxLength: 40,
          ),
        ],
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AarastV3Space.x1),
            child: Text(
              error!,
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
                color: AarastV3Color.danger,
              ),
            ),
          ),
      ],
    );
  }
}

/// An accepted quote's amount: agreed, so not typed again.
class _QuoteTotal extends StatelessWidget {
  const _QuoteTotal({
    required this.amount,
    required this.currency,
    this.label,
    this.why,
  });

  final num amount;
  final String currency;

  /// What the fixed amount is, and why it is fixed (an accepted offer by
  /// default; an expense's payment, D107).
  final String? label;
  final String? why;

  @override
  Widget build(BuildContext context) {
    final value = amount.round();
    return JourneyBox(
      key: const ValueKey('cost-quote-total'),
      color: context.accent.primarySoft,
      padding: const EdgeInsets.all(AarastV3Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label ?? context.say('بكم اتفقت؟', 'بكم اتفقتِ؟'),
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${formatMoneyInputValue(value)} ${currencyLabelAr(currency)}',
              style: JourneyType.of(
                JourneyType.pageTitle,
                weight: JourneyType.bold,
                color: context.accent.primaryDark,
              ),
            ),
          ),
          Text(
            why ??
                context.say(
                  'مثبت من العرض الذي وافقت عليه',
                  'مثبت من العرض الذي وافقتِ عليه',
                ),
            style: JourneyType.of(
              JourneyType.small,
              weight: JourneyType.bold,
              color: context.accent.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// «أقل من بندك بـ 100 ألف»: the agreement against what the item has left.
class _BudgetLine extends StatelessWidget {
  const _BudgetLine({required this.left, required this.currency});

  /// What stays in the item after this agreement; negative when over.
  final num left;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final over = left < 0;
    // EXPERIENCE §4 (B12): what the item has left is hidden with the rest.
    final amount = shownMoney(
      context,
      fullMoneyParts(left.abs(), currencyCode: currency).plainText,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AarastV3Space.x1),
      child: Text(
        left == 0
            ? 'يساوي بندك بالضبط'
            : over
            ? 'أكثر من بندك بـ $amount'
            : 'أقل من بندك بـ $amount',
        key: const ValueKey('cost-budget-line'),
        style: JourneyType.of(
          JourneyType.small,
          weight: JourneyType.bold,
          color: over ? AarastV3Color.danger : AarastV3Color.mint,
        ),
      ),
    );
  }
}

/// Picks a provider from the marketplace, searching by name.
class _ProviderPicker extends StatefulWidget {
  const _ProviderPicker({required this.marketplace});

  final ProviderMarketplaceProvider marketplace;

  @override
  State<_ProviderPicker> createState() => _ProviderPickerState();
}

class _ProviderPickerState extends State<_ProviderPicker> {
  static const _rowsPerPage = 30;

  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<MarketplaceProvider> _providers = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _failed = false;
  int _page = 0;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load(reset: true));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _loadGeneration += 1;
    _searchDebounce?.cancel();
    setState(() {
      _isLoading = true;
      _failed = false;
    });
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _load(reset: true),
    );
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_isLoadingMore || !_hasMore)) return;
    final generation = reset ? ++_loadGeneration : _loadGeneration;
    final nextPage = reset ? 1 : _page + 1;
    setState(() {
      if (reset) {
        _isLoading = true;
        _failed = false;
      } else {
        _isLoadingMore = true;
      }
    });
    try {
      final results = await widget.marketplace.searchProvidersForMoneyLink(
        search: _searchController.text.trim(),
        page: nextPage,
        limit: _rowsPerPage,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _providers = reset ? results : [..._providers, ...results];
        _page = nextPage;
        _hasMore = results.length == _rowsPerPage;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _failed = true);
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget list;
    if (_isLoading) {
      list = const JourneyListState(
        phase: JourneyListPhase.loading,
        section: JourneySection.providers,
      );
    } else if (_failed && _providers.isEmpty) {
      list = JourneyListState(
        phase: JourneyListPhase.error,
        section: JourneySection.providers,
        onRetry: () => _load(reset: true),
      );
    } else if (_providers.isEmpty) {
      list = const JourneyListState(
        phase: JourneyListPhase.empty,
        section: JourneySection.providers,
        emptyIcon: LucideIcons.store,
        emptyTitle: 'لم نجد أحدًا بهذا الاسم',
      );
    } else {
      list = JourneyBox(
        padding: EdgeInsets.zero,
        child: JourneyList(
          children: [
            for (final provider in _providers)
              JourneyListRow(
                key: ValueKey('cost-provider-option-${provider.id}'),
                icon: LucideIcons.store,
                color: AarastV3Color.cobalt,
                soft: AarastV3Color.cobaltSoft,
                title: provider.businessName,
                subtitle: provider.city?.nameAr ?? 'من اعّرست',
                onTap: () => Navigator.pop(context, provider),
              ),
          ],
        ),
      );
    }
    return JourneySheetBody(
      title: context.say('مع من اتفقت؟', 'مع من اتفقتِ؟'),
      children: [
        JourneyTextField(
          key: const ValueKey('cost-provider-search'),
          label: context.say('ابحث بالاسم', 'ابحثي بالاسم'),
          controller: _searchController,
          icon: LucideIcons.search,
          autofocus: true,
          onChanged: _onSearchChanged,
        ),
        const SizedBox(height: AarastV3Space.x3),
        list,
        if (_hasMore && _providers.isNotEmpty && !_isLoading)
          Center(
            child: JourneyTextAction(
              label: _isLoadingMore ? 'نحمّل المزيد…' : 'المزيد من المزوّدين',
              color: context.accent.primary,
              onPressed: _isLoadingMore ? null : () => _load(reset: false),
            ),
          ),
      ],
    );
  }
}

/// «تفاصيل أكثر»: who pays, whether it is private, when it was agreed, and a
/// note.
class _MoreDetails extends StatelessWidget {
  const _MoreDetails({
    required this.payer,
    required this.onPayer,
    required this.payerNameController,
    required this.canBePrivate,
    required this.isPrivate,
    required this.onPrivate,
    required this.agreementDate,
    required this.onPickAgreementDate,
    required this.noteController,
  });

  final String payer;
  final ValueChanged<String> onPayer;
  final TextEditingController payerNameController;
  final bool canBePrivate;
  final bool isPrivate;
  final ValueChanged<bool> onPrivate;
  final DateTime? agreementDate;
  final VoidCallback onPickAgreementDate;
  final TextEditingController noteController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AarastV3Space.x2),
        const _FieldLabel('من يدفعه؟'),
        Wrap(
          key: const ValueKey('cost-payer'),
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in CostPayerOption.values)
              JourneyChip(
                label: label,
                selected: payer == value,
                onTap: () => onPayer(value),
              ),
          ],
        ),
        if (payer == 'FAMILY' || payer == 'OTHER') ...[
          const SizedBox(height: AarastV3Space.x2),
          JourneyTextField(
            label: 'من بالضبط؟',
            hint: context.planWord('مثلًا: الوالد', 'مثلًا: الوالدة'),
            controller: payerNameController,
            icon: LucideIcons.user,
            maxLength: 120,
          ),
        ],
        // V1 checklist 4.10: the owner or partner may keep a new cost to
        // themselves.
        if (canBePrivate) ...[
          const SizedBox(height: AarastV3Space.x2),
          SwitchListTile(
            key: const ValueKey('cost-private'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(LucideIcons.lock),
            title: const Text('خاص بي'),
            subtitle: const Text('لا يراه شريكك ولا يدخل في أرقامه.'),
            value: isPrivate,
            onChanged: onPrivate,
          ),
        ],
        const SizedBox(height: AarastV3Space.x3),
        JourneyPickerField(
          key: const ValueKey('cost-agreement-date'),
          label: 'متى اتفقتم؟',
          value: agreementDate == null
              ? null
              : formatArabicWeekdayDayMonth(agreementDate!),
          placeholder: context.say('اختر اليوم', 'اختاري اليوم'),
          icon: LucideIcons.calendarDays,
          onTap: onPickAgreementDate,
        ),
        const SizedBox(height: AarastV3Space.x3),
        JourneyTextField(
          key: const ValueKey('cost-note'),
          label: 'ملاحظة',
          controller: noteController,
          maxLength: 1000,
        ),
      ],
    );
  }
}

/// A guard before saving (D107): what may be the same money twice, and the
/// answers; an answer chosen is ticked.
class _GuardNote extends StatelessWidget {
  const _GuardNote({required this.text, required this.actions, super.key});

  final String text;
  final List<({String key, String label, bool chosen, VoidCallback onTap})>
  actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AarastV3Space.x3),
      child: JourneyBox(
        color: AarastV3Color.amberSoft,
        borderColor: AarastV3Color.amber.withValues(alpha: 0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.alertCircle,
                  size: AarastV3Icon.md,
                  color: AarastV3Color.amber,
                ),
                const SizedBox(width: AarastV3Space.x2),
                Expanded(
                  child: Text(text, style: JourneyType.of(JourneyType.small)),
                ),
              ],
            ),
            Wrap(
              spacing: AarastV3Space.x2,
              children: [
                for (final action in actions)
                  JourneyTextAction(
                    key: ValueKey(action.key),
                    label: action.label,
                    icon: action.chosen ? LucideIcons.check : null,
                    color: context.accent.primary,
                    onPressed: action.onTap,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
