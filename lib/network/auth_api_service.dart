import 'api_endpoints.dart';
import 'api_service.dart';

class AuthApiService {
  final ApiService _apiService;

  AuthApiService({required ApiService apiService})
      : _apiService = apiService;

  Future<Map<String, dynamic>> login(String username, String password) {
    return _apiService.post(
      ApiEndpoints.login,
      data: {
        'username': username,
        'password': password,
      },
    );
  }

  // Add more auth endpoints here, e.g:
  // Future<void> logout() => _apiService.post(ApiEndpoints.logout);
}