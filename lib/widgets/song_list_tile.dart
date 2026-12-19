import 'package:flutter/material.dart';

import '../models/song.dart';
import '../theme/app_theme.dart';

class SongListTile extends StatelessWidget {
  const SongListTile({
    super.key,
    required this.song,
    required this.onTap,
    this.isSelected = false,
  });

  final SongSummary song;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasSnippet = song.lyricSnippet != null && song.lyricSnippet!.isNotEmpty;

    return Material(
      color: isSelected ? p.accent.withValues(alpha: 0.08) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: p.border, width: 1),
              left: isSelected
                  ? BorderSide(color: p.accent, width: 3)
                  : BorderSide.none,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 42,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    '${song.nomor}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? p.accent : p.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (hasSnippet) ...[
                      const SizedBox(height: 3),
                      Text(
                        song.lyricSnippet!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.accent.withValues(alpha: 0.9),
                        ),
                      ),
                    ] else if (song.judulInggris != null &&
                        song.judulInggris!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        song.judulInggris!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (song.isFavorite) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: p.gold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
