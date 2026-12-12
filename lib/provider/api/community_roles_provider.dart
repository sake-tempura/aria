import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import 'misskey_provider.dart';

part 'community_roles_provider.g.dart';

@riverpod
FutureOr<List<RolesListResponse>> communityRoles(
  Ref ref,
  Account account,
) async {
  final response = await ref
      .watch(misskeyProvider(account))
      .roles
      .list(const RolesListRequest(communityPublicOnly: true));
  return response.toList();
}

@riverpod
FutureOr<List<RolesListResponse>> assignedCommunityRoles(
  Ref ref,
  Account account,
) async {
  final response = await ref
      .watch(misskeyProvider(account))
      .roles
      .list(const RolesListRequest(assignedOnly: true));
  return response.toList();
}
