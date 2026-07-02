import 'package:flutter_test/flutter_test.dart';

import 'package:online_pdks/models/login_response.dart';

void main() {
  test('LoginResponse parses numeric flags from API responses', () {
    final response = LoginResponse.fromJson({
      'success': true,
      'personnel_id': '42',
      'is_patron': 1,
      'personnel_name': 'Test User',
    });

    expect(response.success, isTrue);
    expect(response.personnelId, 42);
    expect(response.isPatron, isTrue);
    expect(response.personnelName, 'Test User');
  });
}
