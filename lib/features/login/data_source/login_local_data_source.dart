import 'dart:convert';
import 'package:flutter/services.dart';
import 'models/login_request_model.dart';
import 'models/login_response_model.dart';

class LoginLocalDataSource {
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    final jsonString = await rootBundle.loadString('assets/credentials.json');
    final credentials = jsonDecode(jsonString) as Map<String, dynamic>;

    if (request.username == credentials['id'] &&
        request.password == credentials['password']) {
      return LoginResponseModel(
        token: 'local_token_123',
        username: request.username,
      );
    }
    throw Exception('Invalid username or password');
  }
}