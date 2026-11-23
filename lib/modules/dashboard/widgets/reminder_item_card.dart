import 'package:flutter/material.dart';
import '../models/reminder_model.dart';
import '../nearby_locations_page.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/utils/formatters.dart';

class ReminderItemCard extends StatelessWidget {
  final ReminderModel reminder;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMarkDone;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const ReminderItemCard({
    super.key,
    required this.reminder,
    required this.onToggle,
    required this.onMarkDone,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final statusConfig = _getStatusConfig(reminder.status);
    final isTax = reminder.category == 'tax';

    double progress = 0.5;
    if (isTax && reminder.dueDate != null) {
      final days = reminder.remainingDays ?? 0;
      if (days <= 0) {
        progress = 1.0;
      } else if (days > 365) {
        progress = 0.1;
      } else {
        progress = (365 - days) / 365;
      }
    } else if (reminder.targetKm != null && reminder.currentKm != null) {
      const totalInterval = 4000;
      final remaining = reminder.remainingKm ?? 0;
      if (remaining <= 0) {
        progress = 1.0;
      } else {
        progress = ((totalInterval - remaining) / totalInterval).clamp(0.0, 1.0);
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: reminder.isEnabled ? statusConfig.borderColor : Colors.grey.shade300,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: reminder.isEnabled
                ? statusConfig.color.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Opacity(
        opacity: reminder.isEnabled ? 1.0 : 0.6,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Icon + Title + Switch
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusConfig.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isTax ? Icons.assignment_outlined : Icons.build_outlined,
                      color: statusConfig.color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reminder.vehicleName,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: reminder.isEnabled,
                    activeTrackColor: statusConfig.color,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Description / note
              Text(
                reminder.description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 14),

              // Progress & Status Bar (FR-10: includes tiered notification badge)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _getProgressDetailText(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusConfig.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          reminder.tieredNotificationBadge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusConfig.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(statusConfig.color),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),

              if (isTax) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NearbyLocationsPage(initialCategory: 'samsat'),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4338CA),
                      side: const BorderSide(color: Color(0xFFC7D2FE)),
                      backgroundColor: const Color(0xFFEEF2FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.location_on, size: 16, color: Color(0xFF4F46E5)),
                    label: const Text(
                      'Cari Kantor Samsat Terdekat',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              const Divider(height: 1),
              const SizedBox(height: 10),

              // Action buttons footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Hapus Pengingat',
                      icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                      visualDensity: VisualDensity.compact,
                    )
                  else
                    const SizedBox.shrink(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        onPressed: onEdit,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Ubah', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton.icon(
                        onPressed: onMarkDone,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text(
                          'Selesai',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getProgressDetailText() {
    if (reminder.category == 'tax') {
      final days = reminder.remainingDays;
      if (days == null) return 'Jadwal belum ditentukan';
      if (days < 0) return 'Lewat ${days.abs()} hari (${Formatters.date(reminder.dueDate!)})';
      if (days == 0) return 'Jatuh tempo HARI INI!';
      return 'Sisa $days hari lagi (${Formatters.date(reminder.dueDate!)})';
    } else {
      final km = reminder.remainingKm;
      if (km == null) return 'Target KM belum diisi';
      if (km < 0) return 'Lewat ${km.abs()} km (Target: ${reminder.targetKm} km)';
      if (km == 0) return 'Ganti sekarang (Target: ${reminder.targetKm} km)';
      return 'Sisa $km km lagi (Target: ${reminder.targetKm} km)';
    }
  }

  _StatusConfig _getStatusConfig(String status) {
    switch (status) {
      case 'critical':
        return _StatusConfig(
          label: 'Mendesak',
          color: AppColors.error,
          borderColor: AppColors.error.withValues(alpha: 0.4),
        );
      case 'warning':
        return _StatusConfig(
          label: 'Segera',
          color: AppColors.warning,
          borderColor: AppColors.warning.withValues(alpha: 0.4),
        );
      default:
        return _StatusConfig(
          label: 'Aman',
          color: AppColors.success,
          borderColor: AppColors.success.withValues(alpha: 0.4),
        );
    }
  }
}

class _StatusConfig {
  final String label;
  final Color color;
  final Color borderColor;

  _StatusConfig({
    required this.label,
    required this.color,
    required this.borderColor,
  });
}
