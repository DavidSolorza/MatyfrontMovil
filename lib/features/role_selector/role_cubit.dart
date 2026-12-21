import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/storage/role_storage.dart';

class RoleCubit extends Cubit<AppRole?> {
  final RoleStorage _storage;

  RoleCubit(this._storage) : super(null);

  Future<void> loadSavedRole() async {
    emit(await _storage.getRole());
  }

  Future<void> selectRole(AppRole role) async {
    await _storage.saveRole(role);
    emit(role);
  }

  Future<void> resetRole() async {
    await _storage.clearRole();
    emit(null);
  }
}
