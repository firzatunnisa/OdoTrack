/// Kumpulan fungsi format tampilan yang dipakai bersama oleh semua modul.
///
/// Sebelumnya fungsi-fungsi ini ditulis ulang di masing-masing halaman
/// (_formatDate, _formatDateDisplay, _formatNumber, _formatThousand,
/// _formatCurrency, _formatKm). Sekarang cukup satu sumber di sini.
class Formatters {
  Formatters._(); // tidak perlu dibuat objeknya, cukup panggil Formatters.xxx()

  static const List<String> _bulanSingkat = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static final RegExp _pemisahRibuan = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');

  /// 12450 -> "12.450"
  static String number(int value) {
    return value.toString().replaceAllMapped(
      _pemisahRibuan,
      (Match m) => '${m[1]}.',
    );
  }

  /// 150000 -> "Rp150.000"
  static String rupiah(int amount) => 'Rp${number(amount)}';

  /// DateTime(2026, 11, 12) -> "12 Nov 2026"
  static String date(DateTime value) {
    return '${value.day} ${_bulanSingkat[value.month - 1]} ${value.year}';
  }

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static const Set<String> _trustedEmailDomains = {
    'gmail.com',
    'googlemail.com',
    'yahoo.com',
    'yahoo.co.id',
    'ymail.com',
    'outlook.com',
    'hotmail.com',
    'live.com',
    'icloud.com',
    'me.com',
    'proton.me',
    'protonmail.com',
  };

  static const List<String> _trustedDomainSuffixes = [
    '.ac.id',
    '.co.id',
    '.or.id',
    '.go.id',
    '.sch.id',
    '.web.id',
    '.edu',
  ];

  /// Validasi email pendaftaran agar menolak format tidak sah dan domain fiktif.
  static String? validateRegistrationEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat email wajib diisi';
    }
    final trimmed = value.trim().toLowerCase();
    if (!_emailRegex.hasMatch(trimmed) || trimmed.contains('..')) {
      return 'Format email tidak valid (contoh: nama@gmail.com)';
    }
    final parts = trimmed.split('@');
    if (parts.length != 2 || parts[0].length < 2) {
      return 'Format email tidak valid (contoh: nama@gmail.com)';
    }
    final domain = parts[1];
    final isTrusted = _trustedEmailDomains.contains(domain) ||
        _trustedDomainSuffixes.any((suffix) => domain.endsWith(suffix));
    if (!isTrusted) {
      return 'Gunakan email valid (misal @gmail.com, @yahoo.com, @icloud.com, atau .ac.id)';
    }
    return null;
  }
}
