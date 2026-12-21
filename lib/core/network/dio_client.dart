import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../storage/role_storage.dart';

class DioClient {
  late final Dio dio;

  DioClient(RoleStorage roleStorage) {
    dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final role = await roleStorage.getRole();
          if (role != null) {
            options.headers['x-app-role'] = role.headerValue;
          }
          handler.next(options);
        },
      ),
    );
  }
}
