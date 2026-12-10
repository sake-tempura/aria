import 'dart:async';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_html/flutter_html.dart';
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
import '../../util/future_with_dialog.dart';
import '../../util/launch_url.dart';
import '../../util/punycode.dart';
import '../../util/show_toast.dart';
import '../../util/signup_flow.dart';
import '../dialog/captcha_dialog.dart';
import '../dialog/message_dialog.dart';
import '../dialog/misskey_server_list_dialog.dart';
import '../widget/image_widget.dart';
import '../widget/misskey_server_autocomplete.dart';
import '../widget/misskey_server_background.dart';

Uri? parseSignupServerUrl(String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final match = RegExp(
    '^(https?://)?([^/]*)',
    caseSensitive: false,
  ).firstMatch(trimmed);
  final scheme = match?[1]?.toLowerCase() ?? 'https://';
  final host = toAscii(match?[2] ?? trimmed).toLowerCase();
  if (host.isEmpty) {
    return null;
  }
  return Uri.tryParse('$scheme$host');
}

Future<MetaResponse?> _fetchSignupMeta(WidgetRef ref, Uri? serverUrl) async {
  if (serverUrl == null) {
    return null;
  }
  try {
    final response = await ref.read(dioProvider).postUri<Map<String, dynamic>>(
          serverUrl.replace(pathSegments: ['api', 'meta']),
          data: {},
        );
    return MetaResponse.fromJson(response.data ?? const {});
  } catch (_) {
    return null;
  }
}

class const SignupPage({super.key, final String? query})
    extends HookConsumerWidget {
  Future<void> _signup(
    WidgetRef ref, {
    required String query,
    required String username,
    required String password,
    required String invitationCode,
    required String emailAddress,
    required String reason,
  }) async {
    final serverUrl = parseSignupServerUrl(query);
    if (serverUrl == null) {
      throw SignupFailedException(t.aria.signupFailed);
    }
    final dio = ref.read(dioProvider);
    final metaResponse = await dio.postUri<Map<String, dynamic>>(
      serverUrl.replace(pathSegments: ['api', 'meta']),
      data: {},
    );
    final meta = MetaResponse.fromJson(metaResponse.data ?? const {});
    final result = await signupWithPassword(
      dio: dio,
      serverUrl: serverUrl,
      meta: meta,
      username: username,
      password: password,
      invitationCode: invitationCode,
      emailAddress: emailAddress,
      reason: reason,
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

    if (!ref.context.mounted) return;
    switch (result.type) {
      case SignupResultType.cancelled:
        return;
      case SignupResultType.immediate:
        final token = result.token;
        if (token == null) {
          throw SignupFailedException(t.aria.signupFailed);
        }
        final loginResult = await ref
            .read(accountsNotifierProvider.notifier)
            .loginWithToken(serverUrl, token);
        showToast(
          context: ref.context.mounted ? ref.context : null,
          message: loginResult.added
              ? t.aria.accountAdded
              : t.aria.accessTokenUpdated,
        );
        if (!ref.context.mounted) return;
        ref.context.go('/timelines');
      case SignupResultType.emailVerificationPending:
        await showMessageDialog(
          ref.context,
          t.aria.signupPendingEmail(email: emailAddress.trim()),
          icon: const Icon(Icons.mark_email_read_outlined),
        );
        if (ref.context.mounted) ref.context.pop();
      case SignupResultType.approvalPending:
        await showMessageDialog(
          ref.context,
          t.aria.signupPendingApproval,
          icon: const Icon(Icons.hourglass_top),
        );
        if (ref.context.mounted) ref.context.pop();
      case SignupResultType.approvalAndEmailPending:
        await showMessageDialog(
          ref.context,
          t.aria.signupPendingEmailAndApproval(email: emailAddress.trim()),
          icon: const Icon(Icons.mark_email_read_outlined),
        );
        if (ref.context.mounted) ref.context.pop();
    }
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
    final server = servers.firstWhereOrNull((server) => server.url == host);
    final iconUrl = switch (server?.meta) {
      {'iconUrl': final String iconUrl} when iconUrl.isNotEmpty => iconUrl,
      _ when server != null && server.icon =>
        'https://instanceapp.misskey.page/instance-icons/${server.url}.webp',
      _ when server != null => 'https://${server.url}/favicon.ico',
      _ => null,
    };
    final debouncedQuery =
        useDebounced(query.value, const Duration(milliseconds: 500)) ?? '';
    final metaFuture = useMemoized(
      () => _fetchSignupMeta(ref, parseSignupServerUrl(debouncedQuery)),
      [debouncedQuery],
    );
    final metaSnapshot = useFuture(metaFuture);
    final meta = metaSnapshot.data;

    final invitationController = useTextEditingController();
    final usernameController = useTextEditingController();
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final retypeController = useTextEditingController();
    final reasonController = useTextEditingController();
    final username = useState('');
    final email = useState('');
    final password = useState('');
    final retype = useState('');
    final reason = useState('');
    final agreeServerRules = useState(false);
    final agreeTos = useState(false);
    final agreeNotes = useState(false);

    final queryFocusNode = useFocusNode();
    final usernameFocusNode = useFocusNode();
    final passwordFocusNode = useFocusNode();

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
      emailController.addListener(() => email.value = emailController.text);
      passwordController.addListener(
        () => password.value = passwordController.text,
      );
      retypeController.addListener(() => retype.value = retypeController.text);
      reasonController.addListener(() => reason.value = reasonController.text);
      return;
    }, []);

    final usernameError = validateSignupUsername(username.value.trim());
    final strength = signupPasswordStrength(password.value);
    final passwordStrengthText = switch (strength) {
      > 0.7 => t.misskey.strongPassword,
      > 0.3 => t.misskey.normalPassword,
      _ => t.misskey.weakPassword,
    };
    final requiresEmail = meta?.emailRequiredForSignup ?? false;
    final requiresApproval = meta?.approvalRequiredForSignup ?? false;
    final hasServerRules = meta?.serverRules.isNotEmpty ?? false;
    final hasTos = meta?.tosUrl != null || meta?.privacyPolicyUrl != null;
    final rulesAgreed =
        (!hasServerRules || agreeServerRules.value) &&
        (!hasTos || agreeTos.value) &&
        agreeNotes.value;
    final passwordsMatch =
        retype.value.isNotEmpty && retype.value == password.value;
    final canSignup =
        query.value.isNotEmpty &&
        username.value.trim().isNotEmpty &&
        usernameError == null &&
        strength > 0.3 &&
        passwordsMatch &&
        (!requiresEmail || email.value.trim().isNotEmpty) &&
        (!requiresApproval ||
            (reason.value.trim().isNotEmpty && reason.value.length <= 1000)) &&
        rulesAgreed;

    void signup() {
      if (!canSignup) return;
      unawaited(
        futureWithDialog(
          context,
          _signup(
            ref,
            query: queryController.text,
            username: usernameController.text,
            password: passwordController.text,
            invitationCode: invitationController.text,
            emailAddress: emailController.text,
            reason: reasonController.text,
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
                  title: Text(t.misskey.signup),
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor
                      .withValues(alpha: 0.5),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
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
                            submitActivator: VoidCallbackIntent(signup),
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    color: Color(0xffdddddd),
                                    shape: BoxShape.circle,
                                  ),
                                  child: iconUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(50.0),
                                          child: ImageWidget(
                                            url: iconUrl,
                                            width: 50.0,
                                            height: 50.0,
                                          ),
                                        )
                                      : const SizedBox.square(dimension: 50.0),
                                ),
                              ),
                              const SizedBox(height: 16.0),
                              Text(
                                t.aria.signupDescription,
                                style: Theme.of(context).textTheme.bodySmall,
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
                              if (metaSnapshot.connectionState ==
                                  ConnectionState.waiting)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8.0),
                                  child: Center(
                                    child: SizedBox.square(
                                      dimension: 20.0,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                      ),
                                    ),
                                  ),
                                ),
                              if (meta?.disableRegistration ?? false)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Text(
                                    t.misskey.invitationRequiredToRegister,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                  ),
                                ),
                              if (meta?.federation case MetaFederation.specified)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Text(t.misskey.federationSpecified),
                                )
                              else if (meta?.federation case MetaFederation.none)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Text(t.misskey.federationDisabled),
                                ),
                              TextField(
                                controller: invitationController,
                                autocorrect: false,
                                enableSuggestions: false,
                                decoration: InputDecoration(
                                  labelText:
                                      '${t.misskey.invitationCode} (${t.misskey.optional})',
                                  prefixIcon: const Icon(Icons.key),
                                ),
                                textInputAction: TextInputAction.next,
                                onTapOutside: (_) => primaryFocus?.unfocus(),
                              ),
                              const SizedBox(height: 8.0),
                              TextField(
                                controller: usernameController,
                                focusNode: usernameFocusNode,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [AutofillHints.username],
                                decoration: InputDecoration(
                                  labelText: t.misskey.username,
                                  prefixIcon: const Icon(Icons.person),
                                  helperText:
                                      '${t.misskey.usernameInfo}\n${t.misskey.cannotBeChangedLater}',
                                  errorText: usernameError,
                                ),
                                textInputAction: TextInputAction.next,
                                onSubmitted: (_) =>
                                    passwordFocusNode.requestFocus(),
                                onTapOutside: (_) => primaryFocus?.unfocus(),
                              ),
                              if (requiresEmail) ...[
                                const SizedBox(height: 8.0),
                                TextField(
                                  controller: emailController,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: InputDecoration(
                                    labelText: t.misskey.emailAddress,
                                    helperText:
                                        t.misskey.signup_.emailAddressInfo,
                                    prefixIcon: const Icon(Icons.mail),
                                  ),
                                  textInputAction: TextInputAction.next,
                                  onTapOutside: (_) => primaryFocus?.unfocus(),
                                ),
                              ],
                              const SizedBox(height: 8.0),
                              TextField(
                                controller: passwordController,
                                focusNode: passwordFocusNode,
                                obscureText: true,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                decoration: InputDecoration(
                                  labelText: t.misskey.password,
                                  prefixIcon: const Icon(Icons.password),
                                  helperText: password.value.isEmpty
                                      ? null
                                      : passwordStrengthText,
                                ),
                                textInputAction: TextInputAction.next,
                                onTapOutside: (_) => primaryFocus?.unfocus(),
                              ),
                              const SizedBox(height: 8.0),
                              TextField(
                                controller: retypeController,
                                obscureText: true,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                decoration: InputDecoration(
                                  labelText:
                                      '${t.misskey.password} (${t.misskey.retype})',
                                  prefixIcon: const Icon(Icons.password),
                                  errorText:
                                      retype.value.isEmpty || passwordsMatch
                                      ? null
                                      : t.misskey.passwordNotMatched,
                                ),
                                textInputAction: TextInputAction.next,
                                onTapOutside: (_) => primaryFocus?.unfocus(),
                              ),
                              if (requiresApproval) ...[
                                const SizedBox(height: 8.0),
                                TextField(
                                  controller: reasonController,
                                  minLines: 3,
                                  maxLines: 5,
                                  maxLength: 1000,
                                  decoration: InputDecoration(
                                    labelText: t.aria.registerReason,
                                    helperText:
                                        t.aria.registerReasonDescription,
                                    prefixIcon: const Icon(Icons.edit_note),
                                  ),
                                  onTapOutside: (_) => primaryFocus?.unfocus(),
                                ),
                              ],
                              const SizedBox(height: 16.0),
                              Text(
                                t.misskey.pleaseConfirmBelowBeforeSignup,
                                textAlign: TextAlign.center,
                              ),
                              Text(
                                t.misskey.beSureToReadThisAsItIsImportant,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (hasServerRules) ...[
                                const SizedBox(height: 8.0),
                                ExpansionTile(
                                  initiallyExpanded: true,
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(t.misskey.serverRules),
                                  children: [
                                    ...meta!.serverRules.mapIndexed(
                                      (index, rule) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8.0,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('${index + 1}.'),
                                            const SizedBox(width: 8.0),
                                            Expanded(
                                              child: Html(
                                                data: rule,
                                                onLinkTap: (url, _, _) =>
                                                    url != null
                                                    ? unawaited(
                                                        launchUrl(
                                                          ref,
                                                          Uri.parse(url),
                                                        ),
                                                      )
                                                    : null,
                                                style: {
                                                  'body': Style(
                                                    margin: Margins.all(0),
                                                  ),
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(t.misskey.agree),
                                      value: agreeServerRules.value,
                                      onChanged: (value) =>
                                          agreeServerRules.value =
                                              value ?? false,
                                    ),
                                  ],
                                ),
                              ],
                              if (hasTos) ...[
                                const SizedBox(height: 8.0),
                                ExpansionTile(
                                  initiallyExpanded: true,
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(
                                    meta?.tosUrl != null &&
                                            meta?.privacyPolicyUrl != null
                                        ? t.misskey.tosAndPrivacyPolicy
                                        : meta?.tosUrl != null
                                        ? t.misskey.termsOfService
                                        : t.misskey.privacyPolicy,
                                  ),
                                  children: [
                                    if (meta?.tosUrl case final tosUrl?
                                        when tosUrl.hasAuthority)
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: TextButton.icon(
                                          onPressed: () => unawaited(
                                            launchUrl(ref, tosUrl),
                                          ),
                                          icon: const Icon(Icons.open_in_new),
                                          label: Text(
                                            t.misskey.termsOfService,
                                          ),
                                        ),
                                      ),
                                    if (meta?.privacyPolicyUrl
                                        case final privacyPolicyUrl?
                                        when privacyPolicyUrl.hasAuthority)
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: TextButton.icon(
                                          onPressed: () => unawaited(
                                            launchUrl(ref, privacyPolicyUrl),
                                          ),
                                          icon: const Icon(Icons.open_in_new),
                                          label: Text(
                                            t.misskey.privacyPolicy,
                                          ),
                                        ),
                                      ),
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(t.misskey.agree),
                                      value: agreeTos.value,
                                      onChanged: (value) =>
                                          agreeTos.value = value ?? false,
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 8.0),
                              ExpansionTile(
                                initiallyExpanded: true,
                                tilePadding: EdgeInsets.zero,
                                title: Text(
                                  t.misskey.basicNotesBeforeCreateAccount,
                                ),
                                children: [
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: TextButton.icon(
                                      onPressed: () => unawaited(
                                        launchUrl(
                                          ref,
                                          Uri.parse(
                                            'https://misskey-hub.net/docs/for-users/onboarding/warning/',
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.open_in_new),
                                      label: Text(
                                        t.misskey.basicNotesBeforeCreateAccount,
                                      ),
                                    ),
                                  ),
                                  CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(t.misskey.agree),
                                    value: agreeNotes.value,
                                    onChanged: (value) =>
                                        agreeNotes.value = value ?? false,
                                  ),
                                ],
                              ),
                              if (!rulesAgreed)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    t.misskey.pleaseAgreeAllToContinue,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              const SizedBox(height: 16.0),
                              Center(
                                child: ElevatedButton.icon(
                                  onPressed: canSignup ? signup : null,
                                  icon: const Icon(Icons.person_add),
                                  label: Text(t.misskey.signup),
                                ),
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
          ],
        ),
      ),
    );
  }
}
