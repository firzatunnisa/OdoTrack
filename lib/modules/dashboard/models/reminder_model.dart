class ReminderModel {
  final String id;
  final String vehicleId;
  final String title;
  final String category; // 'service' | 'tax'
  final String vehicleName;
  final int? targetKm;
  final int? currentKm;
  final DateTime? dueDate;
  final String status; // 'critical', 'warning', 'safe'
  final String description;
  final bool isEnabled;

  const ReminderModel({
    required this.id,
    this.vehicleId = '1',
    required this.title,
    required this.category,
    required this.vehicleName,
    this.targetKm,
    this.currentKm,
    this.dueDate,
    required this.status,
    required this.description,
    this.isEnabled = true,
  });

  ReminderModel copyWith({
    String? id,
    String? vehicleId,
    String? title,
    String? category,
    String? vehicleName,
    int? targetKm,
    int? currentKm,
    DateTime? dueDate,
    String? status,
    String? description,
    bool? isEnabled,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      title: title ?? this.title,
      category: category ?? this.category,
      vehicleName: vehicleName ?? this.vehicleName,
      targetKm: targetKm ?? this.targetKm,
      currentKm: currentKm ?? this.currentKm,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      description: description ?? this.description,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'title': title,
      'category': category,
      'vehicleName': vehicleName,
      'targetKm': targetKm,
      'currentKm': currentKm,
      'dueDate': dueDate?.toIso8601String(),
      'status': status,
      'description': description,
      'isEnabled': isEnabled,
    };
  }

  factory ReminderModel.fromMap(Map<String, dynamic> map) {
    return ReminderModel(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      vehicleId: map['vehicleId']?.toString() ?? map['vehicle_id']?.toString() ?? '1',
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'service',
      vehicleName: map['vehicleName']?.toString() ?? map['vehicle_name']?.toString() ?? 'Sepeda Motor',
      targetKm: map['targetKm'] != null ? int.tryParse(map['targetKm'].toString()) : (map['target_km'] != null ? int.tryParse(map['target_km'].toString()) : null),
      currentKm: map['currentKm'] != null ? int.tryParse(map['currentKm'].toString()) : (map['current_km'] != null ? int.tryParse(map['current_km'].toString()) : null),
      dueDate: map['dueDate'] != null ? DateTime.tryParse(map['dueDate'].toString()) : (map['due_date'] != null ? DateTime.tryParse(map['due_date'].toString()) : null),
      status: map['status']?.toString() ?? 'safe',
      description: map['description']?.toString() ?? '',
      isEnabled: map['isEnabled'] != false && map['is_enabled'] != false,
    );
  }

  int? get remainingKm {
    if (targetKm != null && currentKm != null) {
      return targetKm! - currentKm!;
    }
    return null;
  }

  int? get remainingDays {
    if (dueDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
      return due.difference(today).inDays;
    }
    return null;
  }

  /// FR-10: Tiered notification badge ('H-1', 'H-7', 'H-30', etc.)
  String get tieredNotificationBadge {
    if (category == 'tax' && dueDate != null) {
      final days = remainingDays ?? 0;
      if (days < 0) return 'Terlewat (${days.abs()} hari)';
      if (days == 0) return 'H-0 Hari Ini!';
      if (days <= 1) return 'H-1 Besok!';
      if (days <= 7) return 'H-7 Mendekati';
      if (days <= 30) return 'H-30 Peringatan';
      return '$days hari lagi';
    } else if (remainingKm != null) {
      final km = remainingKm!;
      if (km <= 0) return 'Odometer Terlampaui!';
      if (km <= 200) return 'Segera (sisa $km km)';
      if (km <= 1000) return 'Mendekati ($km km)';
      return '$km km lagi';
    }
    return 'Terjadwal';
  }
}

class VehicleSummary {
  final String id;
  final String name;
  final String plateNumber;
  final int currentKm;
  final String type;
  final String lastServiceDate;

  const VehicleSummary({
    required this.id,
    required this.name,
    required this.plateNumber,
    required this.currentKm,
    required this.type,
    required this.lastServiceDate,
  });
}
