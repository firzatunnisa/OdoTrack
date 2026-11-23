import 'package:flutter/material.dart';

class ServiceRecord {
  final String id;
  final String vehicleId;
  final String jenisServis;
  final DateTime tanggal;
  final int kilometer;
  final int biaya;
  final String catatan;
  final IconData icon;
  final String? notaImagePath; // FR-07: Lampiran Foto Nota / Bukti Servis

  ServiceRecord({
    required this.id,
    this.vehicleId = '1',
    required this.jenisServis,
    required this.tanggal,
    required this.kilometer,
    required this.biaya,
    this.catatan = '',
    this.icon = Icons.build_outlined,
    this.notaImagePath,
  });

  ServiceRecord copyWith({
    String? id,
    String? vehicleId,
    String? jenisServis,
    DateTime? tanggal,
    int? kilometer,
    int? biaya,
    String? catatan,
    IconData? icon,
    String? notaImagePath,
  }) {
    return ServiceRecord(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      jenisServis: jenisServis ?? this.jenisServis,
      tanggal: tanggal ?? this.tanggal,
      kilometer: kilometer ?? this.kilometer,
      biaya: biaya ?? this.biaya,
      catatan: catatan ?? this.catatan,
      icon: icon ?? this.icon,
      notaImagePath: notaImagePath ?? this.notaImagePath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'jenisServis': jenisServis,
      'tanggal': tanggal.toIso8601String(),
      'kilometer': kilometer,
      'biaya': biaya,
      'catatan': catatan,
      'notaImagePath': notaImagePath,
    };
  }

  factory ServiceRecord.fromMap(Map<String, dynamic> map) {
    return ServiceRecord(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      vehicleId: map['vehicleId']?.toString() ?? map['vehicle_id']?.toString() ?? '1',
      jenisServis: map['jenisServis']?.toString() ?? map['jenis_servis']?.toString() ?? 'Servis Ringan',
      tanggal: map['tanggal'] != null ? DateTime.tryParse(map['tanggal'].toString()) ?? DateTime.now() : DateTime.now(),
      kilometer: int.tryParse(map['kilometer']?.toString() ?? '0') ?? 0,
      biaya: int.tryParse(map['biaya']?.toString() ?? '0') ?? 0,
      catatan: map['catatan']?.toString() ?? '',
      notaImagePath: map['notaImagePath']?.toString() ?? map['nota_image_path']?.toString(),
    );
  }
}
