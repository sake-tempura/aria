import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;
import 'package:share_plus/share_plus.dart';

import '../../extension/note_extension.dart';
import '../../extension/user_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/tempura/llm_settings.dart';
import '../../provider/accounts_notifier_provider.dart';
import '../../provider/antenna_removed_note_ids_notifier_provider.dart';
import '../../provider/api/antennas_notifier_provider.dart';
import '../../provider/api/clip_notes_notifier_provider.dart';
import '../../provider/api/endpoints_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/meta_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/api/note_state_provider.dart';
import '../../provider/appear_note_provider.dart';
import '../../provider/llm/llm_settings_notifier_provider.dart';
import '../../provider/note_notifier_provider.dart';
import '../../provider/notes_notifier_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../provider/tempura_capabilities_provider.dart';
import '../../util/copy_text.dart';
import '../../util/future_with_dialog.dart';
import '../../util/launch_url.dart';
import '../../util/llm.dart';
import '../../util/role_permissions.dart';
import '../dialog/clip_dialog.dart';
import '../dialog/confirmation_dialog.dart';
import '../dialog/delete_and_edit_dialog.dart';
import '../dialog/text_field_dialog.dart';
import 'account_preview.dart';
import 'note_fallback_widget.dart';
import 'note_summary.dart';
import 'time_widget.dart';
import 'translated_note_sheet.dart';
import 'user_avatar.dart';
import 'user_sheet.dart';

Future<void> showNoteSheet({
  required BuildContext context,
  required Account account,
  required String noteId,
  bool renote = false,
  String? clipId,
  String? antennaId,
  bool disableHeader = false,
}) {
  return showModalBottomSheet(
    context: context,
    builder: (context) => NoteSheet(
      account: account,
      noteId: noteId,
      renote: renote,
      clipId: clipId,
      antennaId: antennaId,
      disableHeader: disableHeader,
    ),
    clipBehavior: Clip.antiAlias,
    isScrollControlled: true,
  );
}

class const NoteSheet({
  super.key,
  required final Account account,
  required final String noteId,
  final bool renote = false,
  final String? clipId,
  final String? antennaId,
  final bool disableHeader = false,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = ref.watch(noteNotifierProvider(account, noteId));
    final appearNote = ref.watch(appearNoteProvider(account, noteId));
    if (note == null) {
      return NoteFallbackWidget(account: account, noteId: noteId);
    }
    if (renote) {
      return _RenoteSheet(
        account: account,
        note: note,
        disableHeader: disableHeader,
      );
    }
    if (appearNote == null) {
      if (note.isRenote) {
        return _RenoteSheet(
          account: account,
          note: note,
          disableHeader: disableHeader,
        );
      } else {
        return NoteFallbackWidget(account: account, noteId: noteId);
      }
    }
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final url = serverUrl.replace(pathSegments: ['notes', appearNote.id]);
    final i = ref.watch(iNotifierProvider(account)).value;
    final meta = ref.watch(metaNotifierProvider(account.host)).value;
    final canUseTranslator =
        (i?.policies?.canUseTranslator ?? false) &&
        (meta?.translatorAvailable ?? false);
    final canEditNote =
        i != null &&
        (i.policies?.canEditNote ??
            ref.watch(
              endpointsNotifierProvider(account.host).select(
                (value) => value.maybeWhen(
                  data: (endpoints) => endpoints.contains('notes/edit'),
                  orElse: () => false,
                ),
              ),
            ));
    final capabilities = ref.watch(tempuraCapabilitiesProvider(account)).value;
    final antenna = antennaId == null
        ? null
        : ref
              .watch(antennasNotifierProvider(account))
              .value
              ?.firstWhereOrNull((antenna) => antenna.id == antennaId);
    final canRemoveFromAntenna =
        antennaId != null &&
        !account.isGuest &&
        (capabilities?.antennaRemoveNote ?? false);
    final llmSettings = ref.watch(tempuraLlmSettingsNotifierProvider(account));
    final canUseLlm =
        !account.isGuest && canUseLlmMode(llmSettings.mode, capabilities);
    final noteState = i != null
        ? ref.watch(noteStateNotifierProvider(account, appearNote.id)).value
        : null;
    final remoteUrl = appearNote.url ?? appearNote.uri;
    final remoteNoteId = remoteUrl?.pathSegments.lastOrNull;
    final switchCandidateAccounts = ref
        .watch(accountsNotifierProvider)
        .where(
          (acct) =>
              acct != account &&
              (!appearNote.localOnly || acct.host == account.host),
        )
        .toList();

    return DraggableScrollableSheet(
      minChildSize: 0.5,
      maxChildSize: 0.8,
      expand: false,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        children: [
          ListTile(
            leading: UserAvatar(
              account: account,
              user: appearNote.user,
              size: 32.0,
              onTap: () => context.push('/$account/users/${appearNote.userId}'),
            ),
            title: NoteSummary(account: account, noteId: appearNote.id),
            subtitle: TimeWidget(time: appearNote.createdAt, detailed: true),
            onTap: !disableHeader || noteId != appearNote.id
                ? () => context.push('/$account/notes/${appearNote.id}')
                : null,
          ),
          const Divider(height: 0.0),
          if (antennaId case final antennaId? when canRemoveFromAntenna)
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(t.misskey.removeFromAntenna),
              onTap: () async {
                final confirmed = await confirm(
                  context,
                  message: t.misskey.removeNoteFromAntennaConfirm(
                    name: antenna?.name ?? '',
                  ),
                );
                if (!context.mounted || !confirmed) return;
                final removed = await futureWithDialog(
                  context,
                  ref
                      .read(misskeyProvider(account))
                      .antennas
                      .removeNote(
                        AntennasRemoveNoteRequest(
                          antennaId: antennaId,
                          noteId: appearNote.id,
                        ),
                      )
                      .then((_) => true),
                );
                if (!context.mounted) return;
                if (removed ?? false) {
                  ref
                      .read(
                        antennaRemovedNoteIdsNotifierProvider(
                          account,
                          antennaId,
                        ).notifier,
                      )
                      .add(appearNote.id);
                  if (note.id != appearNote.id) {
                    ref
                        .read(
                          antennaRemovedNoteIdsNotifierProvider(
                            account,
                            antennaId,
                          ).notifier,
                        )
                        .add(note.id);
                  }
                  context.pop();
                }
              },
              iconColor: Theme.of(context).colorScheme.error,
              textColor: Theme.of(context).colorScheme.error,
            ),
          if (clipId case final clipId?)
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(t.misskey.unclip),
              onTap: () async {
                final removed = await futureWithDialog(
                  context,
                  ref
                      .read(clipNotesNotifierProvider(account, clipId).notifier)
                      .removeNote(appearNote.id)
                      .then((_) => true),
                );
                if (!context.mounted) return;
                if (removed ?? false) {
                  context.pop();
                }
              },
              iconColor: Theme.of(context).colorScheme.error,
              textColor: Theme.of(context).colorScheme.error,
            ),
          ListTile(
            leading: const Icon(Icons.copy),
            title: Text(t.misskey.copyContent),
            onTap: () {
              copyToClipboard(context, appearNote.text ?? '');
              context.pop();
            },
          ),
          ListTile(
            leading: const Icon(Icons.link),
            title: Text(t.misskey.copyLink),
            onTap: () {
              copyToClipboard(context, url.toString());
              context.pop();
            },
          ),
          if (remoteUrl != null)
            ListTile(
              leading: const Icon(Icons.public),
              title: Text(t.misskey.copyRemoteLink),
              onTap: () {
                copyToClipboard(context, remoteUrl.toString());
                context.pop();
              },
            ),
          ListTile(
            leading: const Icon(Icons.open_in_browser),
            title: Text(t.aria.openInBrowser),
            onTap: () {
              launchUrl(ref, url);
              context.pop();
            },
          ),
          if (remoteUrl != null) ...[
            ListTile(
              leading: const Icon(Icons.rocket_launch),
              title: Text(t.misskey.showOnRemote),
              onTap: () {
                launchUrl(ref, remoteUrl);
                context.pop();
              },
            ),
            if (remoteNoteId != null)
              ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(t.aria.openAsGuest),
                onTap: () {
                  context.pop();
                  context.push('/${remoteUrl.host}/notes/$remoteNoteId');
                },
              ),
          ],
          if (switchCandidateAccounts.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.switch_account),
              title: Text(t.aria.openInAnotherAccount),
              onTap: () async {
                final destination = await showDialog<Account>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: Text(t.aria.openInAnotherAccount),
                    children: switchCandidateAccounts
                        .map(
                          (account) => AccountPreview(
                            account: account,
                            trailing: const Icon(Icons.navigate_next),
                            avatarSize: 40.0,
                            onTap: () => context.pop(account),
                          ),
                        )
                        .toList(),
                  ),
                );
                if (destination == null) {
                  return;
                }
                if (!context.mounted) return;
                if (destination.host == account.host) {
                  await context.push('/$destination/notes/${appearNote.id}');
                  return;
                }
                if (destination.host == appearNote.user.host &&
                    remoteNoteId != null) {
                  await context.push('/$destination/notes/$remoteNoteId');
                  return;
                }
                final response = await futureWithDialog(
                  context,
                  ref
                      .read(misskeyProvider(destination))
                      .ap
                      .show(ApShowRequest(uri: (remoteUrl ?? url).toString())),
                );
                if (!context.mounted) return;
                if (response != null) {
                  try {
                    final note = Note.fromJson(response.object);
                    ref
                        .read(notesNotifierProvider(destination).notifier)
                        .add(note);
                  } catch (_) {}
                  await context.push(
                    '/$destination/notes/${response.object['id']}',
                  );
                }
              },
            ),
          ListTile(
            leading: const Icon(Icons.share),
            title: Text(t.misskey.share),
            onTap: () {
              if (appearNote.text != null) {
                SharePlus.instance.share(
                  ShareParams(text: '${appearNote.text} $url'),
                );
              } else {
                SharePlus.instance.share(ShareParams(uri: url));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(t.misskey.user),
            trailing: const Icon(Icons.navigate_next),
            onTap: () => showUserSheet(
              context: context,
              account: account,
              userId: appearNote.userId,
            ),
          ),
          if (appearNote.text != null)
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(t.misskey.translate),
              trailing: !canUseTranslator
                  ? const Icon(Icons.open_in_browser)
                  : null,
              onTap: () {
                if (canUseTranslator) {
                  showModalBottomSheet<void>(
                    context: context,
                    builder: (context) =>
                        TranslatedNoteSheet(account: account, note: appearNote),
                    clipBehavior: Clip.antiAlias,
                    scrollControlDisabledMaxHeightRatio: 0.8,
                  );
                } else {
                  launchUrl(
                    ref,
                    Uri.https('translate.google.com', '', {
                      'text': [
                        appearNote.cw,
                        appearNote.text,
                      ].nonNulls.join('\n'),
                    }),
                  );
                }
              },
            ),
          if (canUseLlm && appearNote.text != null)
            ListTile(
              leading: const Icon(Icons.smart_toy),
              title: Text(t.aria.llmSummarize),
              onTap: () => showNoteLlmSummary(
                context: context,
                ref: ref,
                account: account,
                note: appearNote,
              ),
            ),
          if (canUseLlm &&
              ((appearNote.text?.isNotEmpty ?? false) || appearNote.cw != null))
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(t.aria.llmTranslateNote),
              onTap: () => showNoteLlmTranslation(
                context: context,
                ref: ref,
                account: account,
                note: appearNote,
              ),
            ),
          ListTile(
            leading: const Icon(Icons.repeat_rounded),
            title: Text(t.aria.notesAfterRenotes),
            onTap: () =>
                context.push('/$account/notes/${appearNote.id}/after-renotes'),
          ),
          if (capabilities?.quotes ?? false)
            ListTile(
              leading: const Icon(Icons.format_quote),
              title: Text(t.misskey.quote),
              onTap: () =>
                  context.push('/$account/notes/${appearNote.id}/quotes'),
            ),
          if (!account.isGuest) ...[
            if (noteState?.isFavorited ?? false)
              ListTile(
                leading: const Icon(Icons.star_outline_rounded),
                title: Text(t.misskey.unfavorite),
                onTap: () async {
                  await futureWithDialog(
                    context,
                    ref
                        .read(
                          noteStateNotifierProvider(
                            account,
                            appearNote.id,
                          ).notifier,
                        )
                        .unfavorite(),
                    message: t.aria.unfavorited,
                  );
                  if (!context.mounted) return;
                  context.pop();
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.star_rounded),
                title: Text(t.misskey.favorite),
                onTap: () async {
                  await futureWithDialog(
                    context,
                    ref
                        .read(
                          noteStateNotifierProvider(
                            account,
                            appearNote.id,
                          ).notifier,
                        )
                        .favorite(),
                    message: t.misskey.favorited,
                  );
                  if (!context.mounted) return;
                  context.pop();
                },
              ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(t.misskey.clip),
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => ClipDialog(
                  account: account,
                  noteId: appearNote.id,
                  clipId: clipId,
                ),
              ),
            ),
            if (noteState?.isMutedThread ?? false)
              ListTile(
                leading: const Icon(Icons.comments_disabled_outlined),
                title: Text(t.misskey.unmuteThread),
                onTap: () async {
                  await futureWithDialog(
                    context,
                    ref
                        .read(
                          noteStateNotifierProvider(
                            account,
                            appearNote.id,
                          ).notifier,
                        )
                        .unmuteThread(),
                  );
                  if (!context.mounted) return;
                  context.pop();
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.comments_disabled),
                title: Text(t.misskey.muteThread),
                onTap: () async {
                  await futureWithDialog(
                    context,
                    ref
                        .read(
                          noteStateNotifierProvider(
                            account,
                            appearNote.id,
                          ).notifier,
                        )
                        .muteThread(),
                  );
                  if (!context.mounted) return;
                  context.pop();
                },
              ),
            if (appearNote.user.host == null &&
                appearNote.user.username == account.username)
              if (i?.pinnedNoteIds?.contains(appearNote.id) ?? false)
                ListTile(
                  leading: const Icon(Symbols.keep_off, fill: 1.0),
                  title: Text(t.misskey.unpin),
                  onTap: () => futureWithDialog(
                    context,
                    ref
                        .read(iNotifierProvider(account).notifier)
                        .unpin(appearNote.id),
                  ),
                )
              else
                ListTile(
                  leading: const Icon(Symbols.keep, fill: 1.0),
                  title: Text(t.misskey.pin),
                  onTap: () => futureWithDialog(
                    context,
                    ref
                        .read(iNotifierProvider(account).notifier)
                        .pin(appearNote.id),
                  ),
                ),
            if (appearNote.user.host == null &&
                appearNote.user.username == account.username) ...[
              if ((capabilities?.makePrivate ?? false) &&
                  canUseAdministratorBypassedRolePolicy(
                    i,
                    i?.policies?.canUseMakePrivate,
                  ) &&
                  appearNote.visibility != NoteVisibility.specified)
                ListTile(
                  leading: const Icon(Icons.visibility_off),
                  title: Text(t.aria.makePrivate),
                  onTap: () async {
                    final confirmed = await confirm(
                      context,
                      message: t.aria.makePrivateConfirm,
                    );
                    if (!context.mounted || !confirmed) return;
                    await futureWithDialog(
                      context,
                      ref
                          .read(misskeyProvider(account))
                          .notes
                          .makePrivate(
                            NotesMakePrivateRequest(noteId: appearNote.id),
                          )
                          .then(
                            (_) => ref
                                .read(notesNotifierProvider(account).notifier)
                                .show(appearNote.id),
                          ),
                    );
                    if (!context.mounted) return;
                    context.pop();
                  },
                ),
              if (canEditNote)
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: Text(t.misskey.edit),
                  onTap: () =>
                      context.push('/$account/notes/${appearNote.id}/edit'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(t.misskey.deleteAndEdit),
                onTap: () {
                  context.pop();
                  showDialog<void>(
                    context: context,
                    builder: (context) =>
                        DeleteAndEditDialog(account: account, note: appearNote),
                  );
                },
              ),
              if (appearNote.files.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.delete_forever,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    t.aria.deleteWithFiles,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: () async {
                    final confirmed = await confirm(
                      context,
                      message: t.aria.deleteWithFilesConfirm,
                    );
                    if (!context.mounted || !confirmed) return;
                    final navigator = Navigator.of(context);
                    final result = await futureWithDialog(
                      context,
                      ref
                          .read(notesNotifierProvider(account).notifier)
                          .delete(appearNote.id)
                          .then((_) async {
                            await Future.wait(
                              appearNote.files.map(
                                (file) => ref
                                    .read(misskeyProvider(account))
                                    .drive
                                    .files
                                    .delete(
                                      DriveFilesDeleteRequest(fileId: file.id),
                                    ),
                              ),
                            );
                            return true;
                          }),
                    );
                    if (!(result ?? false) || !navigator.mounted) return;
                    navigator.pop();
                  },
                ),
              ListTile(
                leading: Icon(
                  Icons.delete,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  t.misskey.delete,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () async {
                  final confirmed = await confirm(
                    context,
                    message: t.misskey.noteDeleteConfirm,
                  );
                  if (!context.mounted) return;
                  if (confirmed) {
                    context.pop();
                    await futureWithDialog(
                      context,
                      ref
                          .read(notesNotifierProvider(account).notifier)
                          .delete(appearNote.id),
                    );
                    if (!context.mounted) return;
                  }
                },
              ),
            ],
            if (note.isRenote &&
                note.user.host == null &&
                note.user.username == account.username)
              ListTile(
                leading: const Icon(Icons.delete),
                title: Text(t.misskey.unrenote),
                onTap: () async {
                  await futureWithDialog(
                    context,
                    ref
                        .read(notesNotifierProvider(account).notifier)
                        .delete(note.id),
                  );
                  if (!context.mounted) return;
                  context.pop();
                },
                iconColor: Theme.of(context).colorScheme.error,
                textColor: Theme.of(context).colorScheme.error,
              ),
            if (appearNote.user.host != null ||
                appearNote.user.username != account.username)
              ListTile(
                leading: const Icon(Icons.report),
                title: Text(t.misskey.reportAbuse),
                onTap: () async {
                  final comment = await showTextFieldDialog(
                    context,
                    title: Text(
                      t.misskey.reportAbuseOf(name: appearNote.user.acct),
                    ),
                    initialText: [
                      if (appearNote.url ?? appearNote.uri case final url?)
                        'Note: $url',
                      'Local Note: $url',
                      '-----',
                      '',
                    ].join('\n'),
                    decoration: InputDecoration(
                      helperText: t.misskey.fillAbuseReportDescription,
                    ),
                    maxLines: null,
                  );
                  if (!context.mounted) return;
                  if (comment == null) return;
                  final confirmed = await confirm(
                    context,
                    title: Text(
                      t.misskey.reportAbuseOf(name: appearNote.user.acct),
                    ),
                    message: comment,
                    okText: t.misskey.reportAbuse,
                  );
                  if (!context.mounted) return;
                  if (confirmed) {
                    await futureWithDialog(
                      context,
                      ref
                          .read(misskeyProvider(account))
                          .users
                          .reportAbuse(
                            UsersReportAbuseRequest(
                              userId: appearNote.userId,
                              comment: comment,
                            ),
                          ),
                    );
                  }
                },
              ),
            if (note.isRenote &&
                (note.user.host != null ||
                    note.user.username != account.username))
              ListTile(
                leading: const Icon(Icons.report_outlined),
                title: Text(t.misskey.reportAbuseRenote),
                onTap: () async {
                  final comment = await showTextFieldDialog(
                    context,
                    title: Text(
                      t.misskey.reportAbuseOf(name: appearNote.user.acct),
                    ),
                    initialText: [
                      if (remoteUrl != null) 'Note: $remoteUrl',
                      'Local Note: $url',
                      '-----',
                      '',
                    ].join('\n'),
                    decoration: InputDecoration(
                      helperText: t.misskey.fillAbuseReportDescription,
                    ),
                    maxLines: null,
                  );
                  if (!context.mounted) return;
                  if (comment == null) return;
                  final confirmed = await confirm(
                    context,
                    title: Text(
                      t.misskey.reportAbuseOf(name: appearNote.user.acct),
                    ),
                    message: comment,
                    okText: t.misskey.reportAbuse,
                  );
                  if (!context.mounted) return;
                  if (confirmed) {
                    await futureWithDialog(
                      context,
                      ref
                          .read(misskeyProvider(account))
                          .users
                          .reportAbuse(
                            UsersReportAbuseRequest(
                              userId: appearNote.userId,
                              comment: comment,
                            ),
                          ),
                    );
                  }
                },
              ),
          ],
        ],
      ),
    );
  }
}

class const _RenoteSheet({
  required final Account account,
  required final Note note,
  required final bool disableHeader,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final url = serverUrl.replace(pathSegments: ['notes', note.id]);
    final theme = Theme.of(context);

    return ListView(
      shrinkWrap: true,
      children: [
        if (!disableHeader)
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(t.misskey.renoteDetails),
            onTap: () => context.push('/$account/notes/${note.id}'),
          ),
        if (note.channelId case final channelId?)
          ListTile(
            leading: const Icon(Icons.tv),
            title: Text(t.misskey.viewRenotedChannel),
            onTap: () => context.push('/$account/channels/$channelId'),
          ),
        ListTile(
          leading: const Icon(Icons.link),
          title: Text(t.misskey.copyLinkRenote),
          onTap: () => copyToClipboard(context, url.toString()),
        ),
        if (account.username == note.user.username && note.user.host == null)
          ListTile(
            leading: const Icon(Icons.delete),
            title: Text(t.misskey.unrenote),
            onTap: () async {
              await futureWithDialog(
                context,
                ref
                    .read(notesNotifierProvider(account).notifier)
                    .delete(note.id),
              );
              if (!context.mounted) return;
              context.pop();
            },
            iconColor: theme.colorScheme.error,
            textColor: theme.colorScheme.error,
          ),
      ],
    );
  }
}
