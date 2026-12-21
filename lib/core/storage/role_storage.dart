import 'package:shared_preferences/shared_preferences.dart';

enum AppRole { cuidadora, abuela }

extension AppRoleHeader on AppRole {
  String get headerValue => this == AppRole.cuidadora ? 'CUIDADORA' : 'ABUELA';
}

class RoleStorage {
  static const _key = 'monitoreo_maty_role';

  Future<AppRole?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    if (value == 'CUIDADORA') return AppRole.cuidadora;
    if (value == 'ABUELA') return AppRole.abuela;
    return null;
  }

  Future<void> saveRole(AppRole role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, role.headerValue);
  }

  Future<void> clearRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
