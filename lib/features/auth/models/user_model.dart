import 'package:json_annotation/json_annotation.dart';

part 'user_model.g.dart';

@JsonSerializable()
class User {
  final int id;
  final String email;
  final String nickname;
  final String? profileImage;
  final String role;
  final bool isEmailVerified;
  final DateTime? emailVerifiedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    required this.id,
    required this.email,
    required this.nickname,
    this.profileImage,
    required this.role,
    this.isEmailVerified = false,
    this.emailVerifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);
}

@JsonSerializable()
class LoginRequest {
  final String memberEmail;
  final String memberPass;

  const LoginRequest({
    required this.memberEmail,
    required this.memberPass,
  });

  factory LoginRequest.fromJson(Map<String, dynamic> json) => _$LoginRequestFromJson(json);
  Map<String, dynamic> toJson() => _$LoginRequestToJson(this);
}

@JsonSerializable()
class RegisterRequest {
  final String memberEmail;
  final String memberPass;
  final String memberNickName;
  final String? memberPhone;

  const RegisterRequest({
    required this.memberEmail,
    required this.memberPass,
    required this.memberNickName,
    this.memberPhone,
  });

  factory RegisterRequest.fromJson(Map<String, dynamic> json) => _$RegisterRequestFromJson(json);
  Map<String, dynamic> toJson() => _$RegisterRequestToJson(this);
}

@JsonSerializable()
class AuthResponse {
  final bool success;
  final String message;
  final AuthData data;

  const AuthResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => _$AuthResponseFromJson(json);
  Map<String, dynamic> toJson() => _$AuthResponseToJson(this);
}

@JsonSerializable()
class AuthData {
  final String? accessToken;
  final String? refreshToken;
  final User? memberInfo;
  final int? memberId;
  final String? memberEmail;
  final String? memberNickName;
  final bool? isEmailVerified;

  const AuthData({
    this.accessToken,
    this.refreshToken,
    this.memberInfo,
    this.memberId,
    this.memberEmail,
    this.memberNickName,
    this.isEmailVerified,
  });

  factory AuthData.fromJson(Map<String, dynamic> json) => _$AuthDataFromJson(json);
  Map<String, dynamic> toJson() => _$AuthDataToJson(this);
}

@JsonSerializable()
class EmailVerificationRequest {
  final String email;

  const EmailVerificationRequest({
    required this.email,
  });

  factory EmailVerificationRequest.fromJson(Map<String, dynamic> json) => _$EmailVerificationRequestFromJson(json);
  Map<String, dynamic> toJson() => _$EmailVerificationRequestToJson(this);
}

@JsonSerializable()
class EmailVerificationResponse {
  final bool success;
  final String message;

  const EmailVerificationResponse({
    required this.success,
    required this.message,
  });

  factory EmailVerificationResponse.fromJson(Map<String, dynamic> json) => _$EmailVerificationResponseFromJson(json);
  Map<String, dynamic> toJson() => _$EmailVerificationResponseToJson(this);
}

@JsonSerializable()
class EmailVerificationStatus {
  final bool success;
  final EmailVerificationStatusData data;

  const EmailVerificationStatus({
    required this.success,
    required this.data,
  });

  factory EmailVerificationStatus.fromJson(Map<String, dynamic> json) => _$EmailVerificationStatusFromJson(json);
  Map<String, dynamic> toJson() => _$EmailVerificationStatusToJson(this);
}

@JsonSerializable()
class EmailVerificationStatusData {
  final int memberId;
  final String memberEmail;
  final String memberNickName;
  final bool isEmailVerified;
  final String? emailVerifiedAt;

  const EmailVerificationStatusData({
    required this.memberId,
    required this.memberEmail,
    required this.memberNickName,
    required this.isEmailVerified,
    this.emailVerifiedAt,
  });

  factory EmailVerificationStatusData.fromJson(Map<String, dynamic> json) => _$EmailVerificationStatusDataFromJson(json);
  Map<String, dynamic> toJson() => _$EmailVerificationStatusDataToJson(this);
} 