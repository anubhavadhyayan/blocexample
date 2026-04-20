import '../data_source/login_local_data_source.dart';
import '../data_source/models/login_request_model.dart';
import 'login_repository.dart';

class LoginRepositoryImpl implements LoginRepository {
  final LoginLocalDataSource _dataSource;

  LoginRepositoryImpl({required LoginLocalDataSource dataSource})
      : _dataSource = dataSource;

  @override
  Future<String> login(String username, String password) async {
    final request = LoginRequestModel(
      username: username,
      password: password,
    );
    final response = await _dataSource.login(request);
    return response.username;
  }
}