// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_User _$UserFromJson(Map<String, dynamic> json) => _User(
  id: jsonString(json['id']),
  name: json['name'] as String,
  email: json['email'] as String,
  phone: json['phone'] as String?,
  emailVerifiedAt: json['email_verified_at'] as String?,
);

Map<String, dynamic> _$UserToJson(_User instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'email': instance.email,
  'phone': instance.phone,
  'email_verified_at': instance.emailVerifiedAt,
};
