import '../../../network/auth_api_service.dart';
import 'models/login_request_model.dart';
import 'models/login_response_model.dart';

class LoginRemoteDataSource {
  final AuthApiService _authApiService;

  LoginRemoteDataSource({required AuthApiService authApiService})
      : _authApiService = authApiService;

  Future<LoginResponseModel> login(LoginRequestModel request) async {
    final json = await _authApiService.login(
      request.username,
      request.password,
    );
    return LoginResponseModel.fromJson(json);
  }
}