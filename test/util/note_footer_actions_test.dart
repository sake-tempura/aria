import 'package:aria/model/general_settings.dart';
import 'package:aria/util/note_footer_actions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_util/dummy_note.dart';

void main() {
  group('normalizeNoteFooterActions', () {
    test('removes unknown and duplicate actions', () {
      expect(
        normalizeNoteFooterActions([
          'reply',
          'unknown',
          'renote',
          'reply',
          'menu',
        ]),
        [
          NoteFooterAction.reply,
          NoteFooterAction.renote,
          NoteFooterAction.menu,
        ],
      );
    });
  });

  group('getConfigurableNoteFooterActions', () {
    test('keeps hidden configured actions for editing', () {
      expect(
        getConfigurableNoteFooterActions(
          const GeneralSettings(
            showQuoteButtonInNoteFooter: false,
            noteFooterActions: ['reply', 'quote', 'like', 'menu'],
          ),
        ),
        [
          NoteFooterAction.reply,
          NoteFooterAction.quote,
          NoteFooterAction.like,
          NoteFooterAction.menu,
        ],
      );
    });

    test('inserts enabled legacy actions for editing', () {
      expect(
        getConfigurableNoteFooterActions(
          const GeneralSettings(
            showLikeButtonInNoteFooter: true,
            showClipButtonInNoteFooter: true,
            showTranslateButtonInNoteFooter: true,
            noteFooterActions: ['reply', 'renote', 'reaction', 'menu'],
          ),
        ),
        [
          NoteFooterAction.reply,
          NoteFooterAction.renote,
          NoteFooterAction.quote,
          NoteFooterAction.reaction,
          NoteFooterAction.clip,
          NoteFooterAction.translate,
          NoteFooterAction.menu,
        ],
      );
    });

    test('does not insert like when it was removed from the list', () {
      expect(
        getConfigurableNoteFooterActions(
          const GeneralSettings(
            showLikeButtonInNoteFooter: true,
            noteFooterActions: ['reply', 'menu'],
          ),
        ),
        [NoteFooterAction.reply, NoteFooterAction.quote, NoteFooterAction.menu],
      );
      expect(
        getEffectiveNoteFooterActions(
          const GeneralSettings(
            showLikeButtonInNoteFooter: true,
            noteFooterActions: ['reply', 'menu'],
          ),
        ),
        [NoteFooterAction.reply, NoteFooterAction.quote, NoteFooterAction.menu],
      );
    });
  });

  group('getEffectiveNoteFooterActions', () {
    test('keeps the existing default footer visible actions', () {
      expect(getEffectiveNoteFooterActions(const GeneralSettings()), [
        NoteFooterAction.reply,
        NoteFooterAction.renote,
        NoteFooterAction.quote,
        NoteFooterAction.reaction,
        NoteFooterAction.menu,
      ]);
    });

    test('inserts enabled legacy actions', () {
      expect(
        getEffectiveNoteFooterActions(
          const GeneralSettings(
            showLikeButtonInNoteFooter: true,
            showClipButtonInNoteFooter: true,
            showTranslateButtonInNoteFooter: true,
          ),
        ),
        [
          NoteFooterAction.reply,
          NoteFooterAction.renote,
          NoteFooterAction.quote,
          NoteFooterAction.like,
          NoteFooterAction.reaction,
          NoteFooterAction.clip,
          NoteFooterAction.translate,
          NoteFooterAction.menu,
        ],
      );
    });

    test('legacy switches remove configured actions', () {
      expect(
        getEffectiveNoteFooterActions(
          const GeneralSettings(
            showQuoteButtonInNoteFooter: false,
            noteFooterActions: [
              'reply',
              'quote',
              'like',
              'clip',
              'translate',
              'menu',
            ],
          ),
        ),
        [NoteFooterAction.reply, NoteFooterAction.menu],
      );
    });

    test('keeps custom order and menu actions', () {
      expect(
        getEffectiveNoteFooterActions(
          const GeneralSettings(
            noteFooterActions: [
              'menu',
              'copyLink',
              'reaction',
              'details',
              'reply',
            ],
          ),
        ),
        [
          NoteFooterAction.quote,
          NoteFooterAction.menu,
          NoteFooterAction.copyLink,
          NoteFooterAction.reaction,
          NoteFooterAction.details,
          NoteFooterAction.reply,
        ],
      );
    });
  });
  group('isNoteFooterMenuActionAvailable', () {
    test('does not offer note summary without text, CW, or files', () {
      final emptyNote = dummyNote.copyWith(text: null, cw: null, files: []);

      expect(
        isNoteFooterMenuActionAvailable(
          action: NoteFooterAction.summarizeNote,
          note: emptyNote,
          signedIn: true,
          isMyNote: false,
          canUseLlm: true,
          canUseMakePrivate: false,
          remoteUrl: null,
        ),
        isFalse,
      );
      expect(
        isNoteFooterMenuActionAvailable(
          action: NoteFooterAction.summarizeNote,
          note: dummyNote.copyWith(text: 'text'),
          signedIn: true,
          isMyNote: false,
          canUseLlm: true,
          canUseMakePrivate: false,
          remoteUrl: null,
        ),
        isTrue,
      );
    });
  });
}
