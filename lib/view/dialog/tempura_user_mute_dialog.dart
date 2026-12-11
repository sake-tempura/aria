import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/tempura_mutes_notifier_provider.dart';
import '../../provider/api/user_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/pick_date_time.dart';
import '../widget/duration_widget.dart';
import '../widget/time_widget.dart';
import 'duration_picker_dialog.dart';

enum TempuraUserMuteType { quote, avatarDecoration, renote }

enum _MutePeriod { indefinite, at, after }

class const TempuraUserMuteDialog({
  super.key,
  required final Account account,
  required final String userId,
  required final TempuraUserMuteType type,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = useState(_MutePeriod.indefinite);
    final expiresAt = useState(DateTime.now().add(const Duration(days: 1)));
    final expiresAfter = useState(const Duration(minutes: 10));
    final title = switch (type) {
      TempuraUserMuteType.quote => t.aria.quoteMute,
      TempuraUserMuteType.avatarDecoration => t.aria.avatarDecorationMute,
      TempuraUserMuteType.renote => t.misskey.renoteMute,
    };

    Future<void> create(DateTime? expiresAt) {
      return switch (type) {
        TempuraUserMuteType.quote =>
          ref
              .read(quoteMutesNotifierProvider(account).notifier)
              .create(userId, expiresAt: expiresAt),
        TempuraUserMuteType.avatarDecoration =>
          ref
              .read(avatarDecorationMutingsNotifierProvider(account).notifier)
              .create(userId, expiresAt: expiresAt),
        TempuraUserMuteType.renote =>
          ref
              .read(userNotifierProvider(account, userId: userId).notifier)
              .renoteMute(expiresAt: expiresAt),
      };
    }

    return AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField(
            decoration: InputDecoration(labelText: t.misskey.mutePeriod),
            items: _MutePeriod.values
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(switch (value) {
                      _MutePeriod.indefinite => t.misskey.indefinitely,
                      _MutePeriod.at => t.misskey.poll_.at,
                      _MutePeriod.after => t.misskey.poll_.after,
                    }),
                  ),
                )
                .toList(),
            initialValue: period.value,
            onChanged: (value) {
              if (value != null) period.value = value;
            },
            isExpanded: true,
          ),
          if (period.value == _MutePeriod.at)
            ListTile(
              title: Text(t.misskey.poll_.deadlineDate),
              subtitle: TimeWidget(time: expiresAt.value, detailed: true),
              onTap: () async {
                final result = await pickDateTime(
                  context,
                  initialDate: expiresAt.value,
                  firstDate: DateTime.now(),
                );
                if (result != null) expiresAt.value = result;
              },
            ),
          if (period.value == _MutePeriod.after)
            ListTile(
              title: Text(t.misskey.poll_.duration),
              subtitle: DurationWidget(duration: expiresAfter.value),
              onTap: () async {
                final result = await showDurationPickerDialog(
                  context,
                  initialDuration: expiresAfter.value,
                );
                if (result != null) expiresAfter.value = result;
              },
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(t.misskey.cancel),
        ),
        FilledButton(
          onPressed: () async {
            final result = await futureWithDialog(
              context,
              create(switch (period.value) {
                _MutePeriod.indefinite => null,
                _MutePeriod.at => expiresAt.value,
                _MutePeriod.after => DateTime.now().add(expiresAfter.value),
              }).then((_) => true),
            );
            if (!context.mounted) return;
            if (result ?? false) {
              switch (type) {
                case TempuraUserMuteType.quote:
                  ref.invalidate(quoteMutesNotifierProvider(account));
                case TempuraUserMuteType.avatarDecoration:
                  ref.invalidate(
                    avatarDecorationMutingsNotifierProvider(account),
                  );
                  ref.invalidate(avatarDecorationMutedUserIdsProvider(account));
                case TempuraUserMuteType.renote:
              }
              ref.invalidate(userNotifierProvider(account, userId: userId));
              context.pop();
            }
          },
          child: Text(t.misskey.ok),
        ),
      ],
      scrollable: true,
    );
  }
}
