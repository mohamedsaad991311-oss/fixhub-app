// lib/features/receipts/data/models/receipt.dart

import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════
// Helper Functions
// ═══════════════════════════════════════════════════════════

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

double _parseDouble(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

List<T> _parseList<T>(
  dynamic value,
  T Function(Map<String, dynamic>) fromJson,
) {
  if (value == null) return [];
  if (value is List) {
    return value
        .whereType()
        .map((e) => fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
  return [];
}

List<String> _parseStringList(dynamic value) {
  if (value == null) return [];
  if (value is List) {
    return value.whereType<String>().toList();
  }
  return [];
}

// ═══════════════════════════════════════════════════════════
// ReceiptStatus — حالات الإيصال
// ═══════════════════════════════════════════════════════════
enum ReceiptStatus {
  received,
  inProgress,
  waitingParts,
  ready,
  delivered,
  rejected,
}

extension ReceiptStatusX on ReceiptStatus {
  String get labelAr {
    switch (this) {
      case ReceiptStatus.received:
        return 'تم الاستلام';
      case ReceiptStatus.inProgress:
        return 'قيد الإصلاح';
      case ReceiptStatus.waitingParts:
        return 'في انتظار قطعة';
      case ReceiptStatus.ready:
        return 'جاهز للاستلام';
      case ReceiptStatus.delivered:
        return 'تم التسليم';
      case ReceiptStatus.rejected:
        return 'مرفوض';
    }
  }

  String get labelEn {
    switch (this) {
      case ReceiptStatus.received:
        return 'Received';
      case ReceiptStatus.inProgress:
        return 'In Progress';
      case ReceiptStatus.waitingParts:
        return 'Waiting for Parts';
      case ReceiptStatus.ready:
        return 'Ready';
      case ReceiptStatus.delivered:
        return 'Delivered';
      case ReceiptStatus.rejected:
        return 'Rejected';
    }
  }

  IconData get icon {
    switch (this) {
      case ReceiptStatus.received:
        return Icons.inbox;
      case ReceiptStatus.inProgress:
        return Icons.build;
      case ReceiptStatus.waitingParts:
        return Icons.hourglass_empty;
      case ReceiptStatus.ready:
        return Icons.check_circle;
      case ReceiptStatus.delivered:
        return Icons.local_shipping;
      case ReceiptStatus.rejected:
        return Icons.cancel;
    }
  }

  Color get color {
    switch (this) {
      case ReceiptStatus.received:
        return const Color(0xFF3B82F6);
      case ReceiptStatus.inProgress:
        return const Color(0xFFF59E0B);
      case ReceiptStatus.waitingParts:
        return const Color(0xFF8B5CF6);
      case ReceiptStatus.ready:
        return const Color(0xFF10B981);
      case ReceiptStatus.delivered:
        return const Color(0xFF6B7280);
      case ReceiptStatus.rejected:
        return const Color(0xFFEF4444);
    }
  }

  bool get isFinal =>
      this == ReceiptStatus.delivered || this == ReceiptStatus.rejected;

  bool get isActive => !isFinal;

  int get order {
    switch (this) {
      case ReceiptStatus.received:
        return 0;
      case ReceiptStatus.inProgress:
        return 1;
      case ReceiptStatus.waitingParts:
        return 2;
      case ReceiptStatus.ready:
        return 3;
      case ReceiptStatus.delivered:
        return 4;
      case ReceiptStatus.rejected:
        return 5;
    }
  }

  static ReceiptStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'received':
        return ReceiptStatus.received;
      case 'in_progress':
      case 'inprogress':
        return ReceiptStatus.inProgress;
      case 'waiting_parts':
      case 'waitingparts':
        return ReceiptStatus.waitingParts;
      case 'ready':
        return ReceiptStatus.ready;
      case 'delivered':
        return ReceiptStatus.delivered;
      case 'rejected':
        return ReceiptStatus.rejected;
      default:
        return ReceiptStatus.received;
    }
  }

  ReceiptStatus? get next {
    switch (this) {
      case ReceiptStatus.received:
        return ReceiptStatus.inProgress;
      case ReceiptStatus.inProgress:
        return ReceiptStatus.ready;
      case ReceiptStatus.waitingParts:
        return ReceiptStatus.inProgress;
      case ReceiptStatus.ready:
        return ReceiptStatus.delivered;
      case ReceiptStatus.delivered:
      case ReceiptStatus.rejected:
        return null;
    }
  }
}

// ═══════════════════════════════════════════════════════════
// ReceiptPriority — الأولوية
// ═══════════════════════════════════════════════════════════
enum ReceiptPriority {
  low,
  normal,
  high,
  urgent,
}

extension ReceiptPriorityX on ReceiptPriority {
  String get labelAr {
    switch (this) {
      case ReceiptPriority.low:
        return 'منخفضة';
      case ReceiptPriority.normal:
        return 'عادية';
      case ReceiptPriority.high:
        return 'عالية';
      case ReceiptPriority.urgent:
        return 'عاجلة';
    }
  }

  String get labelEn {
    switch (this) {
      case ReceiptPriority.low:
        return 'Low';
      case ReceiptPriority.normal:
        return 'Normal';
      case ReceiptPriority.high:
        return 'High';
      case ReceiptPriority.urgent:
        return 'Urgent';
    }
  }

  Color get color {
    switch (this) {
      case ReceiptPriority.low:
        return const Color(0xFF6B7280);
      case ReceiptPriority.normal:
        return const Color(0xFF3B82F6);
      case ReceiptPriority.high:
        return const Color(0xFFF59E0B);
      case ReceiptPriority.urgent:
        return const Color(0xFFEF4444);
    }
  }

  static ReceiptPriority fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'low':
        return ReceiptPriority.low;
      case 'high':
        return ReceiptPriority.high;
      case 'urgent':
        return ReceiptPriority.urgent;
      default:
        return ReceiptPriority.normal;
    }
  }
}

// ═══════════════════════════════════════════════════════════
// ReceiptIssue — مشكلة واحدة
// ═══════════════════════════════════════════════════════════
class ReceiptIssue {
  final String title;
  final String? description;
  final double? cost;
  final bool isResolved;
  final String? categoryId;

  const ReceiptIssue({
    required this.title,
    this.description,
    this.cost,
    this.isResolved = false,
    this.categoryId,
  });

  ReceiptIssue copyWith({
    String? title,
    String? description,
    double? cost,
    bool? isResolved,
    String? categoryId,
  }) {
    return ReceiptIssue(
      title: title ?? this.title,
      description: description ?? this.description,
      cost: cost ?? this.cost,
      isResolved: isResolved ?? this.isResolved,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'cost': cost,
        'is_resolved': isResolved,
        'category_id': categoryId,
      };

  factory ReceiptIssue.fromJson(Map<String, dynamic> json) {
    return ReceiptIssue(
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      cost: (json['cost'] as num?)?.toDouble(),
      isResolved: json['is_resolved'] as bool? ?? false,
      categoryId: json['category_id'] as String?,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ReceiptAccessory — ملحق واحد
// ═══════════════════════════════════════════════════════════
class ReceiptAccessory {
  final String name;
  final bool isIncluded;
  final String? notes;

  const ReceiptAccessory({
    required this.name,
    this.isIncluded = true,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'is_included': isIncluded,
        'notes': notes,
      };

  factory ReceiptAccessory.fromJson(Map<String, dynamic> json) {
    return ReceiptAccessory(
      name: json['name'] as String? ?? '',
      isIncluded: json['is_included'] as bool? ?? true,
      notes: json['notes'] as String?,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ReceiptDevice — جهاز إضافي في نفس الإيصال
// ═══════════════════════════════════════════════════════════
class ReceiptDevice {
  final String? deviceBrand;
  final String? deviceModel;
  final String? deviceColor;
  final String? issueText;
  final String? accessoriesText;
  final double cost;

  const ReceiptDevice({
    this.deviceBrand,
    this.deviceModel,
    this.deviceColor,
    this.issueText,
    this.accessoriesText,
    this.cost = 0,
  });

  String get fullName {
    final parts = [deviceBrand, deviceModel]
        .where((e) => e != null && e.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'جهاز إضافي';
    return parts.join(' ');
  }

  ReceiptDevice copyWith({
    String? deviceBrand,
    String? deviceModel,
    String? deviceColor,
    String? issueText,
    String? accessoriesText,
    double? cost,
  }) {
    return ReceiptDevice(
      deviceBrand: deviceBrand ?? this.deviceBrand,
      deviceModel: deviceModel ?? this.deviceModel,
      deviceColor: deviceColor ?? this.deviceColor,
      issueText: issueText ?? this.issueText,
      accessoriesText: accessoriesText ?? this.accessoriesText,
      cost: cost ?? this.cost,
    );
  }

  Map<String, dynamic> toJson() => {
        'device_brand': deviceBrand,
        'device_model': deviceModel,
        'device_color': deviceColor,
        'issue_text': issueText,
        'accessories_text': accessoriesText,
        'cost': cost,
      };

  factory ReceiptDevice.fromJson(Map<String, dynamic> json) {
    return ReceiptDevice(
      deviceBrand: json['device_brand'] as String?,
      deviceModel: json['device_model'] as String?,
      deviceColor: json['device_color'] as String?,
      issueText: json['issue_text'] as String?,
      accessoriesText: json['accessories_text'] as String?,
      cost: _parseDouble(json['cost']),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// StatusChange — تغيير حالة
// ═══════════════════════════════════════════════════════════
class StatusChange {
  final ReceiptStatus status;
  final DateTime changedAt;
  final String? note;
  final String? changedBy;

  const StatusChange({
    required this.status,
    required this.changedAt,
    this.note,
    this.changedBy,
  });

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'changed_at': changedAt.toIso8601String(),
        'note': note,
        'changed_by': changedBy,
      };

  factory StatusChange.fromJson(Map<String, dynamic> json) {
    return StatusChange(
      status: ReceiptStatusX.fromString(json['status'] as String?),
      changedAt: _parseDate(json['changed_at']) ?? DateTime.now(),
      note: json['note'] as String?,
      changedBy: json['changed_by'] as String?,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Receipt — النموذج الرئيسي
// ═══════════════════════════════════════════════════════════
class Receipt {
  final String id;
  final String tenantId;
  final String receiptNumber;

  final String customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? customerNotes;

  final String? deviceType;
  final String? deviceBrand;
  final String? deviceModel;
  final String? deviceImei;
  final String? deviceSerial;
  final String? deviceColor;
  final String? devicePassword;
  final String? lockType;
  final String? lockPatternImage;
  final String? conditionNotes;

  final List<ReceiptIssue> issues;
  final List<ReceiptAccessory> accessories;
  final List<ReceiptDevice> extraDevices; // ✅ أجهزة إضافية في نفس الإيصال
  final List<String> images;

  final ReceiptStatus status;
  final List<StatusChange> statusHistory;
  final ReceiptPriority priority;

  final double estimatedCost;
  final double finalCost;
  final double partsCost;
  final double deposit;
  final double discount;
  final double tax;
  final double total;
  final bool isCommercial;

  final String? trackingToken;
  final String? technicianId;
  final int warrantyDays;

  final String? notes;
  final String? internalNotes;

  final DateTime? expectedDeliveryDate;
  final DateTime? deliveredAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  const Receipt({
    required this.id,
    required this.tenantId,
    required this.receiptNumber,
    required this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.customerNotes,
    this.deviceType,
    this.deviceBrand,
    this.deviceModel,
    this.deviceImei,
    this.deviceSerial,
    this.deviceColor,
    this.devicePassword,
    this.lockType,
    this.lockPatternImage,
    this.conditionNotes,
    this.issues = const [],
    this.accessories = const [],
    this.extraDevices = const [],
    this.images = const [],
    this.status = ReceiptStatus.received,
    this.statusHistory = const [],
    this.priority = ReceiptPriority.normal,
    this.estimatedCost = 0,
    this.finalCost = 0,
    this.partsCost = 0,
    this.deposit = 0,
    this.discount = 0,
    this.tax = 0,
    this.total = 0,
    this.isCommercial = false,
    this.trackingToken,
    this.technicianId,
    this.warrantyDays = 0,
    this.notes,
    this.internalNotes,
    this.expectedDeliveryDate,
    this.deliveredAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  static const Receipt empty = Receipt(
    id: '',
    tenantId: '',
    receiptNumber: '',
    customerName: '',
  );

  Receipt copyWith({
    String? id,
    String? tenantId,
    String? receiptNumber,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? customerNotes,
    String? deviceType,
    String? deviceBrand,
    String? deviceModel,
    String? deviceImei,
    String? deviceSerial,
    String? deviceColor,
    String? devicePassword,
    String? lockType,
    String? lockPatternImage,
    String? conditionNotes,
    List<ReceiptIssue>? issues,
    List<ReceiptAccessory>? accessories,
    List<ReceiptDevice>? extraDevices,
    List<String>? images,
    ReceiptStatus? status,
    List<StatusChange>? statusHistory,
    ReceiptPriority? priority,
    double? estimatedCost,
    double? finalCost,
    double? partsCost,
    double? deposit,
    double? discount,
    double? tax,
    double? total,
    bool? isCommercial,
    String? trackingToken,
    String? technicianId,
    int? warrantyDays,
    String? notes,
    String? internalNotes,
    DateTime? expectedDeliveryDate,
    DateTime? deliveredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return Receipt(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerNotes: customerNotes ?? this.customerNotes,
      deviceType: deviceType ?? this.deviceType,
      deviceBrand: deviceBrand ?? this.deviceBrand,
      deviceModel: deviceModel ?? this.deviceModel,
      deviceImei: deviceImei ?? this.deviceImei,
      deviceSerial: deviceSerial ?? this.deviceSerial,
      deviceColor: deviceColor ?? this.deviceColor,
      devicePassword: devicePassword ?? this.devicePassword,
      lockType: lockType ?? this.lockType,
      lockPatternImage: lockPatternImage ?? this.lockPatternImage,
      conditionNotes: conditionNotes ?? this.conditionNotes,
      issues: issues ?? this.issues,
      accessories: accessories ?? this.accessories,
      extraDevices: extraDevices ?? this.extraDevices,
      images: images ?? this.images,
      status: status ?? this.status,
      statusHistory: statusHistory ?? this.statusHistory,
      priority: priority ?? this.priority,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      finalCost: finalCost ?? this.finalCost,
      partsCost: partsCost ?? this.partsCost,
      deposit: deposit ?? this.deposit,
      discount: discount ?? this.discount,
      tax: tax ?? this.tax,
      total: total ?? this.total,
      isCommercial: isCommercial ?? this.isCommercial,
      trackingToken: trackingToken ?? this.trackingToken,
      technicianId: technicianId ?? this.technicianId,
      warrantyDays: warrantyDays ?? this.warrantyDays,
      notes: notes ?? this.notes,
      internalNotes: internalNotes ?? this.internalNotes,
      expectedDeliveryDate: expectedDeliveryDate ?? this.expectedDeliveryDate,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      id: json['id'] as String? ?? '',
      tenantId: json['tenant_id'] as String? ?? '',
      receiptNumber: json['receipt_number'] as String? ?? '',
      customerName: json['customer_name'] as String? ?? '',
      customerPhone: json['customer_phone'] as String?,
      customerEmail: json['customer_email'] as String?,
      customerNotes: json['customer_notes'] as String?,
      deviceType: json['device_type'] as String?,
      deviceBrand: json['device_brand'] as String?,
      deviceModel: json['device_model'] as String?,
      deviceImei: json['device_imei'] as String?,
      deviceSerial: json['device_serial'] as String?,
      deviceColor: json['device_color'] as String?,
      devicePassword: json['device_password'] as String?,
      lockType: json['lock_type'] as String?,
      lockPatternImage: json['lock_pattern_image'] as String?,
      conditionNotes: json['condition_notes'] as String?,
      issues: _parseList(json['issues'], ReceiptIssue.fromJson),
      accessories: _parseList(json['accessories'], ReceiptAccessory.fromJson),
      extraDevices: _parseList(json['extra_devices'], ReceiptDevice.fromJson),
      images: _parseStringList(json['images']),
      status: ReceiptStatusX.fromString(json['status'] as String?),
      statusHistory: _parseList(json['status_history'], StatusChange.fromJson),
      priority: ReceiptPriorityX.fromString(json['priority'] as String?),
      estimatedCost: _parseDouble(json['estimated_cost']),
      finalCost: _parseDouble(json['final_cost']),
      partsCost: _parseDouble(json['parts_cost']),
      deposit: _parseDouble(json['deposit']),
      discount: _parseDouble(json['discount']),
      tax: _parseDouble(json['tax']),
      total: _parseDouble(json['total']),
      isCommercial: json['is_commercial'] as bool? ?? false,
      trackingToken: json['tracking_token'] as String?,
      technicianId: json['technician_id'] as String?,
      warrantyDays: (json['warranty_days'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String?,
      internalNotes: json['internal_notes'] as String?,
      expectedDeliveryDate: _parseDate(json['expected_delivery_date']),
      deliveredAt: _parseDate(json['delivered_at']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      createdBy: json['created_by'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'receipt_number': receiptNumber,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'customer_email': customerEmail,
      'customer_notes': customerNotes,
      'device_type': deviceType,
      'device_brand': deviceBrand,
      'device_model': deviceModel,
      'device_imei': deviceImei,
      'device_serial': deviceSerial,
      'device_color': deviceColor,
      'device_password': devicePassword,
      'lock_type': lockType,
      'lock_pattern_image': lockPatternImage,
      'condition_notes': conditionNotes,
      'issues': issues.map((e) => e.toJson()).toList(),
      'accessories': accessories.map((e) => e.toJson()).toList(),
      'extra_devices': extraDevices.map((e) => e.toJson()).toList(),
      'images': images,
      'status': status.name,
      'status_history': statusHistory.map((e) => e.toJson()).toList(),
      'priority': priority.name,
      'estimated_cost': estimatedCost,
      'final_cost': finalCost,
      'parts_cost': partsCost,
      'deposit': deposit,
      'discount': discount,
      'tax': tax,
      'total': total,
      'is_commercial': isCommercial,
      'tracking_token': trackingToken,
      'technician_id': technicianId,
      'warranty_days': warrantyDays,
      'notes': notes,
      'internal_notes': internalNotes,
      'expected_delivery_date': expectedDeliveryDate?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'created_by': createdBy,
    };
  }

  Map<String, dynamic> toInsertJson() {
    final json = toJson();
    json.remove('id');
    json.remove('created_at');
    json.remove('updated_at');
    return json;
  }

  Map<String, dynamic> toMap() => toJson();

  factory Receipt.fromMap(Map<dynamic, dynamic> map) {
    return Receipt.fromJson(Map<String, dynamic>.from(map));
  }

  // ─── Getters ───

  String get deviceFullName {
    final parts = [deviceBrand, deviceModel]
        .where((e) => e != null && e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'جهاز غير محدد';
    return parts.join(' ');
  }

  double get remainingAmount => total - deposit;

  /// صافي المصنعية / الربح بعد خصم تكلفة قطع الغيار
  double get netLaborProfit => total - partsCost;

  double get issuesTotalCost {
    return issues.fold(0.0, (sum, issue) => sum + (issue.cost ?? 0));
  }

  int get issuesCount => issues.length;
  int get accessoriesCount => accessories.length;
  bool get isFinal => status.isFinal;
  bool get isReady => status == ReceiptStatus.ready;

  bool get isDelayed {
    if (expectedDeliveryDate == null) return false;
    if (isFinal) return false;
    return DateTime.now().isAfter(expectedDeliveryDate!);
  }

  bool get isDelivered => status == ReceiptStatus.delivered;

  bool get hasActiveWarranty {
    if (deliveredAt == null || warrantyDays <= 0) return false;
    final warrantyEnd = deliveredAt!.add(Duration(days: warrantyDays));
    return DateTime.now().isBefore(warrantyEnd);
  }

  DateTime? get warrantyEndDate {
    if (deliveredAt == null || warrantyDays <= 0) return null;
    return deliveredAt!.add(Duration(days: warrantyDays));
  }

  int get daysWaiting {
    if (createdAt == null) return 0;
    final end = deliveredAt ?? DateTime.now();
    return end.difference(createdAt!).inDays;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Receipt &&
        other.id == id &&
        other.tenantId == tenantId &&
        other.receiptNumber == receiptNumber &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(id, tenantId, receiptNumber, status);

  @override
  String toString() {
    return 'Receipt($receiptNumber, customer: $customerName, status: ${status.name})';
  }
}