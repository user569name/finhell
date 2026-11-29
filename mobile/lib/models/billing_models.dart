/// Тарифы, заказы, Premium-статус и монетизационные блоки.
class BillingProduct {
  const BillingProduct({
    required this.id,
    required this.kind,
    required this.title,
    required this.price,
    required this.priceKopecks,
    required this.priceLabel,
    this.subtitle = '',
    this.description = '',
    this.currency = 'RUB',
    this.tokens = 0,
    this.days = 0,
    this.badge = '',
    this.features = const [],
  });

  final String id;
  final String kind;
  final String title;
  final String subtitle;
  final String description;
  final double price;
  final int priceKopecks;
  final String priceLabel;
  final String currency;
  final int tokens;
  final int days;
  final String badge;
  final List<String> features;

  bool get isPremium => kind == 'premium';
  bool get isTokens => kind == 'tokens';

  factory BillingProduct.fromJson(Map<String, dynamic> json) {
    return BillingProduct(
      id: (json['id'] ?? '').toString(),
      kind: (json['kind'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: _double(json['price']),
      priceKopecks: _int(json['price_kopecks']),
      priceLabel: (json['price_label'] ?? '').toString(),
      currency: (json['currency'] ?? 'RUB').toString(),
      tokens: _int(json['tokens']),
      days: _int(json['days']),
      badge: (json['badge'] ?? '').toString(),
      features: _strings(json['features']),
    );
  }
}

class BillingCatalog {
  const BillingCatalog({
    required this.provider,
    required this.demo,
    required this.currency,
    required this.products,
    required this.premiumBenefits,
    required this.premiumFromLabel,
  });

  final String provider;
  final bool demo;
  final String currency;
  final List<BillingProduct> products;
  final List<String> premiumBenefits;
  final String premiumFromLabel;

  List<BillingProduct> get premiumProducts =>
      products.where((product) => product.isPremium).toList();
  List<BillingProduct> get tokenProducts =>
      products.where((product) => product.isTokens).toList();

  factory BillingCatalog.fromJson(Map<String, dynamic> json) {
    final rawProducts = json['products'];
    return BillingCatalog(
      provider: (json['provider'] ?? 'demo').toString(),
      demo: json['demo'] == true,
      currency: (json['currency'] ?? 'RUB').toString(),
      products: rawProducts is List
          ? rawProducts
                .whereType<Map<String, dynamic>>()
                .map(BillingProduct.fromJson)
                .toList()
          : const [],
      premiumBenefits: _strings(json['premium_benefits']),
      premiumFromLabel: (json['premium_from_label'] ?? '').toString(),
    );
  }
}

class BillingOrder {
  const BillingOrder({
    required this.id,
    required this.productId,
    required this.productKind,
    required this.title,
    required this.amount,
    required this.amountKopecks,
    required this.priceLabel,
    required this.currency,
    required this.status,
    required this.provider,
    required this.createdAt,
    this.demo = false,
    this.returnPath = '/optimizer',
    this.paidAt,
    this.creditedAt,
    this.confirmationUrl,
    this.demoToken,
    this.tokens,
    this.premium,
    this.premiumUntil,
    this.premiumDaysLeft,
    this.alreadyCredited,
  });

  final String id;
  final String productId;
  final String productKind;
  final String title;
  final double amount;
  final int amountKopecks;
  final String priceLabel;
  final String currency;
  final String status;
  final String provider;
  final bool demo;
  final String returnPath;
  final String createdAt;
  final String? paidAt;
  final String? creditedAt;
  final String? confirmationUrl;
  final String? demoToken;
  final int? tokens;
  final bool? premium;
  final String? premiumUntil;
  final int? premiumDaysLeft;
  final bool? alreadyCredited;

  bool get isSucceeded => status == 'succeeded';
  bool get isPending => status == 'pending';
  bool get isCanceled => status == 'canceled' || status == 'failed';
  bool get isPremiumProduct => productKind == 'premium';

  factory BillingOrder.fromJson(Map<String, dynamic> json) {
    return BillingOrder(
      id: (json['id'] ?? '').toString(),
      productId: (json['product_id'] ?? '').toString(),
      productKind: (json['product_kind'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      amount: _double(json['amount']),
      amountKopecks: _int(json['amount_kopecks']),
      priceLabel: (json['price_label'] ?? '').toString(),
      currency: (json['currency'] ?? 'RUB').toString(),
      status: (json['status'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      demo: json['demo'] == true,
      returnPath: (json['return_path'] ?? '/optimizer').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      paidAt: json['paid_at']?.toString(),
      creditedAt: json['credited_at']?.toString(),
      confirmationUrl: json['confirmation_url']?.toString(),
      demoToken: json['demo_token']?.toString(),
      tokens: json['tokens'] == null ? null : _int(json['tokens']),
      premium: json['premium'] == null ? null : json['premium'] == true,
      premiumUntil: json['premium_until']?.toString(),
      premiumDaysLeft: json['premium_days_left'] == null
          ? null
          : _int(json['premium_days_left']),
      alreadyCredited: json['already_credited'] == null
          ? null
          : json['already_credited'] == true,
    );
  }
}

class BillingStatus {
  const BillingStatus({
    required this.tokens,
    required this.premium,
    required this.calculationCost,
    required this.effectiveCalculationCost,
    this.premiumUntil,
    this.premiumDaysLeft = 0,
    this.orders = const [],
  });

  final int tokens;
  final bool premium;
  final String? premiumUntil;
  final int premiumDaysLeft;
  final int calculationCost;
  final int effectiveCalculationCost;
  final List<BillingOrder> orders;

  factory BillingStatus.fromJson(Map<String, dynamic> json) {
    final rawOrders = json['orders'];
    final calculationCost = _int(json['calculation_cost'], 1);
    return BillingStatus(
      tokens: _int(json['tokens']),
      premium: json['premium'] == true,
      premiumUntil: json['premium_until']?.toString(),
      premiumDaysLeft: _int(json['premium_days_left']),
      calculationCost: calculationCost,
      effectiveCalculationCost: json['effective_calculation_cost'] == null
          ? calculationCost
          : _int(json['effective_calculation_cost']),
      orders: rawOrders is List
          ? rawOrders
                .whereType<Map<String, dynamic>>()
                .map(BillingOrder.fromJson)
                .toList()
          : const [],
    );
  }
}

class AdsConfig {
  const AdsConfig({
    required this.enabled,
    required this.mode,
    this.adsenseClient = '',
    this.slots = const {},
  });

  final bool enabled;
  final String mode;
  final String adsenseClient;
  final Map<String, String> slots;

  factory AdsConfig.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final slots = <String, String>{};
    if (rawSlots is Map) {
      rawSlots.forEach((key, value) {
        slots[key.toString()] = value?.toString() ?? '';
      });
    }
    return AdsConfig(
      enabled: json['enabled'] != false,
      mode: (json['mode'] ?? 'placeholder').toString(),
      adsenseClient: (json['adsense_client'] ?? '').toString(),
      slots: slots,
    );
  }
}

class PartnerOffer {
  const PartnerOffer({
    required this.id,
    required this.tag,
    required this.title,
    required this.url,
    this.subtitle = '',
    this.affiliate = false,
  });

  final String id;
  final String tag;
  final String title;
  final String subtitle;
  final String url;
  final bool affiliate;

  factory PartnerOffer.fromJson(Map<String, dynamic> json) {
    return PartnerOffer(
      id: (json['id'] ?? '').toString(),
      tag: (json['tag'] ?? 'Предложение').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      affiliate: json['affiliate'] == true,
    );
  }
}

class MonetizationInfo {
  const MonetizationInfo({
    required this.ads,
    required this.offers,
    required this.disclosure,
    required this.premiumBenefits,
  });

  final AdsConfig ads;
  final List<PartnerOffer> offers;
  final String disclosure;
  final List<String> premiumBenefits;

  factory MonetizationInfo.fromJson(Map<String, dynamic> json) {
    final rawAds = json['ads'];
    final rawOffers = json['offers'];
    return MonetizationInfo(
      ads: rawAds is Map<String, dynamic>
          ? AdsConfig.fromJson(rawAds)
          : const AdsConfig(enabled: false, mode: 'placeholder'),
      offers: rawOffers is List
          ? rawOffers
                .whereType<Map<String, dynamic>>()
                .map(PartnerOffer.fromJson)
                .toList()
          : const [],
      disclosure: (json['disclosure'] ?? '').toString(),
      premiumBenefits: _strings(json['premium_benefits']),
    );
  }
}

int _int(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _double(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

List<String> _strings(dynamic value) {
  if (value is! List) return const [];
  return value.map((item) => item.toString()).toList();
}
