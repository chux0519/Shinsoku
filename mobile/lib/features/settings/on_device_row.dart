import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// kb-inline-01 K8: Settings › Recognition › "On this iPhone". On = the
/// speech provider is iOS on-device recognition (no key). Disabled with
/// "Needs iOS 26" below iOS 26 (no older-API path, coordinator decision
/// 2026-12-06). When the language is not on the phone yet, a status line
/// offers the one-time download; the keyboard can use on-device only after
/// it (it reads the installed list from the App Group).
class OnDeviceRow extends StatefulWidget {
  const OnDeviceRow({
    required this.selected,
    required this.onChanged,
    required this.localeId,
    required this.polishKeyPresent,
    this.preview,
    this.previewName,
    this.speech,
    super.key,
  });

  final bool selected;
  final ValueChanged<bool> onChanged;

  /// The locale recognition uses (`onDeviceLocaleId`).
  final String localeId;

  /// A Bailian key is saved: polishing still works with on-device.
  final bool polishKeyPresent;

  /// Host renders / tests: show this state instead of asking the platform.
  final OnDeviceState? preview;

  /// Host renders / tests: the language name iOS would give.
  final String? previewName;

  /// Defaults to [OnDeviceSpeech.instance].
  final OnDeviceSpeech? speech;

  @override
  State<OnDeviceRow> createState() => _OnDeviceRowState();
}

class _OnDeviceRowState extends State<OnDeviceRow> {
  OnDeviceState? _state;
  String? _name;
  double? _progress;
  var _failed = false;

  OnDeviceSpeech get _speech => widget.speech ?? OnDeviceSpeech.instance;

  @override
  void initState() {
    super.initState();
    _state = widget.preview;
    if (widget.preview == null) unawaited(_refresh());
  }

  @override
  void didUpdateWidget(covariant OnDeviceRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localeId != widget.localeId && widget.preview == null) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    final state = await _speech.status(widget.localeId);
    final name = await _speech.displayName(widget.localeId);
    if (mounted) {
      setState(() {
        _state = state;
        _name = name;
      });
    }
  }

  Future<void> _download() async {
    setState(() {
      _state = OnDeviceState.downloading;
      _progress = 0;
      _failed = false;
    });
    try {
      final state = await _speech.install(
        widget.localeId,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) setState(() => _state = state);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
      await _refresh();
    }
  }

  String _subtitle(AppLocalizations l) {
    final language = _name ?? widget.previewName ?? widget.localeId;
    return switch (_state) {
      null => l.settingsLoading,
      OnDeviceState.needsIos26 => l.settingsOnDeviceNeedsIos26,
      OnDeviceState.unavailable => l.settingsOnDeviceUnavailable,
      OnDeviceState.unsupportedLocale => l.settingsOnDeviceUnsupported(
        language,
      ),
      OnDeviceState.notInstalled => l.settingsOnDeviceNeedsDownload(language),
      OnDeviceState.downloading => l.settingsOnDeviceDownloading(
        language,
        ((_progress ?? 0) * 100).round(),
      ),
      OnDeviceState.installed => l.settingsOnDeviceReady(language),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = _state;
    final usable =
        state == OnDeviceState.installed ||
        state == OnDeviceState.notInstalled ||
        state == OnDeviceState.downloading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SkListRow.toggle(
          leading: Icons.phone_iphone_rounded,
          title: l.settingsOnDeviceTitle,
          subtitle: _subtitle(l),
          value: widget.selected,
          // Always possible to turn it off; on only where it can work.
          onChanged: widget.selected || usable ? widget.onChanged : null,
        ),
        if (widget.selected && state == OnDeviceState.notInstalled)
          SkSectionBody(
            child: _Note(
              text: _failed
                  ? l.settingsOnDeviceDownloadFailed
                  : l.settingsOnDeviceDownloadHint,
              icon: _failed
                  ? Icons.error_outline_rounded
                  : Icons.download_rounded,
              tone: _failed ? SkTone.warning : SkTone.neutral,
              actionLabel: l.settingsOnDeviceDownload,
              onAction: _download,
            ),
          ),
        if (widget.selected &&
            state == OnDeviceState.installed &&
            !widget.polishKeyPresent)
          SkSectionBody(
            child: _Note(
              text: l.settingsOnDeviceNoPolish,
              icon: Icons.info_outline_rounded,
            ),
          ),
      ],
    );
  }
}

/// A footnote under the row (review of #70: secondary type, regular weight,
/// text-secondary; the status colour only on the icon), with an optional
/// text action.
class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    required this.icon,
    this.tone = SkTone.neutral,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final SkTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final iconSize = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.5).scale(16);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon,
              size: iconSize,
              color: tone == SkTone.neutral ? c.textSecondary : c.tone(tone),
            ),
          ),
          const SizedBox(width: SkSpace.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: SkType.secondary.copyWith(color: c.textSecondary),
                ),
                if (actionLabel != null && onAction != null)
                  Transform.translate(
                    offset: const Offset(-12, 0),
                    child: SkButton.text(
                      label: actionLabel!,
                      onPressed: onAction,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
