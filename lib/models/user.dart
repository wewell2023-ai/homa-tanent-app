import 'package:freezed_annotation/freezed_annotation.dart';

import '../shared/json_helpers.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
abstract class User with _$User {
  const factory User({
    @JsonKey(fromJson: jsonString) required String id,
    required String name,
    required String email,
    String? phone,
    @JsonKey(name: 'email_verified_at') String? emailVerifiedAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}
