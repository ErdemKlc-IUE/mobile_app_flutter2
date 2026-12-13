import 'app_config.dart';

/// Yetki kapsamı
enum PolicyScope {
  company('company'),
  department('department'),
  personnel('personnel');

  const PolicyScope(this.apiValue);
  final String apiValue;
}

/// Bir anahtarın etkin değeri ve nereden geldiği
class PolicyValue {
  final bool allowed;

  /// default / company / department / personnel
  final String source;
  const PolicyValue(this.allowed, this.source);
}

/// Şirketin tüm ekran yetkisi kayıtları (GET patron/screen-policy).
/// Yalnız varsayılandan farklı girilmiş değerler bulunur.
class ScreenPolicy {
  final Map<String, bool> company;
  final Map<int, Map<String, bool>> departments;
  final Map<int, Map<String, bool>> personnel;

  const ScreenPolicy({
    this.company = const {},
    this.departments = const {},
    this.personnel = const {},
  });

  factory ScreenPolicy.fromJson(Map<String, dynamic> j) => ScreenPolicy(
        company: _values(j['company']),
        departments: _scoped(j['departments']),
        personnel: _scoped(j['personnel']),
      );

  static Map<String, bool> _values(Object? raw) {
    final out = <String, bool>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is bool && PolicyKeys.all.contains(k.toString())) {
          out[k.toString()] = v;
        }
      });
    }
    return out;
  }

  static Map<int, Map<String, bool>> _scoped(Object? raw) {
    final out = <int, Map<String, bool>>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        final id = int.tryParse(k.toString());
        final values = _values(v);
        if (id != null && values.isNotEmpty) out[id] = values;
      });
    }
    return out;
  }

  /// Bu kapsamda açıkça girilmiş değerler
  Map<String, bool> overrides(PolicyScope scope, int scopeId) {
    switch (scope) {
      case PolicyScope.company:
        return company;
      case PolicyScope.department:
        return departments[scopeId] ?? const {};
      case PolicyScope.personnel:
        return personnel[scopeId] ?? const {};
    }
  }

  /// Bir kapsamın üstünden devralınan değer (o kapsamın kendi kaydı hariç).
  /// Öncelik: kişi > departman > şirket > varsayılan (açık).
  PolicyValue inherited(String key, PolicyScope scope, {int? departmentId}) {
    if (scope == PolicyScope.personnel && departmentId != null) {
      final d = departments[departmentId]?[key];
      if (d != null) return PolicyValue(d, 'department');
    }
    if (scope != PolicyScope.company) {
      final c = company[key];
      if (c != null) return PolicyValue(c, 'company');
    }
    return const PolicyValue(true, 'default');
  }

  /// Kapsamdaki etkin değer: kendi kaydı varsa o, yoksa devralınan.
  PolicyValue resolve(String key, PolicyScope scope, int scopeId,
      {int? departmentId}) {
    final own = overrides(scope, scopeId)[key];
    if (own != null) return PolicyValue(own, scope.apiValue);
    return inherited(key, scope, departmentId: departmentId);
  }
}

/// Bir personelin etkin yetkileri (GET patron/screen-policy/effective).
class EffectivePolicy {
  final Map<String, PolicyValue> values;
  const EffectivePolicy(this.values);

  factory EffectivePolicy.fromJson(Map<String, dynamic> j) {
    final vals = j['values'] ?? j['Values'];
    final srcs = j['sources'] ?? j['Sources'];
    final out = <String, PolicyValue>{};
    if (vals is Map) {
      vals.forEach((k, v) {
        if (v is bool) {
          final s = srcs is Map ? srcs[k]?.toString() : null;
          out[k.toString()] = PolicyValue(v, s ?? 'default');
        }
      });
    }
    return EffectivePolicy(out);
  }

  PolicyValue of(String key) =>
      values[key] ?? const PolicyValue(true, 'default');
}
