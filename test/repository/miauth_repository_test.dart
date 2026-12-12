import 'package:aria/repository/miauth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('requests Tempura read scopes required by authenticated endpoints', () {
    final repository = MiAuthRepository(Dio());
    final result = repository.buildMiAuthUrl(Uri.parse('https://misskey.tld'));

    final permissions = result.url.queryParameters['permission']!.split(',');
    expect(
      permissions,
      containsAll([
        'read:notes',
        'read:stats',
        'read:announcements',
        'read:achievements',
        'read:clip',
        'read:federation',
        'read:invite-codes',
        'write:invite-codes',
        'write:community-role',
      ]),
    );
  });
}
