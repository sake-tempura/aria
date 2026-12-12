import 'dart:async';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../provider/accounts_notifier_provider.dart';
import '../../provider/dio_provider.dart';
import '../../provider/misskey_servers_provider.dart';
import '../../provider/shared_preferences_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/login_device_token.dart';
import '../../util/punycode.dart';
import '../../util/show_toast.dart';
import '../../util/signin_flow.dart';
import '../dialog/captcha_dialog.dart';
import '../dialog/misskey_server_list_dialog.dart';
import '../dialog/text_field_dialog.dart';
import '../widget/image_widget.dart';
import '../widget/misskey_server_autocomplete.dart';
import '../widget/misskey_server_background.dart';

class UnsupportedPasswordSigninFlowException implements Exception {
  const new();

  @override
  String toString() => t.aria.unsupportedPasswordSigninFlow;
}

class const PasswordLoginPage({super.key, final String? query})
    extends HookConsumerWidget {
  Future<void> _login(
    WidgetRef ref,
    String query,
    String username,
    String password,
    String? token,
  ) async {
    final trimmed = query.trim();
    final match = RegExp(
      '^(https?://)?([^/]*)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final scheme = match?[1]?.toLowerCase() ?? 'https://';
    final host = toAscii(match?[2] ?? trimmed).toLowerCase();
    final serverUrl = Uri.parse('$scheme$host');
    final dio = ref.read(dioProvider);
    final metaResponse = await dio.postUri<Map<String, dynamic>>(
      serverUrl.replace(pathSegments: ['api', 'meta']),
      data: {},
    );
    final meta = MetaResponse.fromJson(metaResponse.data ?? const {});
    final trimmedToken = token?.trim();
    final SigninFlowResult? signinResult;
    try {
      signinResult = await authenticateWithSigninFlow(
        dio: dio,
        serverUrl: serverUrl,
        username: username.trim(),
        password: password,
        token: trimmedToken?.isNotEmpty ?? false ? trimmedToken : null,
        meta: meta,
        deviceToken: getLoginDeviceToken(
          ref.read(sharedPreferencesProvider),
          serverUrl,
        ),
        // The account's actual two-factor state is unknown before sign-in.
        // A supplied second-factor code is the only client-side signal that
        // the server will not verify captcha for this password request.
        twoFactorEnabled: trimmedToken?.isNotEmpty ?? false,
        requestEmailCode: () async {
          if (!ref.context.mounted) return null;
          return await showTextFieldDialog(
            ref.context,
            title: Text(t.aria.emailLoginCode),
            decoration: InputDecoration(
              labelText: t.aria.emailLoginCode,
              helperText: t.aria.emailLoginCodeDescription,
            ),
            maxLength: 6,
          );
        },
        requestTotp: () async {
          if (!ref.context.mounted) return null;
          return await showTextFieldDialog(
            ref.context,
            title: Text(t.misskey.useTotp),
            decoration: InputDecoration(
              labelText: '${t.misskey.token} (${t.misskey.x2fa})',
            ),
            maxLength: 32,
          );
        },
        requestCaptcha: (provider, meta) async {
          if (!ref.context.mounted) return null;
          return await showDialog<String>(
            context: ref.context,
            builder: (context) => CaptchaDialog(
              meta: meta,
              provider: provider,
              serverUrl: serverUrl,
            ),
          );
        },
      );
    } on UnsupportedSigninFlowException {
      throw const UnsupportedPasswordSigninFlowException();
    }
    if (signinResult == null) return;
    await saveLoginDeviceToken(
      ref.read(sharedPreferencesProvider),
      serverUrl,
      signinResult.deviceToken,
    );
    final result = await ref
        .read(accountsNotifierProvider.notifier)
        .loginWithToken(serverUrl, signinResult.token);
    showToast(
      context: ref.context.mounted ? ref.context : null,
      message: result.added ? t.aria.accountAdded : t.aria.accessTokenUpdated,
    );
    if (!ref.context.mounted) return;
    ref.context.go('/timelines');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(misskeyServersProvider).value ?? [];
    final queryController = useTextEditingController(text: this.query);
    final query = useState(this.query ?? '');
    final host = query.value
        .trim()
        .replaceFirst(RegExp('https?://'), '')
        .split('/')
        .first;
    final queryFocusNode = useFocusNode();
    final server = servers.firstWhereOrNull((server) => server.url == host);
    final iconUrl = switch (server?.meta) {
      {'iconUrl': final String iconUrl} when iconUrl.isNotEmpty => iconUrl,
      _ when server != null && server.icon =>
        'https://instanceapp.misskey.page/instance-icons/${server.url}.webp',
      _ when server != null => 'https://${server.url}/favicon.ico',
      _ => null,
    };
    final usernameController = useTextEditingController();
    final username = useState('');
    final usernameFocusNode = useFocusNode();
    final passwordController = useTextEditingController();
    final password = useState('');
    final passwordFocusNode = useFocusNode();
    final tokenController = useTextEditingController();
    useEffect(() {
      queryController.addListener(
        () => query.value = queryController.text.replaceFirst(
          RegExp('^https://'),
          '',
        ),
      );
      usernameController.addListener(
        () => username.value = usernameController.text,
      );
      passwordController.addListener(
        () => password.value = passwordController.text,
      );
      return;
    }, []);

    final canLogin =
        query.value.isNotEmpty &&
        username.value.trim().isNotEmpty &&
        password.value.isNotEmpty;

    void login() {
      if (!canLogin) return;
      unawaited(
        futureWithDialog(
          context,
          _login(
            ref,
            queryController.text,
            usernameController.text,
            passwordController.text,
            tokenController.text,
          ),
          overlay: false,
        ),
      );
    }

    return Scaffold(
      body: MisskeyServerBackground(
        controller: queryController,
        child: Column(
          children: [
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
                child: AppBar(
                  title: Text(t.aria.loginWithPassword),
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor
                      .withValues(alpha: 0.5),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: maxContentWidth,
                        child: Card(
                          margin: const EdgeInsets.all(16.0),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Shortcuts(
                              shortcuts: {
                                ...disablingTextShortcuts,
                                submitActivator: VoidCallbackIntent(login),
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Color(0xffdddddd),
                                      shape: BoxShape.circle,
                                    ),
                                    child: iconUrl != null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              50.0,
                                            ),
                                            child: ImageWidget(
                                              url: iconUrl,
                                              width: 50.0,
                                              height: 50.0,
                                            ),
                                          )
                                        : const SizedBox.square(
                                            dimension: 50.0,
                                          ),
                                  ),
                                  const SizedBox(height: 16.0),
                                  Text(
                                    t.aria.passwordLoginDescription,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  const SizedBox(height: 12.0),
                                  MisskeyServerAutocomplete(
                                    controller: queryController,
                                    focusNode: queryFocusNode,
                                    autofocus: this.query?.isEmpty ?? true,
                                    onSubmitted: (_) =>
                                        usernameFocusNode.requestFocus(),
                                  ),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () async {
                                        final host = await showDialog<String>(
                                          context: context,
                                          builder: (context) =>
                                              const MisskeyServerListDialog(),
                                        );
                                        if (host != null) {
                                          queryController.text = host;
                                          if (!context.mounted) return;
                                          usernameFocusNode.requestFocus();
                                        }
                                      },
                                      child: Text(t.aria.findServer),
                                    ),
                                  ),
                                  const SizedBox(height: 8.0),
                                  TextField(
                                    controller: usernameController,
                                    focusNode: usernameFocusNode,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    autofillHints: const [
                                      AutofillHints.username,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: t.misskey.username,
                                      prefixIcon: const Icon(Icons.person),
                                    ),
                                    textInputAction: TextInputAction.next,
                                    onSubmitted: (_) =>
                                        passwordFocusNode.requestFocus(),
                                    onTapOutside: (_) =>
                                        primaryFocus?.unfocus(),
                                  ),
                                  const SizedBox(height: 8.0),
                                  TextField(
                                    controller: passwordController,
                                    focusNode: passwordFocusNode,
                                    obscureText: true,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: t.misskey.password,
                                      prefixIcon: const Icon(Icons.password),
                                    ),
                                    textInputAction: TextInputAction.next,
                                    onSubmitted: (_) => login(),
                                    onTapOutside: (_) =>
                                        primaryFocus?.unfocus(),
                                  ),
                                  const SizedBox(height: 8.0),
                                  TextField(
                                    controller: tokenController,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    autofillHints: const [
                                      AutofillHints.oneTimeCode,
                                    ],
                                    decoration: InputDecoration(
                                      labelText:
                                          t.aria.authenticationCodeOptional,
                                      prefixIcon: const Icon(Icons.pin),
                                    ),
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => login(),
                                    onTapOutside: (_) =>
                                        primaryFocus?.unfocus(),
                                  ),
                                  const SizedBox(height: 16.0),
                                  ElevatedButton.icon(
                                    onPressed: canLogin ? login : null,
                                    icon: const Icon(Icons.login),
                                    label: Text(t.misskey.login),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
