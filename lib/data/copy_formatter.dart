import '../models/song.dart';

class CopyFormatter {
  static String formatSingleVerse(SongVerse verse) {
    return verse.teks.trim();
  }

  static String formatAllVerses(Song song) {
    final buffer = StringBuffer();
    for (var i = 0; i < song.bait.length; i++) {
      final verse = song.bait[i];
      if (i > 0) buffer.write('\n\n');
      final prefix = verse.isReff ? '${verse.label}: ' : '${verse.label}. ';
      buffer.write('$prefix${verse.teks.trim()}');
    }
    if (song.hasAmen && (song.amenText?.trim().isNotEmpty ?? false)) {
      buffer.write('\n\n${song.amenText!.trim()}');
    }
    return buffer.toString();
  }

  static String formatSlide(
    Song song, {
    required bool includeTitle,
    required bool includeAmen,
  }) {
    final parts = <String>[];
    if (includeTitle) {
      parts.add('${song.nomor}. ${song.judul}');
    }
    for (final verse in song.bait) {
      parts.add(verse.teks.trim());
    }
    if (includeAmen &&
        song.hasAmen &&
        (song.amenText?.trim().isNotEmpty ?? false)) {
      parts.add(song.amenText!.trim());
    }
    return parts.join('\n\n');
  }
}
