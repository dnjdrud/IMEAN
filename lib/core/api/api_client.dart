import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio _dio;

  void initialize() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        // 연결 풀링 설정
        httpClientAdapter: HttpClientAdapter(),
      ),
    );

    // 인터셉터 추가
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // 요청 로깅
          print('🌐 API Request: ${options.method} ${options.path}');
          if (options.data != null) {
            print('📤 Request Data: ${options.data}');
          }
          
          // 토큰 추가
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString(AppConfig.tokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          // 응답 로깅
          print('✅ API Response: ${response.statusCode} ${response.requestOptions.path}');
          if (response.data != null) {
            print('📥 Response Data: ${response.data}');
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          // 에러 로깅
          print('❌ API Error: ${error.response?.statusCode} ${error.requestOptions.path}');
          print('🔍 Error Details: ${error.message}');
          
          // 토큰 만료 시 처리
          if (error.response?.statusCode == 401) {
            print('🔑 Token expired, clearing local storage');
            final prefs = await SharedPreferences.getInstance();
            await prefs.clear();
          }
          
          // 네트워크 에러 처리
          if (error.type == DioExceptionType.connectionTimeout) {
            print('⏰ Connection timeout');
          } else if (error.type == DioExceptionType.receiveTimeout) {
            print('⏰ Receive timeout');
          } else if (error.type == DioExceptionType.connectionError) {
            print('🌐 Connection error');
          }
          
          handler.next(error);
        },
      ),
    );
  }

  Dio get dio => _dio;

  // GET 요청
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters);
    } catch (e) {
      print('❌ GET request failed: $path - $e');
      rethrow;
    }
  }

  // POST 요청
  Future<Response> post(String path, {dynamic data}) async {
    try {
      return await _dio.post(path, data: data);
    } catch (e) {
      print('❌ POST request failed: $path - $e');
      rethrow;
    }
  }

  // PUT 요청
  Future<Response> put(String path, {dynamic data}) async {
    try {
      return await _dio.put(path, data: data);
    } catch (e) {
      print('❌ PUT request failed: $path - $e');
      rethrow;
    }
  }

  // DELETE 요청
  Future<Response> delete(String path) async {
    try {
      return await _dio.delete(path);
    } catch (e) {
      print('❌ DELETE request failed: $path - $e');
      rethrow;
    }
  }

  // 파일 업로드
  Future<Response> uploadFile(String path, String filePath, {String fieldName = 'file'}) async {
    try {
      final formData = FormData.fromMap({
        fieldName: await MultipartFile.fromFile(filePath),
      });
      return await _dio.post(path, data: formData);
    } catch (e) {
      print('❌ File upload failed: $path - $e');
      rethrow;
    }
  }

  // 연결 상태 확인
  Future<bool> checkConnection() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Connection check failed: $e');
      return false;
    }
  }
} 