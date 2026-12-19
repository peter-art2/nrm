import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_preferences.dart';
import '../data/copy_formatter.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import 'copy_options_sheet.dart';
import 'theme_mode_menu.dart';

class SongDetailView extends StatelessWidget {
  const SongDetailView({
    super.key,
    required this.song,
    required this.lyricFontSize,
    required this.themeMode,
    required this.slideIncludeTitle,
    required this.slideIncludeAmen,
    required this.onToggleFavorite,
    required this.onFontSizeChanged,
    required this.onThemeModeChanged,
    required this.onSlideIncludeTitleChanged,
    required this.onSlideIncludeAmenChanged,
    this.showBackButton = false,
  });

  final Song song;
  final double lyricFontSize;
  final ThemeMode themeMode;
  final bool slideIncludeTitle;
  final bool slideIncludeAmen;
  final VoidCallback onToggleFavorite;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onSlideIncludeTitleChanged;
  final ValueChanged<bool> onSlideIncludeAmenChanged;
  final bool showBackButton;

  void _showSnack(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  Future<void> _copySingleVerse(BuildContext context, SongVerse verse) async {
    await Clipboard.setData(
      ClipboardData(text: CopyFormatter.formatSingleVerse(verse)),
    );
    if (!context.mounted) return;
    final label = verse.isReff ? 'Reff' : 'Bait ${verse.label}';
    _showSnack(context, '$label disalin');
  }

  Future<void> _copyAll(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: CopyFormatter.formatAllVerses(song)),
    );
    if (!context.mounted) return;
    _showSnack(context, 'Semua bait disalin');
  }

  String? _buildMetaLine() {
    final parts = <String>[
      if (song.penulisLirik != null && song.penulisLirik!.trim().isNotEmpty)
        song.penulisLirik!.trim(),
      if (song.komposer != null &&
          song.komposer!.trim().isNotEmpty &&
          song.komposer!.trim() != song.penulisLirik?.trim())
        song.komposer!.trim(),
      if (song.tahun != null && song.tahun!.trim().isNotEmpty)
        song.tahun!.trim(),
    ];
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }

  String? _buildKeyTimeChip() {
    final parts = <String>[
      if (song.nadaDasar != null && song.nadaDasar!.trim().isNotEmpty)
        song.nadaDasar!.trim(),
      if (song.birama != null && song.birama!.trim().isNotEmpty)
        song.birama!.trim(),
    ];
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final keyTime = _buildKeyTimeChip();
    final metaLine = _buildMetaLine();

    return Column(
      children: [
        // Sticky compact header + quick toolbar
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.border, width: 1)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  showBackButton ? 8 : 24,
                  showBackButton ? 8 : 18,
                  16,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showBackButton)
                          Padding(
                            padding: const EdgeInsets.only(right: 4, top: 2),
                            child: IconButton(
                              tooltip: 'Kembali',
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: p.textPrimary,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${song.nomor}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: p.accent,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      song.judul,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: p.textPrimary,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (song.judulInggris != null &&
                                  song.judulInggris!.trim().isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  song.judulInggris!.trim(),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontStyle: FontStyle.italic,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                              if (keyTime != null || metaLine != null) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (keyTime != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.background,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: p.border,
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          keyTime,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    if (metaLine != null)
                                      Text(
                                        metaLine,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: p.textSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: song.isFavorite
                                ? 'Hapus dari favorit'
                                : 'Simpan ke favorit',
                            onPressed: onToggleFavorite,
                            icon: Icon(
                              song.isFavorite
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: song.isFavorite ? p.gold : p.textSecondary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 2),
                          _FontSizeControl(
                            fontSize: lyricFontSize,
                            onChanged: onFontSizeChanged,
                          ),
                          const SizedBox(width: 4),
                          ThemeModeMenuButton(
                            themeMode: themeMode,
                            onChanged: onThemeModeChanged,
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            onPressed: () => _copyAll(context),
                            icon: const Icon(Icons.copy_all_rounded, size: 16),
                            label: const Text('Salin Semua'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton.icon(
                            onPressed: () => showSlideCopyDialog(
                              context,
                              song: song,
                              initialIncludeTitle: slideIncludeTitle,
                              initialIncludeAmen: slideIncludeAmen,
                              onIncludeTitleChanged: onSlideIncludeTitleChanged,
                              onIncludeAmenChanged: onSlideIncludeAmenChanged,
                              onCopied: (msg) => _showSnack(context, msg),
                            ),
                            icon: const Icon(
                              Icons.present_to_all_rounded,
                              size: 16,
                            ),
                            label: const Text('Salin Slide'),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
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
        ),
        // Scrollable lyrics body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < song.bait.length; i++) ...[
                      if (i > 0) const SizedBox(height: 22),
                      _VerseBlock(
                        verse: song.bait[i],
                        fontSize: lyricFontSize,
                        onCopy: () => _copySingleVerse(context, song.bait[i]),
                      ),
                    ],
                    if (song.hasAmen &&
                        (song.amenText?.trim().isNotEmpty ?? false)) ...[
                      const SizedBox(height: 30),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          song.amenText!.trim(),
                          style: TextStyle(
                            fontSize: lyricFontSize,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.italic,
                            color: p.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FontSizeControl extends StatelessWidget {
  const _FontSizeControl({
    required this.fontSize,
    required this.onChanged,
  });

  final double fontSize;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final canDecrease = fontSize > AppPreferences.minLyricFontSize;
    final canIncrease = fontSize < AppPreferences.maxLyricFontSize;

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(7)),
            onTap: canDecrease ? () => onChanged(fontSize - 1) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Text(
                'A-',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: canDecrease ? p.textPrimary : p.textSecondary.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
          Container(width: 1, height: 18, color: p.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              fontSize.round().toString(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Container(width: 1, height: 18, color: p.border),
          InkWell(
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(7)),
            onTap: canIncrease ? () => onChanged(fontSize + 1) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Text(
                'A+',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: canIncrease ? p.textPrimary : p.textSecondary.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerseBlock extends StatelessWidget {
  const _VerseBlock({
    required this.verse,
    required this.fontSize,
    required this.onCopy,
  });

  final SongVerse verse;
  final double fontSize;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 14),
      decoration: BoxDecoration(
        color: verse.isReff
            ? p.accent.withValues(alpha: 0.05)
            : p.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (verse.isReff)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Reff',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      verse.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                SelectableText(
                  verse.teks,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w400,
                    color: p.textPrimary,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: verse.isReff ? 'Salin Reff' : 'Salin bait ${verse.label}',
              icon: Icon(
                Icons.copy_rounded,
                size: 17,
                color: p.textSecondary.withValues(alpha: 0.75),
              ),
              visualDensity: VisualDensity.compact,
              onPressed: onCopy,
            ),
          ),
        ],
      ),
    );
  }
}

class SongDetailPage extends StatefulWidget {
  const SongDetailPage({
    super.key,
    required this.initialSong,
    required this.lyricFontSize,
    required this.themeMode,
    required this.slideIncludeTitle,
    required this.slideIncludeAmen,
    required this.onToggleFavorite,
    required this.onFontSizeChanged,
    required this.onThemeModeChanged,
    required this.onSlideIncludeTitleChanged,
    required this.onSlideIncludeAmenChanged,
  });

  final Song initialSong;
  final double lyricFontSize;
  final ThemeMode themeMode;
  final bool slideIncludeTitle;
  final bool slideIncludeAmen;
  final Future<bool> Function(int nomor) onToggleFavorite;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onSlideIncludeTitleChanged;
  final ValueChanged<bool> onSlideIncludeAmenChanged;

  @override
  State<SongDetailPage> createState() => _SongDetailPageState();
}

class _SongDetailPageState extends State<SongDetailPage> {
  late Song _song = widget.initialSong;
  late double _fontSize = widget.lyricFontSize;
  late ThemeMode _themeMode = widget.themeMode;
  late bool _includeTitle = widget.slideIncludeTitle;
  late bool _includeAmen = widget.slideIncludeAmen;

  Future<void> _handleToggleFavorite() async {
    final nextFav = await widget.onToggleFavorite(_song.nomor);
    if (!mounted) return;
    setState(() => _song = _song.copyWith(isFavorite: nextFav));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SongDetailView(
          song: _song,
          lyricFontSize: _fontSize,
          themeMode: _themeMode,
          slideIncludeTitle: _includeTitle,
          slideIncludeAmen: _includeAmen,
          showBackButton: true,
          onToggleFavorite: _handleToggleFavorite,
          onFontSizeChanged: (value) {
            setState(() => _fontSize = value);
            widget.onFontSizeChanged(value);
          },
          onThemeModeChanged: (mode) {
            setState(() => _themeMode = mode);
            widget.onThemeModeChanged(mode);
          },
          onSlideIncludeTitleChanged: (value) {
            setState(() => _includeTitle = value);
            widget.onSlideIncludeTitleChanged(value);
          },
          onSlideIncludeAmenChanged: (value) {
            setState(() => _includeAmen = value);
            widget.onSlideIncludeAmenChanged(value);
          },
        ),
      ),
    );
  }
}
