import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/song.dart';
import '../theme/app_theme.dart';

Future<int?> showNumberKeypad(
  BuildContext context, {
  required List<SongSummary> allSongs,
  required bool asDialog,
}) {
  if (asDialog) {
    return showDialog<int>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _NumberKeypadContent(allSongs: allSongs),
          ),
        ),
      ),
    );
  }

  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: _NumberKeypadContent(allSongs: allSongs),
      ),
    ),
  );
}

class _NumberKeypadContent extends StatefulWidget {
  const _NumberKeypadContent({required this.allSongs});

  final List<SongSummary> allSongs;

  @override
  State<_NumberKeypadContent> createState() => _NumberKeypadContentState();
}

class _NumberKeypadContentState extends State<_NumberKeypadContent> {
  final FocusNode _focusNode = FocusNode();
  String _input = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  int? get _parsedNumber => int.tryParse(_input);

  bool get _isValidRange {
    final n = _parsedNumber;
    return n != null && n >= 1 && n <= 300;
  }

  SongSummary? get _previewSong {
    final n = _parsedNumber;
    if (n == null || n < 1 || n > 300) return null;
    for (final s in widget.allSongs) {
      if (s.nomor == n) return s;
    }
    return null;
  }

  void _appendDigit(String digit) {
    if (_input.length >= 3) return;
    if (_input.isEmpty && digit == '0') return;
    setState(() => _input += digit);
  }

  void _backspace() {
    if (_input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  void _clear() {
    if (_input.isEmpty) return;
    setState(() => _input = '');
  }

  void _submit() {
    if (_isValidRange) {
      Navigator.of(context).pop(_parsedNumber);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      _backspace();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _submit();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    final char = event.character;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      _appendDigit(char);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final preview = _previewSong;
    final parsed = _parsedNumber;
    final outOfRange = parsed != null && (parsed < 1 || parsed > 300);

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Lompat Nomor Lagu',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '1–300',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: outOfRange ? p.accent : p.border,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  _input.isEmpty ? '—' : _input,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: outOfRange ? p.accent : p.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  outOfRange
                      ? 'Nomor harus di antara 1 sampai 300'
                      : (preview != null
                            ? preview.judul
                            : 'Ketik nomor lagu untuk pratinjau'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: preview != null
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: outOfRange
                        ? p.accent
                        : (preview != null ? p.textPrimary : p.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ]) ...[
            Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _KeypadKey(
                      label: row[i],
                      onTap: () => _appendDigit(row[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: _KeypadKey(
                  label: 'Hapus',
                  onTap: _backspace,
                  onLongPress: _clear,
                  isSecondary: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KeypadKey(
                  label: '0',
                  onTap: () => _appendDigit('0'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _isValidRange ? _submit : null,
                    child: const Text('Buka'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.isSecondary = false,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSecondary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return SizedBox(
      height: 48,
      child: Material(
        color: p.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: p.border, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isSecondary ? 13.5 : 18,
                fontWeight: FontWeight.w600,
                color: isSecondary ? p.textSecondary : p.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
