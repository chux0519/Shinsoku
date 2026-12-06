import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/keyboard_record_setting.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// Settings › Keyboard › "Record inside the keyboard" (kb-inline-01 K5a, the
/// kill switch, default on). Off: every Record tap in the keyboard opens the
/// app, as before kb-inline-01 (KB1).
class RecordInKeyboardRow extends StatefulWidget {
  const RecordInKeyboardRow({this.setting, this.initialValue, super.key});

  /// Null = the App Group store over the platform channel.
  final KeyboardRecordSetting? setting;

  /// Shown until the stored value loads (host renders pass it to skip the
  /// load).
  final bool? initialValue;

  @override
  State<RecordInKeyboardRow> createState() => _RecordInKeyboardRowState();
}

class _RecordInKeyboardRowState extends State<RecordInKeyboardRow> {
  late final KeyboardRecordSetting _setting =
      widget.setting ?? KeyboardRecordSetting();
  late bool _value = widget.initialValue ?? KeyboardRecordSetting.defaultValue;

  @override
  void initState() {
    super.initState();
    if (widget.initialValue == null) {
      _setting.load().then((value) {
        if (mounted && value != _value) setState(() => _value = value);
      });
    }
  }

  Future<void> _changed(bool value) async {
    setState(() => _value = value);
    final saved = await _setting.save(value);
    if (!saved && mounted && widget.setting != null) {
      // A test store that refuses keeps the old value visible.
      setState(() => _value = !value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SkListRow.toggle(
      leading: Icons.mic_none_outlined,
      title: l.settingsRecordInKeyboard,
      subtitle: l.settingsRecordInKeyboardSubtitle,
      value: _value,
      onChanged: _changed,
    );
  }
}
