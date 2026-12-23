// lib/features/auth/data/models/tenant.dart

/// ═══════════════════════════════════════════════════════════
/// Tenant — نموذج الورشة (Multi-tenant)
/// ═══════════════════════════════════════════════════════════
///
/// بيمثّل ورشة صيانة/محل واحد في تطبيق Taka. كل ورشة ليها:
/// - owner_id (المستخدم اللي أنشأها)
/// - staff (موظفين)
/// - receipts, inventory, suppliers, expenses, ...
/// - enabled_modes (الأوضاع الخمسة المفعلة من لوحة الأدمن)
///
enum SubscriptionPlan {
  free,
  basic,
  pro,
  enterprise,
}

/// الأوضاع الخمسة في تطبيق Taka
class TenantModes {
  TenantModes._();

  static const String maintenanceOnly = 'maintenance_only';
  static const String salesOnly = 'sales_only';
  static const String separated = 'separated';
  static const String integrated = 'integrated';
  static const String wallets = 'wallets';

  static const List<String> all = [
    maintenanceOnly,
    salesOnly,
    separated,
    integrated,
    wallets,
  ];

  static String labelAr(String mode) {
    switch (mode) {
      case maintenanceOnly:
        return 'الصيانة فقط';
      case salesOnly:
        return 'المبيعات فقط';
      case separated:
        return 'الصيانة والمبيعات منفصلين';
      case integrated:
        return 'الصيانة والمبيعات مدمجين';
      case wallets:
        return 'المحافظ الإلكترونية';
      default:
        return mode;
    }
  }
}

extension SubscriptionPlanX on SubscriptionPlan {
  String get labelAr {
    switch (this) {
      case SubscriptionPlan.free:
        return 'مجاني';
      case SubscriptionPlan.basic:
        return 'أساسي';
      case SubscriptionPlan.pro:
        return 'احترافي';
      case SubscriptionPlan.enterprise:
        return 'متقدم';
    }
  }

  String get labelEn {
    switch (this) {
      case SubscriptionPlan.free:
        return 'Free';
      case SubscriptionPlan.basic:
        return 'Basic';
      case SubscriptionPlan.pro:
        return 'Pro';
      case SubscriptionPlan.enterprise:
        return 'Enterprise';
    }
  }

  bool get isPaid => this != SubscriptionPlan.free;

  double get monthlyPrice {
    switch (this) {
      case SubscriptionPlan.free:
        return 0;
      case SubscriptionPlan.basic:
        return 99;
      case SubscriptionPlan.pro:
        return 199;
      case SubscriptionPlan.enterprise:
        return 499;
    }
  }

  int get maxStaff {
    switch (this) {
      case SubscriptionPlan.free:
        return 1;
      case SubscriptionPlan.basic:
        return 3;
      case SubscriptionPlan.pro:
        return 10;
      case SubscriptionPlan.enterprise:
        return 999;
    }
  }

  int get maxReceiptsPerMonth {
    switch (this) {
      case SubscriptionPlan.free:
        return 50;
      case SubscriptionPlan.basic:
        return 300;
      case SubscriptionPlan.pro:
        return 2000;
      case SubscriptionPlan.enterprise:
        return 999999;
    }
  }

  static SubscriptionPlan fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'free':
        return SubscriptionPlan.free;
      case 'basic':
        return SubscriptionPlan.basic;
      case 'pro':
        return SubscriptionPlan.pro;
      case 'enterprise':
        return SubscriptionPlan.enterprise;
      default:
        return SubscriptionPlan.free;
    }
  }
}

class Tenant {
  // ─── معلومات أساسية ───
  final String id;
  final String name;
  final String? nameAr;
  final String ownerId; // UUID من auth.users

  /// رقم هاتف صاحب الورشة (للأدمن)
  final String? ownerPhone;

  // ─── معلومات الاتصال ───
  final String? phone;
  final String? email;
  final String? address;
  final String? logoUrl;

  // ─── إعدادات ───
  final String currency; // 'EGP'
  final String timezone; // 'Africa/Cairo'

  // ─── الاشتراك والأوضاع ───
  final SubscriptionPlan subscriptionPlan;
  final DateTime? subscriptionExpiresAt;
  final List<String> enabledModes;

  // ─── الحالة ───
  final bool isActive;

  // ─── تواريخ ───
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Tenant({
    required this.id,
    required this.name,
    this.nameAr,
    required this.ownerId,
    this.ownerPhone,
    this.phone,
    this.email,
    this.address,
    this.logoUrl,
    this.currency = 'EGP',
    this.timezone = 'Africa/Cairo',
    this.subscriptionPlan = SubscriptionPlan.free,
    this.subscriptionExpiresAt,
    this.enabledModes = TenantModes.all,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  /// نسخة افتراضية
  static const Tenant empty = Tenant(
    id: '',
    name: '',
    ownerId: '',
  );

  // ═══════════════════════════════════════════════════════════
  // CopyWith
  // ═══════════════════════════════════════════════════════════

  Tenant copyWith({
    String? id,
    String? name,
    String? nameAr,
    String? ownerId,
    String? ownerPhone,
    String? phone,
    String? email,
    String? address,
    String? logoUrl,
    String? currency,
    String? timezone,
    SubscriptionPlan? subscriptionPlan,
    DateTime? subscriptionExpiresAt,
    List<String>? enabledModes,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Tenant(
      id: id ?? this.id,
      name: name ?? this.name,
      nameAr: nameAr ?? this.nameAr,
      ownerId: ownerId ?? this.ownerId,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      logoUrl: logoUrl ?? this.logoUrl,
      currency: currency ?? this.currency,
      timezone: timezone ?? this.timezone,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      subscriptionExpiresAt:
          subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      enabledModes: enabledModes ?? this.enabledModes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ═══════════════════════════════════════════════════════════
  // fromJson — من Supabase
  // ═══════════════════════════════════════════════════════════

  factory Tenant.fromJson(Map<String, dynamic> json) {
    final rawModes = json['enabled_modes'];
    final List<String> parsedModes = rawModes is List
        ? rawModes.map((e) => e.toString()).toList()
        : List<String>.from(TenantModes.all);

    return Tenant(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      nameAr: json['name_ar'] as String?,
      ownerId: json['owner_id'] as String? ?? '',
      ownerPhone: json['owner_phone'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      address: json['address'] as String?,
      logoUrl: json['logo_url'] as String?,
      currency: json['currency'] as String? ?? 'EGP',
      timezone: json['timezone'] as String? ?? 'Africa/Cairo',
      subscriptionPlan: SubscriptionPlanX.fromString(
        json['subscription_plan'] as String?,
      ),
      subscriptionExpiresAt: _parseDate(json['subscription_expires_at']),
      enabledModes: parsedModes,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // toJson — لـ Supabase
  // ═══════════════════════════════════════════════════════════

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'name_ar': nameAr,
      'owner_id': ownerId,
      'owner_phone': ownerPhone,
      'phone': phone,
      'email': email,
      'address': address,
      'logo_url': logoUrl,
      'currency': currency,
      'timezone': timezone,
      'subscription_plan': subscriptionPlan.name,
      'subscription_expires_at': subscriptionExpiresAt?.toIso8601String(),
      'enabled_modes': enabledModes,
      'is_active': isActive,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// نسخة للـ insert (بدون timestamps)
  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'name_ar': nameAr,
      'owner_id': ownerId,
      'owner_phone': ownerPhone,
      'phone': phone,
      'email': email,
      'address': address,
      'logo_url': logoUrl,
      'currency': currency,
      'timezone': timezone,
      'subscription_plan': subscriptionPlan.name,
      'enabled_modes': enabledModes,
      'is_active': isActive,
    };
  }

  // ═══════════════════════════════════════════════════════════
  // toMap / fromMap — لـ Hive
  // ═══════════════════════════════════════════════════════════

  Map<String, dynamic> toMap() => toJson();

  factory Tenant.fromMap(Map<dynamic, dynamic> map) {
    return Tenant.fromJson(Map<String, dynamic>.from(map));
  }

  // ═══════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  // ─── Getters ───

  bool hasMode(String mode) => enabledModes.contains(mode);

  String displayName({bool isArabic = true}) {
    if (isArabic && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    return name;
  }

  String get initials {
    final n = name.trim();
    if (n.isEmpty) return '?';
    final parts = n.split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  bool get isSubscriptionExpired {
    if (subscriptionExpiresAt == null) return false;
    return subscriptionExpiresAt!.isBefore(DateTime.now());
  }

  int get subscriptionDaysLeft {
    if (subscriptionExpiresAt == null) return 0;
    final diff = subscriptionExpiresAt!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool get hasActiveSubscription {
    if (subscriptionPlan == SubscriptionPlan.free) return true;
    if (subscriptionExpiresAt == null) return false;
    return subscriptionExpiresAt!.isAfter(DateTime.now());
  }

  bool get isComplete => id.isNotEmpty && name.isNotEmpty && ownerId.isNotEmpty;

  // ═══════════════════════════════════════════════════════════
  // Equality
  // ═══════════════════════════════════════════════════════════

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Tenant &&
        other.id == id &&
        other.name == name &&
        other.nameAr == nameAr &&
        other.ownerId == ownerId &&
        other.ownerPhone == ownerPhone &&
        other.phone == phone &&
        other.email == email &&
        other.address == address &&
        other.logoUrl == logoUrl &&
        other.currency == currency &&
        other.timezone == timezone &&
        other.subscriptionPlan == subscriptionPlan &&
        other.subscriptionExpiresAt == subscriptionExpiresAt &&
        other.enabledModes.length == enabledModes.length &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        nameAr,
        ownerId,
        ownerPhone,
        phone,
        email,
        address,
        logoUrl,
        currency,
        timezone,
        subscriptionPlan,
        subscriptionExpiresAt,
        enabledModes.length,
        isActive,
      );

  @override
  String toString() {
    return 'Tenant(id: $id, name: $name, owner: $ownerId, ownerPhone: $ownerPhone, plan: ${subscriptionPlan.name}, modes: $enabledModes)';
  }
}
