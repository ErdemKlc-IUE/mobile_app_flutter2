import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

class SessionManager {
  static const _keyIsLoggedIn = 'is_logged_in';
  static const _keyModuleType = 'module_type';
  static const _keyCompanyCode = 'company_code';
  static const _keyCardNo = 'card_no';
  static const _keyPersonnelId = 'personnel_id';
  static const _keyPersonnelName = 'personnel_name';
  static const _keyDeviceId = 'device_id';
  static const _keyIsPatron = 'is_patron';
  static const _keyToken = 'auth_token';
  static const _keyMacAddress = 'mac_address';

  static const _channel = MethodChannel('com.pdks.mobile/device');

  late SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  String _companyCode = '';
  String _cardNo = '';
  String _token = '';
  int _personnelId = -1;
  String _personnelName = '';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _migrateSensitivePrefsToSecureStorage();
    await _loadSecureSessionCache();

    final saved = await _secureStorage.read(key: _keyDeviceId);
    if (saved != null && saved.contains('.')) {
      await _prefs.remove(_keyDeviceId);
      await _prefs.remove(_keyMacAddress);
      await _secureStorage.delete(key: _keyDeviceId);
      await _secureStorage.delete(key: _keyMacAddress);
    }
  }

  Future<void> _migrateSensitivePrefsToSecureStorage() async {
    for (final key in [
      _keyCompanyCode,
      _keyCardNo,
      _keyToken,
      _keyPersonnelName,
      _keyDeviceId,
      _keyMacAddress,
    ]) {
      final value = _prefs.getString(key);
      if (value != null && value.isNotEmpty) {
        await _secureStorage.write(key: key, value: value);
        await _prefs.remove(key);
      }
    }

    final personnelId = _prefs.getInt(_keyPersonnelId);
    if (personnelId != null) {
      await _secureStorage.write(
          key: _keyPersonnelId, value: personnelId.toString());
      await _prefs.remove(_keyPersonnelId);
    }
  }

  Future<void> _loadSecureSessionCache() async {
    _companyCode = await _secureStorage.read(key: _keyCompanyCode) ?? '';
    _cardNo = await _secureStorage.read(key: _keyCardNo) ?? '';
    _token = await _secureStorage.read(key: _keyToken) ?? '';
    _personnelName = await _secureStorage.read(key: _keyPersonnelName) ?? '';
    _personnelId =
        int.tryParse(await _secureStorage.read(key: _keyPersonnelId) ?? '') ??
            -1;
  }

  Future<void> _saveSession({
    required String moduleType,
    required bool isPatron,
    required String companyCode,
    required String cardNo,
    required String token,
    required int personnelId,
    required String name,
  }) async {
    _companyCode = companyCode;
    _cardNo = cardNo;
    _token = token;
    _personnelId = personnelId;
    _personnelName = name;

    await _prefs.setBool(_keyIsLoggedIn, true);
    await _prefs.setString(_keyModuleType, moduleType);
    await _prefs.setBool(_keyIsPatron, isPatron);
    await _secureStorage.write(key: _keyCompanyCode, value: companyCode);
    await _secureStorage.write(key: _keyCardNo, value: cardNo);
    await _secureStorage.write(key: _keyToken, value: token);
    await _secureStorage.write(
        key: _keyPersonnelId, value: personnelId.toString());
    await _secureStorage.write(key: _keyPersonnelName, value: name);
    await _secureStorage.write(
        key: _keyMacAddress, value: await getMacAddress());
  }

  Future<void> _clearSession() async {
    _companyCode = '';
    _cardNo = '';
    _token = '';
    _personnelId = -1;
    _personnelName = '';

    await _prefs.remove(_keyIsLoggedIn);
    await _prefs.remove(_keyModuleType);
    await _prefs.remove(_keyIsPatron);

    for (final key in [
      _keyCompanyCode,
      _keyCardNo,
      _keyToken,
      _keyPersonnelId,
      _keyPersonnelName,
    ]) {
      await _secureStorage.delete(key: key);
    }
  }

  Future<String> getDeviceId() async {
    final saved = await _secureStorage.read(key: _keyDeviceId);
    if (saved != null && saved.isNotEmpty) return saved;

    String id;
    if (Platform.isAndroid) {
      try {
        id = await _channel.invokeMethod<String>('getAndroidId') ?? 'unknown';
      } catch (_) {
        id = 'unknown_android';
      }
    } else if (Platform.isIOS) {
      final ios = await DeviceInfoPlugin().iosInfo;
      id = ios.identifierForVendor ?? 'unknown_ios';
    } else {
      id = 'unknown_platform';
    }

    await _secureStorage.write(key: _keyDeviceId, value: id);
    return id;
  }

  Future<String> getDeviceModel() async {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await deviceInfo.androidInfo;
      return '${a.manufacturer} ${a.model}';
    } else if (Platform.isIOS) {
      final i = await deviceInfo.iosInfo;
      return '${i.name} ${i.model}';
    }
    return 'Unknown';
  }

  Future<String> getMacAddress() async {
    final saved = await _secureStorage.read(key: _keyMacAddress);
    if (saved != null && saved.isNotEmpty && !saved.contains('BP')) {
      return saved;
    }
    final devId = await getDeviceId();
    final id = 'AID_$devId';
    await _secureStorage.write(key: _keyMacAddress, value: id);
    return id;
  }

  Future<void> createPatronSession(
    String companyCode,
    String cardNo,
    String token,
    int personnelId,
    String name,
  ) async {
    await _saveSession(
      moduleType: ModuleType.patron,
      isPatron: true,
      companyCode: companyCode,
      cardNo: cardNo,
      token: token,
      personnelId: personnelId,
      name: name,
    );
  }

  bool get isPatronLoggedIn => isLoggedIn && moduleType == ModuleType.patron;

  Future<void> logoutPatron() async {
    if (isPatron) {
      await _clearSession();
    }
  }

  Future<void> createPersonelSession(
    String companyCode,
    String cardNo,
    String token,
    int personnelId,
    String name,
  ) async {
    await getDeviceId();
    await _saveSession(
      moduleType: ModuleType.personel,
      isPatron: false,
      companyCode: companyCode,
      cardNo: cardNo,
      token: token,
      personnelId: personnelId,
      name: name,
    );
  }

  bool get isPersonelLocked => isLoggedIn && moduleType == ModuleType.personel;

  Future<void> logoutPersonel() async {
    await _clearSession();
  }

  bool get isLoggedIn => _prefs.getBool(_keyIsLoggedIn) ?? false;
  bool get isPatron => _prefs.getBool(_keyIsPatron) ?? false;
  String get moduleType => _prefs.getString(_keyModuleType) ?? '';
  String get companyCode => _companyCode;
  String get cardNo => _cardNo;
  String get token => _token;
  int get personnelId => _personnelId;
  String get personnelName => _personnelName;
}
