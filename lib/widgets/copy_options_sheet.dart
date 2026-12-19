import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/copy_formatter.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';

Future<void> showSlideCopyDialog(
  BuildContext context, {
  required Song song,
  required bool initialIncludeTitle,
  required bool initialIncludeAmen,
  required ValueChanged<bool> onIncludeTitleChanged,
  required ValueChanged<bool> onIncludeAmenChanged,
  required ValueChanged<String> onCopied,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _SlideCopyDialog(
      song: song,
      initialIncludeTitle: initialIncludeTitle,
      initialIncludeAmen: initialIncludeAmen,
      onIncludeTitleChanged: onIncludeTitleChanged,
      onIncludeAmenChanged: onIncludeAmenChanged,
      onCopied: onCopied,
    ),
  );
}

class _SlideCopyDialog extends StatefulWidget {
  const _SlideCopyDialog({
    required this.song,
    required this.initialIncludeTitle,
    required this.initialIncludeAmen,
    required this.onIncludeTitleChanged,
    required this.onIncludeAmenChanged,
    required this.onCopied,
  });

  final Song song;
  final bool initialIncludeTitle;
  final bool initialIncludeAmen;
  final ValueChanged<bool> onIncludeTitleChanged;
  final ValueChanged<bool> onIncludeAmenChanged;
  final ValueChanged<String> onCopied;

  @override
  State<_SlideCopyDialog> createState() => _SlideCopyDialogState();
}

class _SlideCopyDialogState extends State<_SlideCopyDialog> {
  late bool _includeTitle = widget.initialIncludeTitle;
  late bool _includeAmen = widget.initialIncludeAmen;

  Future<void> _copyAndClose() async {
    final formatted = CopyFormatter.formatSlide(
      widget.song,
      includeTitle: _includeTitle,
      includeAmen: _includeAmen,
    );
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onCopied('Format slide disalin');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasAmen =
        widget.song.hasAmen && (widget.song.amenText?.isNotEmpty ?? false);

    return AlertDialog(
      title: Text(
        'Salin Format Slide',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tanpa nomor bait, setiap bait dipisah satu baris kosong agar siap ditempel ke slide proyektor.',
            style: TextStyle(fontSize: 13, color: p.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Sertakan judul lagu',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
            value: _includeTitle,
            activeTrackColor: p.accent,
            onChanged: (value) {
              setState(() => _includeTitle = value);
              widget.onIncludeTitleChanged(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Sertakan ${widget.song.amenText ?? 'Amen'}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: hasAmen ? p.textPrimary : p.textSecondary,
              ),
            ),
            subtitle: hasAmen
                ? null
                : Text(
                    'Lagu ini tidak memiliki penutup Amen terpisah',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
            value: hasAmen && _includeAmen,
            activeTrackColor: p.accent,
            onChanged: hasAmen
                ? (value) {
                    setState(() => _includeAmen = value);
                    widget.onIncludeAmenChanged(value);
                  }
                : null,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _copyAndClose,
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text('Salin Slide'),
        ),
      ],
    );
  }
}
