import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/utils/unit_invite_link_parser.dart';

void main() {
  final token = 'a' * 64;

  test('parses canonical join unit path', () {
    final parsed = parseUnitInviteTokenFromUri(
      Uri.parse('https://myhoma.ca/join/unit/$token'),
    );

    expect(parsed, token);
    expect(
      isConfiguredInviteUri(
        Uri.parse('https://myhoma.ca/join/unit/$token'),
      ),
      isTrue,
    );
  });

  test('parses legacy accept invite query parameter', () {
    final parsed = parseUnitInviteTokenFromUri(
      Uri.parse('https://myhoma.ca/units/accept-invite?token=$token'),
    );

    expect(parsed, token);
  });

  test('rejects an invite from an unconfigured host', () {
    expect(
      isConfiguredInviteUri(
        Uri.parse('https://management-api.myhoma.ca/join/unit/$token'),
      ),
      isFalse,
    );
    expect(
      isConfiguredInviteUri(
        Uri.parse('http://35.230.71.5/join/unit/$token'),
      ),
      isFalse,
    );
  });

  test('rejects invalid token length', () {
    final parsed = parseUnitInviteTokenFromUri(
      Uri.parse('https://invite.example.com/join/unit/short'),
    );

    expect(parsed, isNull);
  });
}
