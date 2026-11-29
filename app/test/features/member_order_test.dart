import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wuselwall/core/supabase/api_client.dart';
import 'package:wuselwall/features/identity/data/identity_repository.dart';

void main() {
  // The client's `order` sorts descending by default: a bare call showed the family in
  // the reverse of the order a guardian had dragged it into (issue #320).
  test('members are asked for in the household order, ascending', () async {
    final asked = <String?>[];
    final client = MockClient((req) async {
      asked.add(req.url.queryParameters['order']);
      return http.Response(
        jsonEncode(const <Object?>[]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: req,
      );
    });
    final supabase = SupabaseClient(
      'http://localhost:54321',
      'anon-key',
      httpClient: client,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final repository = IdentityRepository(ApiClient(supabase), supabase.auth);
    await repository.members();
    await repository.members(includeInactive: true);
    expect(asked, hasLength(2));
    for (final order in asked) {
      expect(order, startsWith('sort_order.asc'));
      expect(order, contains('display_name.asc'));
    }
  });
}
