import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/constants/api_config.dart';

// API_BASE_URL verilmeden çalışan testlerde canlı sunucu kullanılmalı.
// Test sunucusu ile: flutter test --dart-define=API_BASE_URL=https://x.example/mobile/api
void main() {
  const override = String.fromEnvironment('API_BASE_URL');

  test('adres her zaman / ile biter', () {
    expect(ApiConfig.baseUrl.endsWith('/'), isTrue);
  });

  test('API_BASE_URL yoksa canlı sunucu', () {
    if (override.isNotEmpty) return;
    expect(ApiConfig.baseUrl, ApiConfig.productionBaseUrl);
    expect(ApiConfig.isTestServer, isFalse);
  }, skip: override.isNotEmpty);

  test('API_BASE_URL verilirse o adres ve test şeridi', () {
    expect(ApiConfig.isTestServer, isTrue);
    expect(ApiConfig.baseUrl.startsWith(override.trim()), isTrue);
  }, skip: override.isEmpty);
}
