class LoginResponseModel {
  final String token;
  final String username;

  const LoginResponseModel({
    required this.token,
    required this.username,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) =>
      LoginResponseModel(
        token: json['token'] as String,
        username: json['username'] as String,
      );
}