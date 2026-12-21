import 'package:dio/dio.dart';
import '../bus/data_bus_service.dart';
import '../config/api_config.dart';
import '../storage/role_storage.dart';

class DioClient {
  late final Dio dio;
  final DataBusService _bus = DataBusService.instance;

  DioClient(RoleStorage roleStorage) {
    dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ));

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final role = await roleStorage.getRole();
          if (role != null) {
            options.headers['x-app-role'] = role.headerValue;
          }
          if (options.method == 'GET' && options.responseType == ResponseType.json) {
            final cached = _bus.get(options.uri.toString());
            if (cached != null) {
              return handler.resolve(Response(requestOptions: options, data: cached, statusCode: 200));
            }
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final method = response.requestOptions.method;
          if (method == 'GET' && response.requestOptions.responseType == ResponseType.json) {
            _bus.set(response.requestOptions.uri.toString(), response.data);
          } else if (method != 'GET') {
            _bus.invalidate();
          }
          handler.next(response);
        },
      ),
    );
  }
}
