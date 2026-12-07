import '../../../core/utils/plan_day.dart';
import 'wedding_location_draft.dart';

enum GuestOnboardingPath { weddingUser, provider }

enum GuestPersona { groom, bride, helper }

/// a06 «اتفقتوا على المهر؟» kept with the plan until the account saves it:
/// the mahr, what was handed over (the groom) or received (the bride), and
/// when the rest is due. The server records it with the plan (C1).
class DraftMahr {
  const DraftMahr({
    required this.total,
    this.settled = '0',
    this.remainingDueDate,
    this.deferredAmount,
    this.deferredDueDate,
  });

  final String total;
  final String settled;

  /// When the rest of the advance is due (the deferred part apart).
  final DateTime? remainingDueDate;

  /// D171, D174-2 (B5): «منه مؤخّر», its amount and its optional day; null
  /// when the mahr has none.
  final String? deferredAmount;
  final DateTime? deferredDueDate;

  /// The deferred part as a request body (`{amount, dueDate}`), or null.
  Map<String, dynamic>? get deferredRequestJson => deferredAmount == null
      ? null
      : {
          'amount': deferredAmount,
          'dueDate': deferredDueDate == null
              ? null
              : planDayToJson(deferredDueDate!),
        };

  Map<String, dynamic> toJson() => {
    'total': total,
    'settled': settled,
    'remainingDueDate': remainingDueDate?.toIso8601String(),
    if (deferredAmount != null)
      'deferred': {
        'amount': deferredAmount,
        'dueDate': deferredDueDate?.toIso8601String(),
      },
  };

  /// The body the server's `mahr` field takes (onboarding and import).
  Map<String, dynamic> toRequestJson() => {
    'total': total,
    'settled': settled,
    if (remainingDueDate != null)
      'remainingDueDate': planDayToJson(remainingDueDate!),
    'deferred': ?deferredRequestJson,
  };

  static DraftMahr? fromJson(Object? json) {
    if (json is! Map) return null;
    final total = json['total']?.toString().trim() ?? '';
    if (total.isEmpty) return null;
    final deferred = json['deferred'];
    final deferredAmount = deferred is Map
        ? deferred['amount']?.toString().trim()
        : null;
    return DraftMahr(
      total: total,
      settled: json['settled']?.toString().trim() ?? '0',
      remainingDueDate: DateTime.tryParse(
        json['remainingDueDate']?.toString() ?? '',
      ),
      deferredAmount: deferredAmount == null || deferredAmount.isEmpty
          ? null
          : deferredAmount,
      deferredDueDate: deferred is Map
          ? DateTime.tryParse(deferred['dueDate']?.toString() ?? '')
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DraftMahr &&
      other.total == total &&
      other.settled == settled &&
      other.remainingDueDate == remainingDueDate &&
      other.deferredAmount == deferredAmount &&
      other.deferredDueDate == deferredDueDate;

  @override
  int get hashCode => Object.hash(
    total,
    settled,
    remainingDueDate,
    deferredAmount,
    deferredDueDate,
  );
}

class GuestOnboardingDraft {
  const GuestOnboardingDraft({
    this.guestPlanId,
    this.planName,
    this.createdAt,
    this.isGuestPlan = false,
    this.needsSync = false,
    this.budgetSkipped = false,
    required this.selectedPath,
    required this.persona,
    required this.governorate,
    required this.city,
    required this.district,
    required this.neighborhood,
    required this.street,
    required this.addressNote,
    required this.weddingDate,
    required this.weddingDateUnknown,
    required this.priorities,
    required this.currency,
    required this.estimatedBudget,
    required this.selectedCategoryKeys,
    this.mahr,
    this.budgetIncludesMahr,
  });

  const GuestOnboardingDraft.empty()
    : guestPlanId = null,
      planName = null,
      createdAt = null,
      isGuestPlan = false,
      needsSync = false,
      budgetSkipped = false,
      selectedPath = null,
      persona = null,
      governorate = null,
      city = null,
      district = null,
      neighborhood = null,
      street = null,
      addressNote = null,
      weddingDate = null,
      weddingDateUnknown = false,
      priorities = const [],
      currency = null,
      estimatedBudget = null,
      selectedCategoryKeys = const [],
      mahr = null,
      budgetIncludesMahr = null;

  factory GuestOnboardingDraft.quickLocalPlanSetup({
    required String planName,
    required GuestPersona persona,
    required WeddingLocationDraft location,
    required DateTime? weddingDate,
    required String currency,
    String? area,
    String? neighborhood,
    String? estimatedBudget,
    List<String> startingItemNames = const [],
    DraftMahr? mahr,
    bool? budgetIncludesMahr,
  }) {
    final budget = estimatedBudget?.replaceAll(',', '').trim();
    final skipped = budget == null || budget.isEmpty;
    final cleanArea = _stringOrNull(area);
    final cleanNeighborhood = _stringOrNull(neighborhood);
    return GuestOnboardingDraft(
      planName: planName.trim(),
      selectedPath: GuestOnboardingPath.weddingUser,
      persona: persona,
      governorate: location.governorate,
      city: location.cityOrDistrict,
      district: cleanArea,
      neighborhood:
          cleanNeighborhood ??
          (cleanArea == null ? location.areaOrNeighborhood : null),
      street: location.street,
      addressNote: location.detailedAddress,
      weddingDate: weddingDate,
      // «ما حددنا الموعد بعد» is a real answer, not a missing one.
      weddingDateUnknown: weddingDate == null,
      priorities: const [],
      currency: currency.trim(),
      estimatedBudget: skipped ? null : budget,
      budgetSkipped: skipped,
      // The plan's starting budget items, sent by name on import.
      selectedCategoryKeys: List.unmodifiable(startingItemNames),
      mahr: mahr,
      budgetIncludesMahr: skipped ? null : budgetIncludesMahr,
    );
  }

  final String? guestPlanId;
  final String? planName;
  final DateTime? createdAt;
  final bool isGuestPlan;
  final bool needsSync;
  final bool budgetSkipped;
  final GuestOnboardingPath? selectedPath;
  final GuestPersona? persona;
  final String? governorate;
  final String? city;
  final String? district;
  final String? neighborhood;
  final String? street;
  final String? addressNote;
  final DateTime? weddingDate;
  final bool weddingDateUnknown;
  final List<String> priorities;
  final String? currency;
  final String? estimatedBudget;
  final List<String> selectedCategoryKeys;

  /// a06's answer; null when the mahr was not agreed yet («ما اتفقنا بعد»).
  final DraftMahr? mahr;

  /// D114: the groom's answer while writing the budget, whether the mahr
  /// counts inside it. Null: never asked or answered, so nothing is sent
  /// and the account keeps its own (false); see [mahrInsideBudget].
  final bool? budgetIncludesMahr;

  /// D114: the mahr counts inside the budget: the groom said so (the bride
  /// receives the mahr, so never on her plan).
  bool get mahrInsideBudget =>
      budgetIncludesMahr == true && persona == GuestPersona.groom;

  bool get hasPath => selectedPath != null;

  bool get hasPersona => persona != null;

  bool get hasPlanName => planName?.trim().isNotEmpty == true;

  WeddingLocationDraft get weddingLocation {
    return WeddingLocationDraft.fromLegacyFields(
      governorate: governorate,
      city: city,
      district: district,
      neighborhood: neighborhood,
      street: street,
      addressNote: addressNote,
    );
  }

  bool get hasLocationSeed => weddingLocation.hasAnyLocation;

  bool get hasStructuredLocation => weddingLocation.hasRequiredLocation;

  String get locationDisplayLabel => weddingLocation.displayLabel;

  bool get hasTimelineSeed => weddingDate != null || weddingDateUnknown;

  bool get hasRequiredWeddingDate => weddingDate != null;

  bool get hasRequiredBudget {
    return currency?.trim().isNotEmpty == true &&
        estimatedBudget?.replaceAll(',', '').trim().isNotEmpty == true;
  }

  bool get isWeddingUser => selectedPath == GuestOnboardingPath.weddingUser;

  bool get hasMinimumPlanSeed {
    return isWeddingUser && hasPersona && hasLocationSeed && hasTimelineSeed;
  }

  bool get canGenerateLocalPreview {
    return hasMinimumPlanSeed && selectedCategoryKeys.isNotEmpty;
  }

  bool get hasRequiredLocalPlanData {
    return isWeddingUser &&
        hasPersona &&
        hasPlanName &&
        hasLocationSeed &&
        hasTimelineSeed &&
        (hasRequiredBudget || budgetSkipped);
  }

  bool get canOpenLocalDashboard {
    return hasRequiredLocalPlanData;
  }

  bool get isCompleteGuestPlan {
    return isGuestPlan &&
        needsSync &&
        (guestPlanId?.startsWith('guest-plan-') == true ||
            guestPlanId?.startsWith('local-guest-') == true) &&
        createdAt != null &&
        canOpenLocalDashboard;
  }

  GuestOnboardingDraft copyWith({
    String? guestPlanId,
    bool clearGuestPlanId = false,
    String? planName,
    bool clearPlanName = false,
    DateTime? createdAt,
    bool clearCreatedAt = false,
    bool? isGuestPlan,
    bool? needsSync,
    bool? budgetSkipped,
    GuestOnboardingPath? selectedPath,
    bool clearSelectedPath = false,
    GuestPersona? persona,
    bool clearPersona = false,
    String? governorate,
    bool clearGovernorate = false,
    String? city,
    bool clearCity = false,
    String? district,
    bool clearDistrict = false,
    String? neighborhood,
    bool clearNeighborhood = false,
    String? street,
    bool clearStreet = false,
    String? addressNote,
    bool clearAddressNote = false,
    DateTime? weddingDate,
    bool clearWeddingDate = false,
    bool? weddingDateUnknown,
    List<String>? priorities,
    String? currency,
    String? estimatedBudget,
    bool clearBudget = false,
    List<String>? selectedCategoryKeys,
    DraftMahr? mahr,
    bool clearMahr = false,
    bool? budgetIncludesMahr,
  }) {
    // D114: a plan whose persona changes starts over with the mahr outside
    // the budget, as the account does.
    final personaChanged =
        !clearPersona && persona != null && persona != this.persona;
    final nextBudgetIncludesMahr =
        budgetIncludesMahr ??
        (clearBudget || clearPersona || personaChanged
            ? null
            : this.budgetIncludesMahr);
    final nextWeddingDateUnknown =
        weddingDateUnknown ?? this.weddingDateUnknown;
    final nextWeddingDate = clearWeddingDate || nextWeddingDateUnknown
        ? null
        : weddingDate ?? this.weddingDate;

    return GuestOnboardingDraft(
      guestPlanId: clearGuestPlanId ? null : guestPlanId ?? this.guestPlanId,
      planName: clearPlanName ? null : planName ?? this.planName,
      createdAt: clearCreatedAt ? null : createdAt ?? this.createdAt,
      isGuestPlan: isGuestPlan ?? this.isGuestPlan,
      needsSync: needsSync ?? this.needsSync,
      budgetSkipped: budgetSkipped ?? this.budgetSkipped,
      selectedPath: clearSelectedPath
          ? null
          : selectedPath ?? this.selectedPath,
      persona: clearPersona ? null : persona ?? this.persona,
      governorate: clearGovernorate ? null : governorate ?? this.governorate,
      city: clearCity ? null : city ?? this.city,
      district: clearDistrict ? null : district ?? this.district,
      neighborhood: clearNeighborhood
          ? null
          : neighborhood ?? this.neighborhood,
      street: clearStreet ? null : street ?? this.street,
      addressNote: clearAddressNote ? null : addressNote ?? this.addressNote,
      weddingDate: nextWeddingDate,
      weddingDateUnknown: nextWeddingDateUnknown,
      priorities: List.unmodifiable(priorities ?? this.priorities),
      currency: clearBudget ? null : currency ?? this.currency,
      estimatedBudget: clearBudget
          ? null
          : estimatedBudget ?? this.estimatedBudget,
      selectedCategoryKeys: List.unmodifiable(
        selectedCategoryKeys ?? this.selectedCategoryKeys,
      ),
      mahr: clearMahr ? null : mahr ?? this.mahr,
      budgetIncludesMahr: nextBudgetIncludesMahr,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guestPlanId': guestPlanId,
      'planName': planName,
      'createdAt': createdAt?.toIso8601String(),
      'isGuestPlan': isGuestPlan,
      'needsSync': needsSync,
      'budgetSkipped': budgetSkipped,
      'selectedPath': selectedPath?.name,
      'persona': persona?.name,
      'governorate': governorate,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'street': street,
      'addressNote': addressNote,
      'weddingDate': weddingDate?.toIso8601String(),
      'weddingDateUnknown': weddingDateUnknown,
      'priorities': priorities,
      'currency': currency,
      'estimatedBudget': estimatedBudget,
      'selectedCategoryKeys': selectedCategoryKeys,
      'mahr': mahr?.toJson(),
      'budgetIncludesMahr': ?budgetIncludesMahr,
    };
  }

  static GuestOnboardingDraft fromJson(Map<String, dynamic> json) {
    final weddingDateUnknown = json['weddingDateUnknown'] == true;
    final guestPlanId = _stringOrNull(json['guestPlanId']);
    final createdAt = _dateTimeOrNull(json['createdAt']);
    final isGuestPlan = json['isGuestPlan'] == true;
    final needsSync = json['needsSync'] == true;
    final estimatedBudget = _stringOrNull(json['estimatedBudget']);
    final isPersistedLocalPlan =
        isGuestPlan &&
        needsSync &&
        createdAt != null &&
        (guestPlanId?.startsWith('guest-plan-') == true ||
            guestPlanId?.startsWith('local-guest-') == true);
    return GuestOnboardingDraft(
      guestPlanId: guestPlanId,
      planName: _stringOrNull(json['planName']),
      createdAt: createdAt,
      isGuestPlan: isGuestPlan,
      needsSync: needsSync,
      budgetSkipped:
          json['budgetSkipped'] == true ||
          (isPersistedLocalPlan && estimatedBudget == null),
      selectedPath: _enumByName(
        GuestOnboardingPath.values,
        json['selectedPath'],
      ),
      persona: _enumByName(GuestPersona.values, json['persona']),
      governorate: _stringOrNull(json['governorate']),
      city: _stringOrNull(json['city']),
      district: _stringOrNull(json['district']),
      neighborhood: _stringOrNull(json['neighborhood']),
      street: _stringOrNull(json['street']),
      addressNote: _stringOrNull(json['addressNote']),
      weddingDate: weddingDateUnknown
          ? null
          : _dateTimeOrNull(json['weddingDate']),
      weddingDateUnknown: weddingDateUnknown,
      priorities: List.unmodifiable(_stringList(json['priorities'])),
      currency: _stringOrNull(json['currency']),
      estimatedBudget: estimatedBudget,
      selectedCategoryKeys: List.unmodifiable(
        _stringList(json['selectedCategoryKeys']),
      ),
      mahr: DraftMahr.fromJson(json['mahr']),
      // D114: a draft saved before it has none.
      budgetIncludesMahr: json['budgetIncludesMahr'] is bool
          ? json['budgetIncludesMahr'] as bool
          : null,
    );
  }

  static T? _enumByName<T extends Enum>(List<T> values, Object? name) {
    if (name is! String) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  static String? _stringOrNull(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static DateTime? _dateTimeOrNull(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList(growable: false);
  }

  @override
  bool operator ==(Object other) {
    return other is GuestOnboardingDraft &&
        other.guestPlanId == guestPlanId &&
        other.planName == planName &&
        other.createdAt == createdAt &&
        other.isGuestPlan == isGuestPlan &&
        other.needsSync == needsSync &&
        other.budgetSkipped == budgetSkipped &&
        other.selectedPath == selectedPath &&
        other.persona == persona &&
        other.governorate == governorate &&
        other.city == city &&
        other.district == district &&
        other.neighborhood == neighborhood &&
        other.street == street &&
        other.addressNote == addressNote &&
        other.weddingDate == weddingDate &&
        other.weddingDateUnknown == weddingDateUnknown &&
        _sameList(other.priorities, priorities) &&
        other.currency == currency &&
        other.estimatedBudget == estimatedBudget &&
        _sameList(other.selectedCategoryKeys, selectedCategoryKeys) &&
        other.mahr == mahr &&
        other.budgetIncludesMahr == budgetIncludesMahr;
  }

  @override
  int get hashCode {
    return Object.hashAll([
      guestPlanId,
      planName,
      createdAt,
      isGuestPlan,
      needsSync,
      budgetSkipped,
      selectedPath,
      persona,
      governorate,
      city,
      district,
      neighborhood,
      street,
      addressNote,
      weddingDate,
      weddingDateUnknown,
      Object.hashAll(priorities),
      currency,
      estimatedBudget,
      Object.hashAll(selectedCategoryKeys),
      mahr,
      budgetIncludesMahr,
    ]);
  }

  static bool _sameList(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index += 1) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }
}
