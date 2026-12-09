import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/meta_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../util/captcha.dart';
import '../../util/contact_form.dart';
import '../../util/future_with_dialog.dart';
import '../widget/captcha_widget.dart';

class const ContactFormPage({super.key, required final Account account})
    extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = ref.watch(metaNotifierProvider(account.host)).value;
    final subjectController = useTextEditingController();
    final contentController = useTextEditingController();
    final emailController = useTextEditingController();
    final misskeyController = useTextEditingController(
      text: account.username != null
          ? '@${account.username}@${account.host}'
          : '',
    );
    final nameController = useTextEditingController();
    final replyMethod = useState(ContactFormReplyMethod.misskey);
    final category = useState<String?>(null);
    final categories = enabledContactFormCategories(
      meta?.contactFormCategories ?? const <MetaContactFormCategory>[],
    );
    final captchaProvider = meta == null
        ? null
        : contactFormCaptchaProvider(meta);
    final captchaToken = useState<String?>(null);
    final captchaResetKey = useState(0);
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));

    useEffect(() {
      category.value ??= defaultContactFormCategory(categories);
      return;
    }, [categories.length]);
    useListenable(
      useMemoized(
        () => Listenable.merge([
          subjectController,
          contentController,
          emailController,
          misskeyController,
        ]),
      ),
    );
    final trimmedMisskeyUsername = normalizeContactFormMisskeyUsername(
      misskeyController.text,
    );
    final canSubmit =
        meta != null &&
        subjectController.text.trim().isNotEmpty &&
        contentController.text.trim().length >= 20 &&
        (captchaProvider == null || captchaToken.value != null) &&
        switch (replyMethod.value) {
          ContactFormReplyMethod.email => isValidContactFormEmail(
            emailController.text,
          ),
          ContactFormReplyMethod.misskey =>
            trimmedMisskeyUsername.isNotEmpty &&
                isValidContactFormMisskeyUsername(trimmedMisskeyUsername),
        };

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.contactForm)),
      body: (meta?.contactFormRequireAuth ?? false) && account.isGuest
          ? Center(child: Text(t.misskey.signinRequired))
          : Shortcuts(
              shortcuts: disablingTextShortcuts,
              child: ListView(
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.all(8.0),
                      width: maxContentWidth,
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: subjectController,
                            decoration: InputDecoration(
                              labelText: t.aria.subject,
                            ),
                            maxLength: 256,
                          ),
                          const SizedBox(height: 12.0),
                          if (categories.isNotEmpty)
                            DropdownButtonFormField<String>(
                              decoration: InputDecoration(
                                labelText: t.aria.category,
                              ),
                              initialValue:
                                  category.value ?? categories.first.key,
                              items: categories
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category.key,
                                      child: Text(category.text),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) => category.value = value,
                            ),
                          const SizedBox(height: 12.0),
                          TextField(
                            controller: nameController,
                            decoration: InputDecoration(
                              labelText: t.misskey.name,
                            ),
                            maxLength: 256,
                          ),
                          const SizedBox(height: 12.0),
                          SegmentedButton<ContactFormReplyMethod>(
                            segments: [
                              ButtonSegment(
                                value: ContactFormReplyMethod.misskey,
                                label: Text(t.aria.misskey),
                              ),
                              ButtonSegment(
                                value: ContactFormReplyMethod.email,
                                label: Text(t.aria.email),
                              ),
                            ],
                            selected: {replyMethod.value},
                            onSelectionChanged: (value) =>
                                replyMethod.value = value.first,
                          ),
                          const SizedBox(height: 12.0),
                          if (replyMethod.value == ContactFormReplyMethod.email)
                            TextField(
                              controller: emailController,
                              decoration: InputDecoration(
                                labelText: t.aria.email,
                              ),
                              keyboardType: TextInputType.emailAddress,
                              maxLength: 512,
                            )
                          else
                            TextField(
                              controller: misskeyController,
                              decoration: InputDecoration(
                                labelText: t.aria.misskeyUser,
                              ),
                              maxLength: 128,
                            ),
                          const SizedBox(height: 12.0),
                          TextField(
                            controller: contentController,
                            decoration: InputDecoration(
                              labelText: t.aria.content,
                              helperText: t.aria.contactFormContentHelp,
                              alignLabelWithHint: true,
                            ),
                            minLines: 8,
                            maxLines: 16,
                            maxLength: 10000,
                          ),
                          if (meta != null && captchaProvider != null) ...[
                            const SizedBox(height: 12.0),
                            KeyedSubtree(
                              key: ValueKey(captchaResetKey.value),
                              child: TempuraCaptchaWidget(
                                meta: meta,
                                provider: captchaProvider,
                                serverUrl: serverUrl,
                                token: captchaToken.value,
                                onTokenChanged: (token) =>
                                    captchaToken.value = token,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16.0),
                          FilledButton.icon(
                            onPressed: !canSubmit
                                ? null
                                : () async {
                                    final baseRequest =
                                        ContactFormSubmitRequest(
                                          subject: subjectController.text
                                              .trim(),
                                          content: contentController.text
                                              .trim(),
                                          replyMethod: replyMethod.value,
                                          email:
                                              replyMethod.value ==
                                                  ContactFormReplyMethod.email
                                              ? emailController.text.trim()
                                              : null,
                                          misskeyUsername:
                                              replyMethod.value ==
                                                  ContactFormReplyMethod.misskey
                                              ? trimmedMisskeyUsername
                                              : null,
                                          name:
                                              nameController.text.trim().isEmpty
                                              ? null
                                              : nameController.text.trim(),
                                          category:
                                              category.value ??
                                              (categories.isNotEmpty
                                                  ? categories.first.key
                                                  : null),
                                        );
                                    final request =
                                        contactFormSubmitRequestWithCaptcha(
                                          baseRequest,
                                          captchaProvider,
                                          captchaToken.value,
                                        );
                                    final result = await futureWithDialog(
                                      context,
                                      ref
                                          .read(misskeyProvider(account))
                                          .contactFormSubmit(request),
                                    );
                                    if (!context.mounted) {
                                      return;
                                    }
                                    if (result == null) {
                                      captchaToken.value = null;
                                      captchaResetKey.value++;
                                      return;
                                    }
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(result.message)),
                                    );
                                    context.pop();
                                  },
                            icon: const Icon(Icons.send),
                            label: Text(t.misskey.send),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
