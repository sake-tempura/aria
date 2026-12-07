import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';

class const PostScheduledDeleteSheetResult({
  final NotesScheduledDelete? scheduledDelete,
});

class const PostScheduledDeleteSheet({
  super.key,
  required final NotesScheduledDelete? initialValue,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialDate =
        initialValue?.deleteAt ?? DateTime.now().add(const Duration(hours: 1));
    final dateTime = useState(initialDate);
    final isPrivate = useState(initialValue?.isScheduledForPrivate ?? false);
    final enabled = useState(initialValue != null);
    final formatter = DateFormat.yMd().add_Hm();
    final maxDate = DateTime.now().add(const Duration(days: 366));

    Future<void> pickDateTime() async {
      final date = await showDatePicker(
        context: context,
        initialDate: dateTime.value,
        firstDate: DateTime.now(),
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
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(formatter.format(dateTime.value)),
              trailing: const Icon(Icons.navigate_next),
              onTap: pickDateTime,
            ),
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
            if (dateTime.value.isBefore(DateTime.now()) ||
                dateTime.value.isAfter(maxDate))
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
                onPressed:
                    !enabled.value ||
                        (dateTime.value.isAfter(DateTime.now()) &&
                            !dateTime.value.isAfter(maxDate))
                    ? () => context.pop(
                        PostScheduledDeleteSheetResult(
                          scheduledDelete: enabled.value
                              ? NotesScheduledDelete(
                                  deleteAt: dateTime.value,
                                  isScheduledForPrivate: isPrivate.value,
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
