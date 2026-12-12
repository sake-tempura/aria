import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import 'misskey_provider.dart';

part 'server_info_provider.g.dart';

@riverpod
FutureOr<ServerInfoResponse> serverInfo(Ref ref, String host) async {
  return await ref.watch(misskeyProvider(Account(host: host))).serverInfo();
}
