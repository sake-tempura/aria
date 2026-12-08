import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/account.dart';

part 'user_relations_revision_provider.g.dart';

@Riverpod(keepAlive: true)
class UserRelationsRevisionNotifier extends _$UserRelationsRevisionNotifier {
  @override
  int build(Account account) => 0;

  void bump() {
    state++;
  }
}
