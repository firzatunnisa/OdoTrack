class Vehicle {
  final String id;
  final String name; // Brand / Merk, e.g. 'Honda Scoopy'
  final String type; // e.g. 'Scoopy', 'Matic', 'Sport'
  final int year; // e.g. 2021
  final String plate; // e.g. 'BA 4321 KZ'
  final int odometer; // in km
  final bool isActive; // manual active switch
  final String? customStatusMessage;
  final DateTime? lastServiceDate;
  final DateTime lastUpdatedDate;
  final String? imagePath; // photo path / preset identifier

  Vehicle({
    required this.id,
    required this.name,
    required this.type,
    required this.year,
    required this.plate,
    required this.odometer,
    this.isActive = true,
    this.customStatusMessage,
    this.lastServiceDate,
    DateTime? lastUpdatedDate,
    this.imagePath,
  }) : lastUpdatedDate = lastUpdatedDate ?? DateTime.now();

  /// Automatic inactivity check: > 60 days without odometer/service update (FR-04)
  bool get isInactiveAuto {
    final diff = DateTime.now().difference(lastUpdatedDate).inDays;
    return diff >= 60;
  }

  /// Combined status message
  String get statusMessage {
    if (customStatusMessage != null && customStatusMessage!.isNotEmpty) {
      return customStatusMessage!;
    }
    if (isInactiveAuto) {
      return 'Tidak aktif (> 60 hari tidak ada pembaruan)';
    }
    if (!isActive) {
      return 'Nonaktif';
    }
    return 'Aktif';
  }

  Vehicle copyWith({
    String? id,
    String? name,
    String? type,
    int? year,
    String? plate,
    int? odometer,
    bool? isActive,
    String? customStatusMessage,
    DateTime? lastServiceDate,
    DateTime? lastUpdatedDate,
    String? imagePath,
  }) {
    return Vehicle(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      year: year ?? this.year,
      plate: plate ?? this.plate,
      odometer: odometer ?? this.odometer,
      isActive: isActive ?? this.isActive,
      customStatusMessage: customStatusMessage ?? this.customStatusMessage,
      lastServiceDate: lastServiceDate ?? this.lastServiceDate,
      lastUpdatedDate: lastUpdatedDate ?? this.lastUpdatedDate,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'year': year.toString(),
      'plate': plate,
      'odometer': odometer.toString(),
      'isActive': isActive && !isInactiveAuto,
      'statusMessage': statusMessage,
      'lastService': lastServiceDate != null
          ? '${lastServiceDate!.day}/${lastServiceDate!.month}/${lastServiceDate!.year}'
          : 'Belum pernah servis',
      'imagePath': imagePath,
    };
  }

  factory Vehicle.fromMap(Map<String, dynamic> map) {
    final odo = int.tryParse(map['odometer']?.toString() ?? '0') ?? 0;
    final y = int.tryParse(map['year']?.toString() ?? '2021') ?? 2021;
    return Vehicle(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: map['name']?.toString() ?? 'Sepeda Motor',
      type: map['type']?.toString() ?? 'Matic',
      year: y,
      plate: map['plate']?.toString() ?? '',
      odometer: odo,
      isActive: map['isActive'] == true,
      customStatusMessage: map['statusMessage']?.toString(),
      imagePath: map['imagePath']?.toString(),
    );
  }
}
