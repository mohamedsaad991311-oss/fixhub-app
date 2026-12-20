// lib/features/staff/data/models/staff_member.dart

import '../../../auth/data/models/app_user.dart' show UserRole, UserRoleX;

/// أنواع أنظمة الرواتب الخمسة للموظفين والفنيين
enum SalaryType {
  monthly, // 1. راتب شهري ثابت
  weekly, // 2. راتب أسبوعي
  daily, // 3. نظام اليومية الثابتة
  perPiece, // 4. بالقطعة / فريلانسر
  cashDraw, // 5. سحب / عجز من الخزنة (تصفية حساب)
}

extension SalaryTypeX on SalaryType {
  String get dbValue {
    switch (this) {
      case SalaryType.monthly:
        return 'monthly';
      case SalaryType.weekly:
        return 'weekly';
      case SalaryType.daily:
        return 'daily';
      case SalaryType.perPiece:
        return 'per_piece';
      case SalaryType.cashDraw:
        return 'cash_draw';
    }
  }

  String get labelAr {
    switch (this) {
      case SalaryType.monthly:
        return 'راتب شهري ثابت';
      case SalaryType.weekly:
        return 'راتب أسبوعي';
      case SalaryType.daily:
        return 'نظام اليومية الثابتة';
      case SalaryType.perPiece:
        return 'بالقطعة / فريلانسر';
      case SalaryType.cashDraw:
        return 'سحب / عجز من الخزنة';
    }
  }

  String get shortLabelAr {
    switch (this) {
      case SalaryType.monthly:
        return 'شهري';
      case SalaryType.weekly:
        return 'أسبوعي';
      case SalaryType.daily:
        return 'يومية';
      case SalaryType.perPiece:
        return 'بالقطعة';
      case SalaryType.cashDraw:
        return 'سحب/عجز';
    }
  }

  static SalaryType fromString(String? value) {
    switch (value) {
      case 'weekly':
        return SalaryType.weekly;
      case 'daily':
        return SalaryType.daily;
      case 'per_piece':
        return SalaryType.perPiece;
      case 'cash_draw':
        return SalaryType.cashDraw;
      case 'monthly':
      default:
        return SalaryType.monthly;
    }
  }
}

/// صلاحيات الموظف المخصصة (لا يعدلها إلا الأونر فقط)
class StaffPermissions {
  final bool canManageReceipts;
  final bool canManageSales;
  final bool canManageInventory;
  final bool canManageSuppliers;
  final bool canManageExpenses;
  final bool canManageLedger;
  final bool canViewReports;
  final bool canGiveDiscounts;
  final bool canManageStaff;
  final bool canManageSettings;

  const StaffPermissions({
    this.canManageReceipts = false,
    this.canManageSales = false,
    this.canManageInventory = false,
    this.canManageSuppliers = false,
    this.canManageExpenses = false,
    this.canManageLedger = false,
    this.canViewReports = false,
    this.canGiveDiscounts = false,
    this.canManageStaff = false,
    this.canManageSettings = false,
  });

  static const StaffPermissions all = StaffPermissions(
    canManageReceipts: true,
    canManageSales: true,
    canManageInventory: true,
    canManageSuppliers: true,
    canManageExpenses: true,
    canManageLedger: true,
    canViewReports: true,
    canGiveDiscounts: true,
    canManageStaff: true,
    canManageSettings: true,
  );

  static const StaffPermissions none = StaffPermissions();

  static const StaffPermissions technician = StaffPermissions(
    canManageReceipts: true,
    canManageInventory: true,
  );

  static const StaffPermissions receptionist = StaffPermissions(
    canManageReceipts: true,
    canManageSales: true,
  );

  static const StaffPermissions manager = StaffPermissions(
    canManageReceipts: true,
    canManageSales: true,
    canManageInventory: true,
    canManageSuppliers: true,
    canManageExpenses: true,
    canManageLedger: true,
    canViewReports: true,
    canGiveDiscounts: true,
  );

  Map<String, dynamic> toJson() => {
        'can_manage_receipts': canManageReceipts,
        'can_manage_sales': canManageSales,
        'can_manage_inventory': canManageInventory,
        'can_manage_suppliers': canManageSuppliers,
        'can_manage_expenses': canManageExpenses,
        'can_manage_ledger': canManageLedger,
        'can_view_reports': canViewReports,
        'can_give_discounts': canGiveDiscounts,
        'can_manage_staff': canManageStaff,
        'can_manage_settings': canManageSettings,
      };

  factory StaffPermissions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return none;
    return StaffPermissions(
      canManageReceipts: json['can_manage_receipts'] as bool? ?? false,
      canManageSales: json['can_manage_sales'] as bool? ?? false,
      canManageInventory: json['can_manage_inventory'] as bool? ?? false,
      canManageSuppliers: json['can_manage_suppliers'] as bool? ?? false,
      canManageExpenses: json['can_manage_expenses'] as bool? ?? false,
      canManageLedger: json['can_manage_ledger'] as bool? ?? false,
      canViewReports: json['can_view_reports'] as bool? ?? false,
      canGiveDiscounts: json['can_give_discounts'] as bool? ?? false,
      canManageStaff: json['can_manage_staff'] as bool? ?? false,
      canManageSettings: json['can_manage_settings'] as bool? ?? false,
    );
  }

  StaffPermissions copyWith({
    bool? canManageReceipts,
    bool? canManageSales,
    bool? canManageInventory,
    bool? canManageSuppliers,
    bool? canManageExpenses,
    bool? canManageLedger,
    bool? canViewReports,
    bool? canGiveDiscounts,
    bool? canManageStaff,
    bool? canManageSettings,
  }) {
    return StaffPermissions(
      canManageReceipts: canManageReceipts ?? this.canManageReceipts,
      canManageSales: canManageSales ?? this.canManageSales,
      canManageInventory: canManageInventory ?? this.canManageInventory,
      canManageSuppliers: canManageSuppliers ?? this.canManageSuppliers,
      canManageExpenses: canManageExpenses ?? this.canManageExpenses,
      canManageLedger: canManageLedger ?? this.canManageLedger,
      canViewReports: canViewReports ?? this.canViewReports,
      canGiveDiscounts: canGiveDiscounts ?? this.canGiveDiscounts,
      canManageStaff: canManageStaff ?? this.canManageStaff,
      canManageSettings: canManageSettings ?? this.canManageSettings,
    );
  }
}

class StaffMember {
  final String id;
  final String tenantId;
  final String? userId;
  final String fullName;
  final String? fullNameAr;
  final String? email;
  final String? phone;
  final String? avatarUrl;

  final UserRole role;
  final StaffPermissions permissions;

  // بيانات الوظيفة والرواتب الخمسة
  final DateTime? hireDate;
  final SalaryType salaryType;
  final double? salary; // الراتب الشهري أو الأساسي
  final double? weeklyRate; // الأجر الأسبوعي
  final double? dailyRate; // قيمة اليومية
  final double? pieceRate; // قيمة القطعة الافتراضية

  final bool isActive;
  final String? notes;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StaffMember({
    required this.id,
    required this.tenantId,
    this.userId,
    required this.fullName,
    this.fullNameAr,
    this.email,
    this.phone,
    this.avatarUrl,
    this.role = UserRole.technician,
    this.permissions = StaffPermissions.none,
    this.hireDate,
    this.salaryType = SalaryType.monthly,
    this.salary,
    this.weeklyRate,
    this.dailyRate,
    this.pieceRate,
    this.isActive = true,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  static const StaffMember empty = StaffMember(
    id: '',
    tenantId: '',
    fullName: '',
  );

  /// القيمة الأساسية للعرض حسب نوع الراتب المختار
  double get effectiveRate {
    switch (salaryType) {
      case SalaryType.monthly:
        return salary ?? 0;
      case SalaryType.weekly:
        return weeklyRate ?? salary ?? 0;
      case SalaryType.daily:
        return dailyRate ?? salary ?? 0;
      case SalaryType.perPiece:
        return pieceRate ?? salary ?? 0;
      case SalaryType.cashDraw:
        return salary ?? 0;
    }
  }

  StaffMember copyWith({
    String? id,
    String? tenantId,
    String? userId,
    String? fullName,
    String? fullNameAr,
    String? email,
    String? phone,
    String? avatarUrl,
    UserRole? role,
    StaffPermissions? permissions,
    DateTime? hireDate,
    SalaryType? salaryType,
    double? salary,
    double? weeklyRate,
    double? dailyRate,
    double? pieceRate,
    bool? isActive,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StaffMember(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      fullNameAr: fullNameAr ?? this.fullNameAr,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      hireDate: hireDate ?? this.hireDate,
      salaryType: salaryType ?? this.salaryType,
      salary: salary ?? this.salary,
      weeklyRate: weeklyRate ?? this.weeklyRate,
      dailyRate: dailyRate ?? this.dailyRate,
      pieceRate: pieceRate ?? this.pieceRate,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: json['id'] as String? ?? '',
      tenantId: json['tenant_id'] as String? ?? '',
      userId: json['user_id'] as String?,
      fullName: json['full_name'] as String? ?? '',
      fullNameAr: json['full_name_ar'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: UserRoleX.fromString(json['role'] as String?),
      permissions: StaffPermissions.fromJson(
        json['permissions'] as Map<String, dynamic>?,
      ),
      hireDate: _parseDate(json['hire_date']),
      salaryType: SalaryTypeX.fromString(json['salary_type'] as String?),
      salary: _parseDouble(json['salary']),
      weeklyRate: _parseDouble(json['weekly_rate']),
      dailyRate: _parseDouble(json['daily_rate']),
      pieceRate: _parseDouble(json['piece_rate']),
      isActive: json['is_active'] as bool? ?? true,
      notes: json['notes'] as String?,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'user_id': userId,
      'full_name': fullName,
      'full_name_ar': fullNameAr,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'role': role.name,
      'permissions': permissions.toJson(),
      'hire_date': hireDate?.toIso8601String().split('T').first,
      'salary_type': salaryType.dbValue,
      'salary': salary,
      'weekly_rate': weeklyRate,
      'daily_rate': dailyRate,
      'piece_rate': pieceRate,
      'is_active': isActive,
      'notes': notes,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'tenant_id': tenantId,
      'user_id': userId,
      'full_name': fullName,
      'full_name_ar': fullNameAr,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'role': role.name,
      'permissions': permissions.toJson(),
      'hire_date': hireDate?.toIso8601String().split('T').first,
      'salary_type': salaryType.dbValue,
      'salary': salary,
      'weekly_rate': weeklyRate,
      'daily_rate': dailyRate,
      'piece_rate': pieceRate,
      'is_active': isActive,
      'notes': notes,
    };
  }

  Map<String, dynamic> toMap() => toJson();

  factory StaffMember.fromMap(Map<dynamic, dynamic> map) {
    return StaffMember.fromJson(Map<String, dynamic>.from(map));
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  String displayName({bool isArabic = true}) {
    if (isArabic && fullNameAr != null && fullNameAr!.isNotEmpty) {
      return fullNameAr!;
    }
    return fullName;
  }

  String get initials {
    final n = fullName.trim();
    if (n.isEmpty) return '?';
    final parts = n.split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  bool get hasAccount => userId != null && userId!.isNotEmpty;
  bool get isOwner => role.isOwner;
  bool get isAdmin => role.isTenantAdmin;

  int get yearsOfService {
    if (hireDate == null) return 0;
    return DateTime.now().difference(hireDate!).inDays ~/ 365;
  }

  bool get isComplete =>
      id.isNotEmpty && tenantId.isNotEmpty && fullName.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StaffMember &&
        other.id == id &&
        other.tenantId == tenantId &&
        other.userId == userId &&
        other.fullName == fullName &&
        other.role == role &&
        other.salaryType == salaryType &&
        other.salary == salary &&
        other.weeklyRate == weeklyRate &&
        other.dailyRate == dailyRate &&
        other.pieceRate == pieceRate &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(
        id,
        tenantId,
        userId,
        fullName,
        role,
        salaryType,
        salary,
        weeklyRate,
        dailyRate,
        pieceRate,
        isActive,
      );

  @override
  String toString() {
    return 'StaffMember(id: $id, name: $fullName, type: ${salaryType.dbValue})';
  }
}
