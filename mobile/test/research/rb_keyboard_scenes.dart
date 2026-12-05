// Research B (kb-inline-01) mockup scenes: #56 profile switching, #57 edit /
// redo / continue speaking, #58 errors / offline / no key. Each scene is one
// option or state on an iPhone 17 keyboard (402 × 226 pt), with a fake host
// field above when the inserted text matters. Sample text is invented.
//
// Aligned with research A (PR #64) and the DESIGN.md exception of 2026-12-05
// (PR #66): live-text pane in place of the primary row while recording or
// polishing, "What I said" chip after insert, Undo reuses the Insert key, KB7.
import 'package:flutter/material.dart';

import 'rb_keyboard_kit.dart';

typedef RbScene = ({String topic, String label, Widget Function() build});

const _profiles = ['Dictation', 'Chat', 'Review', 'ZH → EN', 'Email'];

const _said = 'so um let us meet at three tomorrow at the usual place ';
const _polished = 'Let’s meet at 3 tomorrow at the usual place. ';

Widget _readyRow({String status = 'Ready', String profile = 'Dictation'}) =>
    KbStatusRow(status: KbStatus(status), trailing: KbProfile(profile));

Widget _success(String text) => Builder(
  builder: (context) => KbStatus(
    text,
    icon: Icons.check_circle_outline,
    tint: kbColors(context).success,
  ),
);

/// Research A's after-insert status row: Inserted + "What I said" chip +
/// profile control (which, per #56 C, opens the tray; after an insert the tray
/// is "Redo with").
Widget _insertedRow({
  String status = 'Inserted',
  String profile = 'Dictation',
}) => KbStatusRow(
  globe: false,
  status: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _success(status),
      const SizedBox(width: 8),
      const KbChip('What I said', icon: Icons.record_voice_over_outlined),
    ],
  ),
  trailing: KbProfile(profile),
);

const _undoKey = KbKey(icon: Icons.undo, label: 'Undo', vertical: true);

Widget _listeningStatus(String text) => Builder(
  builder: (context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: kbColors(context).danger),
      const SizedBox(width: 8),
      Text(text, style: TextStyle(fontSize: 13, color: kbColors(context).text)),
    ],
  ),
);

/// Research A #53 B: Stop (danger) over Cancel, pane outlined in danger.
Widget _listeningBody(String committed, String pending, {String? hint}) =>
    Builder(
      builder: (context) {
        final c = kbColors(context);
        return KbPaneBody(
          outline: c.danger,
          pane: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.textTertiary),
                  ),
                ),
              KbLiveText(
                committed,
                pending: pending,
                maxLines: hint == null ? 4 : 3,
                fontSize: 17,
              ),
            ],
          ),
          top: const KbKey(
            icon: Icons.stop,
            label: 'Stop',
            style: KbKeyStyle.danger,
            vertical: true,
            iconSize: 22,
          ),
          bottom: const KbKey(icon: Icons.close, label: 'Cancel'),
        );
      },
    );

/// #58 B: a problem shown in the same pane (warning outline): title, the
/// words kept (or a detail line), and two stacked actions on the right.
Widget _problemBody({
  required IconData icon,
  required String title,
  String? words,
  String? detail,
  required Widget top,
  required Widget bottom,
}) => Builder(
  builder: (context) {
    final c = kbColors(context);
    return KbPaneBody(
      outline: c.warning,
      pane: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: c.warning),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (words != null) KbLiveText(words, maxLines: 3, fontSize: 15),
          if (detail != null)
            Text(
              detail,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
        ],
      ),
      top: top,
      bottom: bottom,
    );
  },
);

/// The in-keyboard profile tray (#56 option C, reused by #57 Redo with).
Widget _tray({
  required String title,
  String? note,
  String selected = 'Dictation',
  List<String> names = _profiles,
  int columns = 2,
}) => Builder(
  builder: (context) {
    final c = kbColors(context);
    return KbPanel(
      padding: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
              ),
              Icon(Icons.close, size: 18, color: c.textSecondary),
              const SizedBox(width: 4),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - (columns - 1) * 6) / columns;
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final name in names)
                      SizedBox(
                        width: w,
                        child: Container(
                          height: 36,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: name == selected ? c.accentSubtle : c.frame,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: c.text,
                                    fontWeight: name == selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (name == selected)
                                Icon(Icons.check, size: 16, color: c.text),
                              if (name == 'Email')
                                Icon(
                                  Icons.lock_outline,
                                  size: 14,
                                  color: c.textTertiary,
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.textTertiary),
              ),
            ),
        ],
      ),
    );
  },
);

const _ruleNote = 'Rule for this app: Chat. A pick here wins over the rule.';

final rbScenes = <String, RbScene>{
  // ---------------------------------------------------------------- #56
  '56a-today-cycle': (
    topic: '56',
    label: 'A · Today: profile in the status row (tap cycles, hold lists)',
    build: () => KbScene(
      label: 'A · Today: profile in the status row (tap cycles, hold lists)',
      keyboard: KbKeyboard(status: _readyRow()),
    ),
  ),
  '56b-chip-strip': (
    topic: '56',
    label: 'B · Chip strip in place of the status row',
    build: () => KbScene(
      label: 'B · Chip strip in place of the status row',
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: Row(
            children: const [
              KbPill('Dictation', selected: true),
              SizedBox(width: 6),
              KbPill('Chat'),
              SizedBox(width: 6),
              KbPill('Review'),
              SizedBox(width: 6),
              KbPill('More', trailing: Icons.expand_more),
            ],
          ),
        ),
        record: const KbKey(
          icon: Icons.mic,
          label: 'Record',
          caption: 'Ready',
          style: KbKeyStyle.accent,
          vertical: true,
          iconSize: 24,
        ),
      ),
    ),
  ),
  '56c-tray': (
    topic: '56',
    label: 'C · Profile opens a tray inside the keyboard (recommended)',
    build: () => KbScene(
      label: 'C · Profile opens a tray inside the keyboard (recommended)',
      keyboard: KbKeyboard(
        status: _readyRow(),
        overlay: _tray(title: 'Profile', note: _ruleNote),
      ),
    ),
  ),
  '56d-hold-record': (
    topic: '56',
    label: 'D · Hold Record, slide to a profile, release to speak',
    build: () => KbScene(
      label: 'D · Hold Record, slide to a profile, release to speak',
      keyboard: KbKeyboard(
        status: const KbStatusRow(
          status: KbStatus('Slide to a profile, release to speak'),
          globe: false,
        ),
        body: Builder(
          builder: (context) {
            final c = kbColors(context);
            return Stack(
              fit: StackFit.expand,
              children: [
                KbKeyboard.defaultBody(
                  record: const KbKey(
                    label: 'Dictation',
                    caption: 'release to speak',
                    style: KbKeyStyle.accent,
                    vertical: true,
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.raised,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(blurRadius: 12, color: Color(0x33000000)),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KbPill('Chat', height: 36),
                        SizedBox(width: 4),
                        KbPill('Dictation', selected: true, height: 36),
                        SizedBox(width: 4),
                        KbPill('ZH → EN', height: 36),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  ),
  '56e-listening': (
    topic: '56',
    label: 'C while listening: profile dimmed, no switching (as research A)',
    build: () => KbScene(
      label: 'C while listening: profile dimmed, no switching (as research A)',
      host: const KbHost(before: 'Sure! '),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: _listeningStatus('Listening · 0:07'),
          trailing: const KbProfile('Dictation', dimmed: true),
          globe: false,
        ),
        body: _listeningBody(
          'so um let us meet at three tomorrow',
          ' at the usual pl',
        ),
      ),
    ),
  ),
  '56f-tray-duo': (
    topic: '56',
    label: 'C on iPhone Duo unfolded (669 pt): three columns',
    build: () => KbScene(
      width: 669,
      label: 'C on iPhone Duo unfolded portrait (669 pt): three columns',
      host: const KbHost(width: 669),
      keyboard: KbKeyboard(
        width: 669,
        status: _readyRow(),
        overlay: _tray(title: 'Profile', columns: 3, note: _ruleNote),
      ),
    ),
  ),
  // ---------------------------------------------------------------- #57
  '57a-inserted': (
    topic: '57',
    label: 'A · After insert: Undo on Insert (recommended)',
    build: () => KbScene(
      label:
          'A · After insert (DESIGN exception): Undo on Insert (recommended)',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(status: _insertedRow(), insert: _undoKey),
    ),
  ),
  '57b-redo-tray': (
    topic: '57',
    label: 'A · Redo: tap the profile → same words, another profile',
    build: () => KbScene(
      label: 'A · Redo: tap the profile → same words, another profile',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: _insertedRow(),
        overlay: _tray(
          title: 'Redo with',
          names: const ['Dictation', 'Chat', 'ZH → EN', 'Email'],
          note: 'Replaces the text just inserted (KB7). No new recording.',
        ),
      ),
    ),
  ),
  '57c-redone': (
    topic: '57',
    label: 'A · After Redo with Chat: replaced in place',
    build: () => KbScene(
      label: 'A · After Redo with Chat: replaced in place, Undo still there',
      host: const KbHost(
        before: 'Sure! ',
        inserted: 'Meet at 3 tomorrow, usual place? ',
      ),
      keyboard: KbKeyboard(
        status: _insertedRow(status: 'Replaced', profile: 'Chat'),
        insert: _undoKey,
      ),
    ),
  ),
  '57d-review-pane': (
    topic: '57',
    label: 'B · Review before insert (auto-commit off, e.g. Review)',
    build: () => KbScene(
      label: 'B · Review before insert (auto-commit off, e.g. Review)',
      host: const KbHost(before: 'Sure! '),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: _success('Polished'),
          trailing: const KbProfile('Review'),
          globe: false,
        ),
        body: const KbPaneBody(
          pane: KbLiveText(_polished, maxLines: 4, fontSize: 17),
          top: KbKey(
            icon: Icons.input,
            label: 'Insert',
            style: KbKeyStyle.accent,
            vertical: true,
          ),
          bottom: KbKey(icon: Icons.close, label: 'Discard'),
        ),
      ),
    ),
  ),
  '57e-add': (
    topic: '57',
    label: 'Later · Add: keep talking, polished together with the first',
    build: () => KbScene(
      label: 'Later · Add: keep talking, polished together with the first',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: _listeningStatus('Adding · 0:04'),
          trailing: const KbProfile('Dictation', dimmed: true),
          globe: false,
        ),
        body: _listeningBody(
          'and bring the slides',
          ' and the printed',
          hint: 'Adds to the text above',
        ),
      ),
    ),
  ),
  '57f-added': (
    topic: '57',
    label: 'Later · After Add: one polished text replaces the first',
    build: () => KbScene(
      label: 'Later · After Add: one polished text replaces the first',
      host: const KbHost(
        before: 'Sure! ',
        inserted:
            'Let’s meet at 3 tomorrow at the usual place – please bring the slides and the printed agenda. ',
      ),
      keyboard: KbKeyboard(
        status: _insertedRow(status: 'Updated'),
        insert: _undoKey,
      ),
    ),
  ),
  // ---------------------------------------------------------------- #58
  '58a-no-key': (
    topic: '58',
    label: 'Before the tap: Record says where it goes (no key)',
    build: () => KbScene(
      label: 'Before the tap: Record says where it goes (no key)',
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            status: KbStatus(
              'Add a Soniox key in Shinsoku',
              icon: Icons.key_outlined,
              tint: kbColors(context).warning,
            ),
          ),
        ),
        record: const KbKey(
          icon: Icons.north_east,
          label: 'Open Shinsoku',
          caption: 'to add a key',
          style: KbKeyStyle.accent,
          vertical: true,
          iconSize: 22,
        ),
      ),
    ),
  ),
  '58b-drop': (
    topic: '58',
    label: 'B · Connection lost: the pane keeps the words (recommended)',
    build: () => KbScene(
      label: 'B · Connection lost: the pane keeps the words (recommended)',
      host: const KbHost(before: 'Sure! '),
      keyboard: KbKeyboard(
        status: const KbStatusRow(
          status: KbStatus('Stopped'),
          trailing: KbProfile('Dictation'),
          globe: false,
        ),
        body: _problemBody(
          icon: Icons.wifi_off,
          title: 'Connection lost',
          words: 'so um let us meet at three tomorrow at the usual',
          top: const KbKey(
            icon: Icons.input,
            label: 'Insert',
            style: KbKeyStyle.accent,
            vertical: true,
          ),
          bottom: const KbKey(icon: Icons.refresh, label: 'Retry'),
        ),
      ),
    ),
  ),
  '58c-polish-failed': (
    topic: '58',
    label: 'A · Status only: polish failed, words as said went in',
    build: () => KbScene(
      label: 'A · Status only: polish failed, words as said went in',
      host: const KbHost(before: 'Sure! ', inserted: _said),
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            globe: false,
            status: KbStatus(
              'Inserted as said · polish quota used up',
              icon: Icons.error_outline,
              tint: kbColors(context).warning,
            ),
            trailing: const KbPill('Retry', icon: Icons.refresh, accent: true),
          ),
        ),
        insert: _undoKey,
      ),
    ),
  ),
  '58d-offline-ondevice': (
    topic: '58',
    label: 'Offline: on-device recognition takes over (K8)',
    build: () => KbScene(
      label: 'Offline: on-device recognition takes over (K8)',
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            status: KbStatus(
              'Offline · on this iPhone, no polish',
              icon: Icons.cloud_off,
              tint: kbColors(context).warning,
            ),
            trailing: const KbProfile('Dictation'),
          ),
        ),
      ),
    ),
  ),
  '58e-key-rejected': (
    topic: '58',
    label: 'B · Key rejected after start (recording saved)',
    build: () => KbScene(
      label: 'B · Key rejected after start (recording saved)',
      keyboard: KbKeyboard(
        status: const KbStatusRow(status: KbStatus('Stopped'), globe: false),
        body: _problemBody(
          icon: Icons.key_off_outlined,
          title: 'Key not accepted',
          detail:
              'Soniox rejected the key. Your recording is saved; fix the key in Shinsoku and '
              'try it again there.',
          top: const KbKey(
            icon: Icons.north_east,
            label: 'Open app',
            style: KbKeyStyle.accent,
            vertical: true,
          ),
          bottom: const KbKey(label: 'Dismiss'),
        ),
      ),
    ),
  ),
  '58f-opening-app': (
    topic: '58',
    label: 'Fallback: microphone did not start, opening the app',
    build: () => KbScene(
      label: 'Fallback: microphone did not start, opening the app',
      keyboard: KbKeyboard(
        status: const KbStatusRow(
          status: KbStatus(
            'Microphone did not start · opening Shinsoku',
            icon: Icons.north_east,
          ),
        ),
        record: const KbKey(
          icon: Icons.north_east,
          label: 'Opening…',
          style: KbKeyStyle.subtle,
          vertical: true,
          iconSize: 22,
        ),
      ),
    ),
  ),
};
