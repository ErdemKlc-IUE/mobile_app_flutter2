class CheckInOutRequest {
  final int personnelId;
  final double latitude, longitude;
  final String? qrCode;
  final String type, deviceId;

  /// Sunucu "son kaydınızın ardından onaylayın" (409, requires_confirmation)
  /// dediyse, kullanıcı onayından sonra sunucunun verdiği `last_at` değeri
  /// aynen geri gönderilir.
  final String? confirmedLastAt;

  CheckInOutRequest(
      {required this.personnelId,
      required this.latitude,
      required this.longitude,
      this.qrCode,
      required this.type,
      required this.deviceId,
      this.confirmedLastAt});

  Map<String, dynamic> toJson() => {
        'personnel_id': personnelId,
        'latitude': latitude,
        'longitude': longitude,
        'qr_code': qrCode,
        'type': type,
        'device_id': deviceId,
        // Sunucudaki alan adının JSON yazımı doğrulanamadığı için iki yazım
        // da gönderilir; sunucu tanımadığını yok sayar.
        if (confirmedLastAt != null) 'confirmed_last_at': confirmedLastAt,
        if (confirmedLastAt != null) 'confirmedLastAt': confirmedLastAt,
      };
}
