import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../dialog/duration_picker_dialog.dart';
import 'duration_widget.dart';

enum _ScheduledDeleteMode { at, after }

class const PostScheduledDeleteSheetResult({
  final NotesScheduledDelete? scheduledDelete,
});

class const PostScheduledDeleteSheet({
  super.key,
  required final Account account,
  required final NotesScheduledDelete? initialValue,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialDate =
        initialValue?.deleteAt ?? DateTime.now().add(const Duration(hours: 1));
    final initialDuration = initialValue?.deleteAfter != null
        ? Duration(milliseconds: initialValue!.deleteAfter!)
        : const Duration(hours: 1);
    final mode = useState(
      initialValue?.deleteAt == null && initialValue?.deleteAfter != null
          ? _ScheduledDeleteMode.after
          : _ScheduledDeleteMode.at,
    );
    final dateTime = useState(initialDate);
    final duration = useState(initialDuration);
    final isPrivate = useState(initialValue?.isScheduledForPrivate ?? false);
    final i = ref.watch(iNotifierProvider(account)).value;
    final canUseMakePrivate =
        (i?.policies?.canUseMakePrivate ?? false) || (i?.isAdmin ?? false);
    final effectiveIsPrivate = canUseMakePrivate && isPrivate.value;
    final enabled = useState(initialValue != null);
    final formatter = DateFormat.yMd().add_Hm();
    final maxDate = DateTime.now().add(const Duration(days: 365));
    const maxDuration = Duration(days: 365);

    Future<void> pickDateTime() async {
      final now = DateTime.now();
      final pickerInitialDate = dateTime.value.isBefore(now)
          ? now
          : dateTime.value.isAfter(maxDate)
          ? maxDate
          : dateTime.value;
      final date = await showDatePicker(
        context: context,
        initialDate: pickerInitialDate,
        firstDate: now,
        lastDate: maxDate,
      );
      if (date == null || !context.mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(dateTime.value),
      );
      if (time == null) return;
      dateTime.value = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }

    final isValid = switch (mode.value) {
      _ScheduledDeleteMode.at =>
        dateTime.value.isAfter(DateTime.now()) &&
            !dateTime.value.isAfter(maxDate),
      _ScheduledDeleteMode.after =>
        duration.value >= const Duration(seconds: 1) &&
            duration.value < maxDuration,
    };

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: Text(t.aria.scheduledDelete),
            value: enabled.value,
            onChanged: (value) => enabled.value = value,
          ),
          if (enabled.value) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: SegmentedButton<_ScheduledDeleteMode>(
                segments: [
                  ButtonSegment(
                    value: _ScheduledDeleteMode.at,
                    label: Text(t.misskey.poll_.at),
                  ),
                  ButtonSegment(
                    value: _ScheduledDeleteMode.after,
                    label: Text(t.misskey.poll_.after),
                  ),
                ],
                selected: {mode.value},
                onSelectionChanged: (selection) => mode.value = selection.first,
              ),
            ),
            switch (mode.value) {
              _ScheduledDeleteMode.at => ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(formatter.format(dateTime.value)),
                trailing: const Icon(Icons.navigate_next),
                onTap: pickDateTime,
              ),
              _ScheduledDeleteMode.after => ListTile(
                leading: const Icon(Icons.timelapse),
                title: Text(t.misskey.poll_.duration),
                subtitle: DurationWidget(duration: duration.value),
                trailing: const Icon(Icons.navigate_next),
                onTap: () async {
                  final result = await showDurationPickerDialog(
                    context,
                    initialDuration: duration.value,
                    maxDuration: maxDuration,
                  );
                  if (result != null) {
                    duration.value = result;
                  }
                },
              ),
            },
            if (canUseMakePrivate)
              RadioGroup<bool>(
                groupValue: isPrivate.value,
                onChanged: (value) => isPrivate.value = value ?? false,
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      value: false,
                      title: Text(t.aria.scheduledDeleteDelete),
                      subtitle: Text(t.aria.scheduledDeleteDeleteDescription),
                    ),
                    RadioListTile<bool>(
                      value: true,
                      title: Text(t.aria.scheduledDeletePrivate),
                      subtitle: Text(t.aria.scheduledDeletePrivateDescription),
                    ),
                  ],
                ),
              ),
            if (!isValid)
              ListTile(
                leading: Icon(
                  Icons.error,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(t.aria.invalidScheduledDeleteDate),
              ),
          ],
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => context.pop(),
                child: Text(t.misskey.cancel),
              ),
              FilledButton(
                onPressed: !enabled.value || isValid
                    ? () => context.pop(
                        PostScheduledDeleteSheetResult(
                          scheduledDelete: enabled.value
                              ? NotesScheduledDelete(
                                  deleteAt:
                                      mode.value == _ScheduledDeleteMode.at
                                      ? dateTime.value
                                      : null,
                                  deleteAfter:
                                      mode.value == _ScheduledDeleteMode.after
                                      ? duration.value.inMilliseconds
                                      : null,
                                  isScheduledForPrivate: effectiveIsPrivate,
                                )
                              : null,
                        ),
                      )
                    : null,
                child: Text(t.misskey.save),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
