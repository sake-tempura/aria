import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;

import '../../i18n/strings.g.dart';
import '../../util/post_review.dart';

class PostReviewSheet extends StatefulWidget {
  const new({
    super.key,
    required this.review,
    required this.files,
    required this.onApplyCw,
    required this.onApplyAlt,
  });

  final PostReviewResult review;
  final List<DriveFile> files;
  final Future<bool> Function(String value) onApplyCw;
  final Future<bool> Function(int fileIndex, String value) onApplyAlt;

  @override
  State<PostReviewSheet> createState() => _PostReviewSheetState();
}

class _PostReviewSheetState extends State<PostReviewSheet> {
  bool cwApplied = false;
  final appliedAltIndexes = <int>{};

  DriveFile? _fileFor(int fileIndex) {
    if (fileIndex <= 0 || fileIndex > widget.files.length) return null;
    return widget.files[fileIndex - 1];
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(
            t.aria.llmReviewDraft,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16.0),
          if (review.summary.isNotEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(review.summary),
              ),
            ),
          if (review.suggestions.isNotEmpty) ...[
            const SizedBox(height: 16.0),
            Text(
              t.aria.llmPostReviewSuggestions,
              style: theme.textTheme.titleMedium,
            ),
            for (final suggestion in review.suggestions)
              ListTile(
                dense: true,
                leading: const Icon(Icons.circle, size: 8.0),
                title: Text(suggestion),
              ),
          ],
          if (review.cw.needed) ...[
            const SizedBox(height: 16.0),
            Text(t.aria.llmPostReviewCw, style: theme.textTheme.titleMedium),
            if (review.cw.reason.isNotEmpty) Text(review.cw.reason),
            if (review.cw.suggestion.isNotEmpty) ...[
              const SizedBox(height: 8.0),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(review.cw.suggestion),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: cwApplied
                      ? null
                      : () async {
                          final applied = await widget.onApplyCw(
                            review.cw.suggestion,
                          );
                          if (!mounted || !applied) return;
                          setState(() => cwApplied = true);
                        },
                  child: Text(t.aria.llmApplyCw),
                ),
              ),
            ],
          ],
          if (review.altTexts.isNotEmpty) ...[
            const SizedBox(height: 16.0),
            Text(
              t.aria.llmPostReviewAltTexts,
              style: theme.textTheme.titleMedium,
            ),
            for (final alt in review.altTexts)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4.0),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _fileFor(alt.fileIndex)?.name ?? '#${alt.fileIndex}',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4.0),
                      Text(alt.alt),
                      if (_fileFor(alt.fileIndex) != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonal(
                            onPressed: appliedAltIndexes.contains(alt.fileIndex)
                                ? null
                                : () async {
                                    final applied = await widget.onApplyAlt(
                                      alt.fileIndex,
                                      alt.alt,
                                    );
                                    if (!mounted || !applied) return;
                                    setState(
                                      () =>
                                          appliedAltIndexes.add(alt.fileIndex),
                                    );
                                  },
                            child: Text(t.aria.llmApplyAltText),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
          if (review.suggestions.isEmpty &&
              !review.cw.needed &&
              review.altTexts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(t.aria.llmPostReviewNoIssues),
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.misskey.close),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showPostReviewSheet({
  required BuildContext context,
  required PostReviewResult review,
  required List<DriveFile> files,
  required Future<bool> Function(String value) onApplyCw,
  required Future<bool> Function(int fileIndex, String value) onApplyAlt,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => PostReviewSheet(
      review: review,
      files: files,
      onApplyCw: onApplyCw,
      onApplyAlt: onApplyAlt,
    ),
    clipBehavior: Clip.antiAlias,
    isScrollControlled: true,
  );
}
