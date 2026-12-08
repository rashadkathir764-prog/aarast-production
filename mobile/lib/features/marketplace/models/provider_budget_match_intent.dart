/// A search started from one of the plan's money items (G40): the item's
/// name and amount, and the directory categories the server says land in it
/// (`providerCategoryIds`, the rule an accepted offer is filed by). The
/// directory lists the providers of any of those categories.
class ProviderBudgetMatchIntent {
  const ProviderBudgetMatchIntent({
    required this.budgetCategoryName,
    required this.allocatedAmount,
    this.providerCategoryIds = const [],
    this.currency = 'YER',
  });

  final String budgetCategoryName;
  final String? allocatedAmount;
  final List<String> providerCategoryIds;

  /// The plan's currency (D195): a price is weighed against the item only
  /// in it, never converted.
  final String currency;

  /// Whether a price in [priceCurrency] can be weighed against the item.
  bool sameCurrency(String? priceCurrency) =>
      (priceCurrency ?? 'YER').toUpperCase() == currency.toUpperCase();

  double get allocatedValue => _moneyValue(allocatedAmount);
  bool get hasBudget => allocatedValue > 0;
  double? get requestMin => hasBudget ? allocatedValue * 0.80 : null;
  double? get requestMax => hasBudget ? allocatedValue : null;
}

/// «ضمن بندك»: a provider's lowest price does not pass the item's amount.
/// The one rule the directory's row and his page read; over it the row says
/// «أعلى من بندك» and the page says nothing.
bool priceFitsItem(num lowestPrice, num itemAmount) =>
    itemAmount > 0 && lowestPrice <= itemAmount;

/// The catalog's slugs for the wedding venue (the server's
/// `VENUE_PROVIDER_CATEGORY_SLUG`) and for meals (C45: both are told how
/// many guests come).
const venueCategorySlug = 'wedding-halls';
const cateringCategorySlug = 'catering';

/// G40: the money item whose server-listed categories hold the first of
/// [categoryIds] that any item holds (a category lands in one item only).
T? budgetItemForCategories<T>(
  Iterable<T> items,
  List<String> Function(T item) categoriesOf,
  Iterable<String?> categoryIds,
) {
  for (final id in categoryIds) {
    if (id == null || id.isEmpty) continue;
    for (final item in items) {
      if (categoriesOf(item).contains(id)) return item;
    }
  }
  return null;
}

class ProviderQuoteInitialContext {
  const ProviderQuoteInitialContext({this.serviceId, this.budgetIntent});

  final String? serviceId;
  final ProviderBudgetMatchIntent? budgetIntent;
}

double _moneyValue(String? value) {
  return double.tryParse(value?.replaceAll(',', '').trim() ?? '') ?? 0;
}
