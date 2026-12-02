import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/constants/app_strings.dart';
import 'package:online_pdks/constants/app_theme.dart';
import 'package:online_pdks/utils/date_utils.dart';

void main() {
  tearDown(() => AppStrings.isEnglish = false);

  test('dil değişince metinler değişir', () {
    AppStrings.isEnglish = false;
    expect(AppStrings.btnOk, 'Tamam');
    expect(AppStrings.dateLocale, 'tr_TR');
    AppStrings.isEnglish = true;
    expect(AppStrings.btnOk, 'OK');
    expect(AppStrings.dateLocale, 'en_US');
    expect(
        AppStrings.checkinConfirmRecent('08:57', 'in'), contains('check-in'));
  });

  test('süre biçimi dile göre', () {
    AppStrings.isEnglish = false;
    expect(
        PdksDate.duration(const Duration(hours: 3, minutes: 25)), '3 sa 25 dk');
    AppStrings.isEnglish = true;
    expect(PdksDate.duration(const Duration(minutes: 40)), '40 min');
  });

  test('tarih ve saat çözümleme', () {
    expect(PdksDate.parseDay('01.12.2026'), DateTime(2026, 12, 1));
    expect(PdksDate.parseDay('2026-12-01'), DateTime(2026, 12, 1));
    expect(PdksDate.parseMinutes('08:57:12'), 8 * 60 + 57);
    expect(PdksDate.parseHours('7:30'), 7.5);
    expect(PdksDate.parseHours('7,5'), 7.5);
    expect(PdksDate.parseHours('-'), isNull);
  });

  test('tüm tema renkleri iki modda da okunabiliyor (özyineleme yok)', () {
    for (final dark in [false, true]) {
      AppColors.isDark = dark;
      final colors = [
        AppColors.primaryVeryLight,
        AppColors.background,
        AppColors.cardBackground,
        AppColors.surface,
        AppColors.inputFill,
        AppColors.textPrimary,
        AppColors.textSecondary,
        AppColors.textHint,
        AppColors.divider,
      ];
      expect(colors.length, 9);
    }
    AppColors.isDark = false;
  });
}
