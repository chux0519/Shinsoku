// Research B (kb-inline-01) mockup scenes: #56 profile switching, #57 edit /
// redo / continue speaking, #58 errors / offline / no key. Each scene is one
// option or state on an iPhone 17 keyboard (402 × 226 pt), with a fake host
// field above when the inserted text matters. Sample text is invented.
import 'package:flutter/material.dart';

import 'rb_keyboard_kit.dart';

typedef RbScene = ({String topic, String label, Widget Function() build});

const _profiles = ['Dictation', 'Chat', 'Review', 'ZH → EN', 'Email'];

Widget _profilePill(String name, {bool menu = false}) =>
    KbPill(name, icon: Icons.tune, trailing: menu ? Icons.expand_more : null);

Widget _readyRow({String status = 'Ready', String profile = 'Dictation'}) =>
    KbStatusRow(
      status: KbStatus(status),
      trailing: _profilePill(profile, menu: true),
    );

/// The in-keyboard profile tray (#56 option C, reused by #57 Redo).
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

/// Recording state of the Record key: danger fill, Stop.
const _stopKey = KbKey(
  icon: Icons.stop,
  label: 'Stop',
  style: KbKeyStyle.danger,
  vertical: true,
  iconSize: 24,
);

Widget _listeningStatus(String text) => Builder(
  builder: (context) =>
      KbStatus(text, icon: Icons.circle, tint: kbColors(context).danger),
);

/// Body while listening: live words over a narrower main row.
Widget _listeningBody(String committed, String pending, {String? hint}) =>
    Builder(
      builder: (context) {
        final c = kbColors(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hint != null)
                      Text(
                        hint,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12, color: c.textTertiary),
                      ),
                    KbLiveText(
                      committed,
                      pending: pending,
                      maxLines: hint == null ? 2 : 1,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  Expanded(
                    flex: 3,
                    child: KbKey(icon: Icons.close, label: 'Cancel'),
                  ),
                  SizedBox(width: kbSpacing),
                  Expanded(flex: 5, child: _stopKey),
                  SizedBox(width: kbSpacing),
                  Expanded(
                    flex: 2,
                    child: KbKey(icon: Icons.backspace_outlined),
                  ),
                ],
              ),
            ),
            const SizedBox(height: kbSpacing),
            SizedBox(height: 40, child: KbKeyboard.editRow()),
          ],
        );
      },
    );

/// An error / result card over the rows (#58 option B).
Widget _card({
  required IconData icon,
  required String title,
  String? words,
  String? detail,
  required List<Widget> actions,
  bool warning = true,
}) => Builder(
  builder: (context) {
    final c = kbColors(context);
    final tint = warning ? c.warning : c.danger;
    return KbPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: tint),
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
              Icon(Icons.close, size: 18, color: c.textSecondary),
            ],
          ),
          if (detail != null) ...[
            const SizedBox(height: 4),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
          ],
          if (words != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: c.frame,
                borderRadius: BorderRadius.circular(8),
              ),
              child: KbLiveText(words, maxLines: 2, fontSize: 13),
            ),
          ],
          const Spacer(),
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: kbSpacing),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  },
);

const _said = 'Let us meet at three tomorrow at the usual place. ';
const _polished = 'Let’s meet at 3 tomorrow at the usual place. ';

final rbScenes = <String, RbScene>{
  // ---------------------------------------------------------------- #56
  '56a-today-cycle': (
    topic: '56',
    label: 'A · Today: pill in the status row (tap cycles, hold lists)',
    build: () => KbScene(
      label: 'A · Today: pill in the status row (tap cycles, hold lists)',
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: const KbStatus('Ready'),
          trailing: _profilePill('Dictation'),
        ),
      ),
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
    label: 'C · Pill opens a tray inside the keyboard (recommended)',
    build: () => KbScene(
      label: 'C · Pill opens a tray inside the keyboard (recommended)',
      keyboard: KbKeyboard(
        status: _readyRow(),
        overlay: _tray(
          title: 'Polish with',
          note: 'Rule for this app: Chat. A pick here wins over the rule.',
        ),
      ),
    ),
  ),
  '56d-hold-record': (
    topic: '56',
    label: 'D · Hold Record, slide to a profile, release to speak',
    build: () => KbScene(
      label: 'D · Hold Record, slide to a profile, release to speak',
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: const KbStatus('Slide to a profile, release to speak'),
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
                    iconSize: 24,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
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
  '56e-tray-recording': (
    topic: '56',
    label:
        'C while listening: the pill still switches (polish runs after Stop)',
    build: () => KbScene(
      label: 'C while listening: switch before Stop',
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: _listeningStatus('Listening · 0:07'),
          trailing: _profilePill('Chat', menu: true),
          globe: false,
        ),
        body: _listeningBody(
          'Let us meet at three tomorrow',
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
        overlay: _tray(
          title: 'Polish with',
          columns: 3,
          note: 'Rule for this app: Chat. A pick here wins over the rule.',
        ),
      ),
    ),
  ),
  // ---------------------------------------------------------------- #57
  '57a-fix-row': (
    topic: '57',
    label: 'A · Fix row after insert (recommended)',
    build: () => KbScene(
      label: 'A · Fix row after insert (recommended)',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            globe: false,
            status: KbStatus(
              'Inserted',
              icon: Icons.check_circle_outline,
              tint: kbColors(context).success,
            ),
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KbPill('Undo', icon: Icons.undo, accent: true),
                KbPill('Redo', icon: Icons.refresh, accent: true),
                KbPill('Add', icon: Icons.add, accent: true),
              ],
            ),
          ),
        ),
        record: const KbKey(
          icon: Icons.mic,
          label: 'Record',
          style: KbKeyStyle.accent,
          vertical: true,
          iconSize: 24,
        ),
      ),
    ),
  ),
  '57b-review-pane': (
    topic: '57',
    label: 'B · Review before insert',
    build: () => KbScene(
      label: 'B · Review before insert',
      host: const KbHost(before: 'Sure! '),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: const KbStatus('Polished · Dictation', icon: Icons.notes),
          trailing: const KbPill('As said', accent: true),
          globe: false,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: KbPanel(
                padding: 8,
                child: const KbLiveText(_polished, maxLines: 3),
              ),
            ),
            const SizedBox(height: kbSpacing),
            const SizedBox(
              height: 48,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 2, child: KbKey(icon: Icons.close)),
                  SizedBox(width: kbSpacing),
                  Expanded(
                    flex: 3,
                    child: KbKey(icon: Icons.refresh, label: 'Redo'),
                  ),
                  SizedBox(width: kbSpacing),
                  Expanded(
                    flex: 3,
                    child: KbKey(icon: Icons.add, label: 'Add'),
                  ),
                  SizedBox(width: kbSpacing),
                  Expanded(
                    flex: 4,
                    child: KbKey(
                      icon: Icons.input,
                      label: 'Insert',
                      style: KbKeyStyle.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  '57c-undo-key': (
    topic: '57',
    label: 'C · Minimal: Insert key turns into Undo',
    build: () => KbScene(
      label: 'C · Minimal: Insert key turns into Undo',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            status: KbStatus(
              'Inserted',
              icon: Icons.check_circle_outline,
              tint: kbColors(context).success,
            ),
            trailing: _profilePill('Dictation', menu: true),
          ),
        ),
        insert: const KbKey(icon: Icons.undo, label: 'Undo', vertical: true),
      ),
    ),
  ),
  '57d-redo-tray': (
    topic: '57',
    label: 'A · Redo: same words, another profile',
    build: () => KbScene(
      label: 'A · Redo: same words, another profile (no new recording)',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            globe: false,
            status: KbStatus(
              'Inserted',
              icon: Icons.check_circle_outline,
              tint: kbColors(context).success,
            ),
          ),
        ),
        overlay: _tray(
          title: 'Redo with',
          names: const ['As said', 'Dictation', 'Chat', 'ZH → EN'],
          note: 'Replaces the text just inserted. Uses what you said.',
        ),
      ),
    ),
  ),
  '57e-continue': (
    topic: '57',
    label: 'A · Add: keep talking into the same text',
    build: () => KbScene(
      label: 'A · Add: keep talking into the same text',
      host: const KbHost(before: 'Sure! ', inserted: _polished),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: _listeningStatus('Adding · 0:04'),
          trailing: _profilePill('Dictation', menu: true),
          globe: false,
        ),
        body: _listeningBody(
          'Bring the slides',
          ' and the printed',
          hint: 'Polished together with the text above',
        ),
      ),
    ),
  ),
  '57f-replaced': (
    topic: '57',
    label: 'A · After Add: one polished text replaces the first',
    build: () => KbScene(
      label: 'A · After Add: one polished text replaces the first',
      host: const KbHost(
        before: 'Sure! ',
        inserted:
            'Let’s meet at 3 tomorrow at the usual place – please bring the slides and the printed agenda. ',
      ),
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            globe: false,
            status: KbStatus(
              'Updated',
              icon: Icons.check_circle_outline,
              tint: kbColors(context).success,
            ),
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KbPill('Undo', icon: Icons.undo, accent: true),
                KbPill('Redo', icon: Icons.refresh, accent: true),
                KbPill('Add', icon: Icons.add, accent: true),
              ],
            ),
          ),
        ),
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
  '58b-drop-card': (
    topic: '58',
    label: 'B · Card: connection lost mid-dictation (words kept)',
    build: () => KbScene(
      label: 'B · Card: connection lost mid-dictation (recommended)',
      host: const KbHost(before: 'Sure! '),
      keyboard: KbKeyboard(
        status: KbStatusRow(
          status: const KbStatus('Stopped'),
          trailing: _profilePill('Dictation'),
          globe: false,
        ),
        overlay: _card(
          icon: Icons.wifi_off,
          title: 'Connection lost',
          words: 'Let us meet at three tomorrow at the usual',
          actions: const [
            KbKey(icon: Icons.refresh, label: 'Try again'),
            KbKey(icon: Icons.input, label: 'Insert', style: KbKeyStyle.accent),
          ],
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
      ),
    ),
  ),
  '58d-offline-ondevice': (
    topic: '58',
    label: 'Offline: on-device recognition takes over',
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
            trailing: _profilePill('Dictation'),
          ),
        ),
      ),
    ),
  ),
  '58e-key-rejected': (
    topic: '58',
    label: 'B · Card: key rejected after start (recording saved)',
    build: () => KbScene(
      label: 'B · Card: key rejected after start (recording saved)',
      keyboard: KbKeyboard(
        status: KbStatusRow(status: const KbStatus('Stopped'), globe: false),
        overlay: _card(
          icon: Icons.key_off_outlined,
          title: 'Soniox did not accept the key',
          detail:
              'Your recording is saved. Fix the key in Shinsoku, then try it again there.',
          actions: const [
            KbKey(label: 'Dismiss'),
            KbKey(
              icon: Icons.north_east,
              label: 'Open Shinsoku',
              style: KbKeyStyle.accent,
            ),
          ],
        ),
      ),
    ),
  ),
  '58f-opening-app': (
    topic: '58',
    label: 'Fallback: mic not ready, the tap opens the app',
    build: () => KbScene(
      label: 'Fallback: microphone did not start, opening the app',
      keyboard: KbKeyboard(
        status: Builder(
          builder: (context) => KbStatusRow(
            status: KbStatus(
              'Microphone did not start · opening Shinsoku',
              icon: Icons.north_east,
              tint: kbColors(context).textSecondary,
            ),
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
