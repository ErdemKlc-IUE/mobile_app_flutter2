class CheckInOutResponse {
  final bool success;
  final String? message, action, time;

  CheckInOutResponse(
      {required this.success, this.message, this.action, this.time});

  factory CheckInOutResponse.fromJson(Map<String, dynamic> j) =>
      CheckInOutResponse(
        success: j['success'] ?? false,
        message: j['message']?.toString(),
        action: j['action']?.toString(),
        time: j['time']?.toString(),
      );

  /// Sunucunun `action` alanından yön: 'in' (giriş), 'out' (çıkış) ya da null.
  /// Alanın gerçek değerleri bilinmediği için yaygın yazımlar eşleştirilir.
  String? get direction => directionOf(action);

  static String? directionOf(String? raw) {
    if (raw == null) return null;
    final a = raw.trim().toLowerCase();
    if (a.isEmpty) return null;
    const outs = [
      'out',
      'cikis',
      'çıkış',
      'çikiş',
      'cıkış',
      'exit',
      'checkout',
      'check_out',
      'check-out',
      'leave',
      '2'
    ];
    const ins = [
      'in',
      'giris',
      'giriş',
      'entry',
      'enter',
      'checkin',
      'check_in',
      'check-in',
      'arrive',
      '1'
    ];
    if (outs.contains(a) ||
        a.contains('out') ||
        a.contains('cikis') ||
        a.contains('çıkış')) {
      return 'out';
    }
    if (ins.contains(a) ||
        a.contains('giris') ||
        a.contains('giriş') ||
        a.endsWith('_in') ||
        a.endsWith('-in')) {
      return 'in';
    }
    return null;
  }
}
