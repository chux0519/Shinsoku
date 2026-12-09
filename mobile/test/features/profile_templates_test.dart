import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/settings/profile_chooser_sheet.dart';
import 'package:shinsoku_mobile/features/settings/profile_editor_sheet.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/pro_entitlement.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../support/l10n.dart';

final _ja = translationTargets.firstWhere((t) => t.endonym == '日本語');

const _original = VoiceProfile(
  id: 'profile_example',
  name: 'Example notes',
  intent: 'Bullet points',
  commitSuffix: CommitSuffix.newline,
  autoCommit: false,
);

/// A host that opens [open] from a button and records what it returned.
class _Host extends StatefulWidget {
  const _Host({required this.pro, required this.open});
  final ProEntitlement pro;
  final Future<Object?> Function(BuildContext) open;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Object? result = 'unset';

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    theme: buildSkTheme(Brightness.light),
    builder: (context, child) =>
        ProScope(entitlement: widget.pro, child: child!),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            key: const ValueKey('open'),
            onPressed: () async {
              final r = await widget.open(context);
              setState(() => result = r);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

Future<_HostState> _pump(
  WidgetTester tester,
  Future<Object?> Function(BuildContext) open, {
  bool pro = true,
}) async {
  tester.view.physicalSize = const Size(402, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _Host(
      pro: FakeProEntitlement(owned: pro),
      open: open,
    ),
  );
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
  return tester.state<_HostState>(find.byType(_Host));
}

void main() {
  group('translation targets', () {
    test('every prompt names its target and has no placeholder left', () {
      expect(translationTargets, hasLength(9));
      for (final t in translationTargets) {
        final intent = translateToIntent(t);
        expect(intent, isNot(contains('{')), reason: t.endonym);
        expect(intent, isNot(contains('}')), reason: t.endonym);
        expect(intent, contains(t.english), reason: t.endonym);
      }
      expect(
        translationTargets.where((t) => t.endonym.contains('中')),
        hasLength(1),
      );
      expect(
        translationTargets.firstWhere((t) => t.endonym == '中文').english,
        'Simplified Chinese',
      );
    });

    test('suffix: Latin targets Space, zh / ja / ko Nothing', () {
      final p = translateToProfile(en, _ja);
      expect(p.commitSuffix, CommitSuffix.none);
      expect(p.autoCommit, isTrue);
      expect(p.name, 'To 日本語');
      expect(
        translateToProfile(en, translationTargets.last).commitSuffix,
        CommitSuffix.space,
      );
    });

    test('list description of an unchanged translate profile', () {
      final p = translateToProfile(en, _ja);
      expect(profileListDescription(en, p), 'Translate speech into 日本語');
      expect(profileListDescription(en, p.copyWith(intent: 'Other')), 'Other');
    });
  });

  group('chooser', () {
    testWidgets('Blank returns blank; Translate shows targets then picks', (
      tester,
    ) async {
      final host = await _pump(tester, (c) => showProfileChooser(c));
      expect(find.text(en.profileBlankTitle), findsOneWidget);
      expect(find.text(en.profileTranslateTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-choice-translate')));
      await tester.pumpAndSettle();
      for (final t in translationTargets) {
        expect(find.text(t.endonym), findsOneWidget);
      }
      await tester.tap(find.text('日本語'));
      await tester.pumpAndSettle();
      expect((host.result as ProfileChoice).target?.english, 'Japanese');
    });

    testWidgets('Blank and Cancel', (tester) async {
      var host = await _pump(tester, (c) => showProfileChooser(c));
      await tester.tap(find.byKey(const ValueKey('profile-choice-blank')));
      await tester.pumpAndSettle();
      expect((host.result as ProfileChoice).target, isNull);
      host = await _pump(tester, (c) => showProfileChooser(c));
      await tester.tap(find.text(en.commonCancel));
      await tester.pumpAndSettle();
      expect(host.result, isNull);
    });
  });

  group('new profile prefilled', () {
    testWidgets('Save returns one new profile with a fresh id', (tester) async {
      final prefill = translateToProfile(en, _ja);
      final host = await _pump(
        tester,
        (c) => showProfileEditor(c, prefill: prefill),
      );
      expect(find.text(en.profileNewTitle), findsOneWidget);
      expect(find.text('To 日本語'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      final saved = (host.result as ProfileEditResult).profile!;
      expect(saved.name, 'To 日本語');
      expect(saved.intent, prefill.intent);
      expect(saved.commitSuffix, CommitSuffix.none);
      expect(saved.autoCommit, isTrue);
      expect(saved.id, startsWith('profile_'));
    });

    testWidgets('Cancel stores nothing', (tester) async {
      final host = await _pump(
        tester,
        (c) => showProfileEditor(
          c,
          prefill: translateToProfile(en, translationTargets[0]),
        ),
      );
      await tester.tap(find.text(en.commonCancel));
      await tester.pumpAndSettle();
      expect(host.result, isNull);
    });
  });

  group('duplicate', () {
    testWidgets('returns a duplicate request; the original is untouched', (
      tester,
    ) async {
      final host = await _pump(
        tester,
        (c) => showProfileEditor(c, profile: _original, canDelete: true),
      );
      await tester.tap(find.byKey(const ValueKey('profile-duplicate')));
      await tester.pumpAndSettle();
      final r = host.result as ProfileEditResult;
      expect(r.duplicate, isTrue);
      expect(r.profile, isNull);
      expect(r.delete, isFalse);
    });

    testWidgets('the prefill keeps fields, saves with a new id', (
      tester,
    ) async {
      final copy = _original.copyWith(name: en.profileCopyName(_original.name));
      expect(copy.name, 'Example notes copy');
      final host = await _pump(
        tester,
        (c) => showProfileEditor(c, prefill: copy),
      );
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      final saved = (host.result as ProfileEditResult).profile!;
      expect(saved.id, isNot(_original.id));
      expect(saved.name, 'Example notes copy');
      expect(saved.intent, _original.intent);
      expect(saved.commitSuffix, _original.commitSuffix);
      expect(saved.autoCommit, _original.autoCommit);
    });

    testWidgets('without Pro: opens the Pro sheet, nothing returned', (
      tester,
    ) async {
      final host = await _pump(
        tester,
        (c) => showProfileEditor(c, profile: _original),
        pro: false,
      );
      await tester.tap(find.byKey(const ValueKey('profile-duplicate')));
      await tester.pumpAndSettle();
      expect(find.byType(SkProSheet), findsOneWidget);
      expect(host.result, 'unset');
    });
  });
}
