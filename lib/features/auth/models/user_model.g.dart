// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
      id: (json['id'] as num).toInt(),
      email: json['email'] as String,
      nickname: json['nickname'] as String,
      profileImage: json['profileImage'] as String?,
      role: json['role'] as String,
      isEmailVerified: json['isEmailVerified'] as bool? ?? false,
      emailVerifiedAt: json['emailVerifiedAt'] == null
          ? null
          : DateTime.parse(json['emailVerifiedAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
      'id': instance.id,
      'email': instance.email,
      'nickname': instance.nickname,
      'profileImage': instance.profileImage,
      'role': instance.role,
      'isEmailVerified': instance.isEmailVerified,
      'emailVerifiedAt': instance.emailVerifiedAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

LoginRequest _$LoginRequestFromJson(Map<String, dynamic> json) => LoginRequest(
      memberEmail: json['memberEmail'] as String,
      memberPass: json['memberPass'] as String,
    );

Map<String, dynamic> _$LoginRequestToJson(LoginRequest instance) =>
    <String, dynamic>{
      'memberEmail': instance.memberEmail,
      'memberPass': instance.memberPass,
    };

RegisterRequest _$RegisterRequestFromJson(Map<String, dynamic> json) =>
    RegisterRequest(
      memberEmail: json['memberEmail'] as String,
      memberPass: json['memberPass'] as String,
      memberNickName: json['memberNickName'] as String,
      memberPhone: json['memberPhone'] as String?,
    );

Map<String, dynamic> _$RegisterRequestToJson(RegisterRequest instance) =>
    <String, dynamic>{
      'memberEmail': instance.memberEmail,
      'memberPass': instance.memberPass,
      'memberNickName': instance.memberNickName,
      'memberPhone': instance.memberPhone,
    };

AuthResponse _$AuthResponseFromJson(Map<String, dynamic> json) => AuthResponse(
      success: json['success'] as bool,
      message: json['message'] as String,
      data: AuthData.fromJson(json['data'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$AuthResponseToJson(AuthResponse instance) =>
    <String, dynamic>{
      'success': instance.success,
      'message': instance.message,
      'data': instance.data,
    };

AuthData _$AuthDataFromJson(Map<String, dynamic> json) => AuthData(
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      memberInfo: json['memberInfo'] == null
          ? null
          : User.fromJson(json['memberInfo'] as Map<String, dynamic>),
      memberId: (json['memberId'] as num?)?.toInt(),
      memberEmail: json['memberEmail'] as String?,
      memberNickName: json['memberNickName'] as String?,
      isEmailVerified: json['isEmailVerified'] as bool?,
    );

Map<String, dynamic> _$AuthDataToJson(AuthData instance) => <String, dynamic>{
      'accessToken': instance.accessToken,
      'refreshToken': instance.refreshToken,
      'memberInfo': instance.memberInfo,
      'memberId': instance.memberId,
      'memberEmail': instance.memberEmail,
      'memberNickName': instance.memberNickName,
      'isEmailVerified': instance.isEmailVerified,
    };

EmailVerificationRequest _$EmailVerificationRequestFromJson(
        Map<String, dynamic> json) =>
    EmailVerificationRequest(
      email: json['email'] as String,
    );

Map<String, dynamic> _$EmailVerificationRequestToJson(
        EmailVerificationRequest instance) =>
    <String, dynamic>{
      'email': instance.email,
    };

EmailVerificationResponse _$EmailVerificationResponseFromJson(
        Map<String, dynamic> json) =>
    EmailVerificationResponse(
      success: json['success'] as bool,
      message: json['message'] as String,
    );

Map<String, dynamic> _$EmailVerificationResponseToJson(
        EmailVerificationResponse instance) =>
    <String, dynamic>{
      'success': instance.success,
      'message': instance.message,
    };

EmailVerificationStatus _$EmailVerificationStatusFromJson(
        Map<String, dynamic> json) =>
    EmailVerificationStatus(
      success: json['success'] as bool,
      data: EmailVerificationStatusData.fromJson(
          json['data'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$EmailVerificationStatusToJson(
        EmailVerificationStatus instance) =>
    <String, dynamic>{
      'success': instance.success,
      'data': instance.data,
    };

EmailVerificationStatusData _$EmailVerificationStatusDataFromJson(
        Map<String, dynamic> json) =>
    EmailVerificationStatusData(
      memberId: (json['memberId'] as num).toInt(),
      memberEmail: json['memberEmail'] as String,
      memberNickName: json['memberNickName'] as String,
      isEmailVerified: json['isEmailVerified'] as bool,
      emailVerifiedAt: json['emailVerifiedAt'] as String?,
    );

Map<String, dynamic> _$EmailVerificationStatusDataToJson(
        EmailVerificationStatusData instance) =>
    <String, dynamic>{
      'memberId': instance.memberId,
      'memberEmail': instance.memberEmail,
      'memberNickName': instance.memberNickName,
      'isEmailVerified': instance.isEmailVerified,
      'emailVerifiedAt': instance.emailVerifiedAt,
    };
