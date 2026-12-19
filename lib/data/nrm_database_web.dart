import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';

class _CachedSong {
  _CachedSong({
    required this.song,
    required this.searchText,
    required this.judulLower,
    required this.judulInggrisLower,
    required this.penulisLower,
    required this.komposerLower,
    required this.tahunLower,
  });

  final Song song;
  final String searchText;
  final String judulLower;
  final String judulInggrisLower;
  final String penulisLower;
  final String komposerLower;
  final String tahunLower;
}

class NrmDatabase {
  NrmDatabase._();

  static final NrmDatabase instance = NrmDatabase._();

  static const String _assetPath = 'assets/data/nrm_songs_clean.json';
  static const String _favoritesKey = 'web_favorites_v1';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  List<_CachedSong>? _songs;
  Map<int, _CachedSong>? _songsByNumber;
  Map<int, int>? _favorites;
  Future<void>? _loadFuture;

  Future<void> _ensureLoaded() {
    return _loadFuture ??= _loadData();
  }

  Future<void> _loadData() async {
    final rawJson = await rootBundle.loadString(_assetPath);
    final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;

    final songs = <_CachedSong>[];
    final byNumber = <int, _CachedSong>{};

    for (final item in decoded) {
      final map = item as Map<String, dynamic>;
      final nomor = map['nomor'] as int;
      final baitList = (map['bait'] as List<dynamic>? ?? const [])
          .map((rawVerse) => SongVerse.fromMap(rawVerse as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.urutan.compareTo(b.urutan));

      final judul = map['judul'] as String;
      final judulInggris = map['judul_inggris'] as String?;
      final penulisLirik = map['penulis_lirik'] as String?;
      final komposer = map['komposer'] as String?;
      final tahun = map['tahun'] as String?;

      final song = Song(
        nomor: nomor,
        kitab: map['kitab'] as String?,
        judul: judul,
        judulInggris: judulInggris,
        penulisLirik: penulisLirik,
        komposer: komposer,
        tahun: tahun,
        nadaDasar: map['nada_dasar'] as String?,
        birama: map['birama'] as String?,
        hasAmen: map['has_amen'] as bool? ?? false,
        amenText: map['amen_text'] as String?,
        isFavorite: false,
        bait: baitList,
      );

      final cached = _CachedSong(
        song: song,
        searchText: map['search_text'] as String,
        judulLower: judul.toLowerCase(),
        judulInggrisLower: (judulInggris ?? '').toLowerCase(),
        penulisLower: (penulisLirik ?? '').toLowerCase(),
        komposerLower: (komposer ?? '').toLowerCase(),
        tahunLower: (tahun ?? '').toLowerCase(),
      );

      songs.add(cached);
      byNumber[nomor] = cached;
    }

    songs.sort((a, b) => a.song.nomor.compareTo(b.song.nomor));
    _songs = songs;
    _songsByNumber = byNumber;
    _favorites = await _loadFavorites();
  }

  Future<Map<int, int>> _loadFavorites() async {
    final raw = await _prefs.getString(_favoritesKey);
    if (raw == null || raw.isEmpty) return <int, int>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <int, int>{};
      for (final entry in decoded.entries) {
        final nomor = int.tryParse(entry.key);
        final ts = entry.value;
        if (nomor != null && ts is int) {
          result[nomor] = ts;
        }
      }
      return result;
    } catch (_) {
      return <int, int>{};
    }
  }

  Future<void> _saveFavorites(Map<int, int> favorites) async {
    final encoded = jsonEncode({
      for (final entry in favorites.entries) '${entry.key}': entry.value,
    });
    await _prefs.setString(_favoritesKey, encoded);
  }

  SongSummary _toSummary(
    Song song, {
    required bool isFavorite,
    String? lyricSnippet,
  }) {
    return SongSummary(
      nomor: song.nomor,
      judul: song.judul,
      judulInggris: song.judulInggris,
      penulisLirik: song.penulisLirik,
      komposer: song.komposer,
      tahun: song.tahun,
      nadaDasar: song.nadaDasar,
      birama: song.birama,
      isFavorite: isFavorite,
      lyricSnippet: lyricSnippet,
    );
  }

  String? _findLyricSnippet(Song song, String lowerQuery) {
    for (final verse in song.bait) {
      if (!verse.teks.toLowerCase().contains(lowerQuery)) continue;
      final lines = verse.teks.split('\n');
      final matchedLine = lines.firstWhere(
        (ln) => ln.toLowerCase().contains(lowerQuery),
        orElse: () => lines.first,
      );
      return '${verse.label}. ${matchedLine.trim()}';
    }
    return null;
  }

  Future<List<SongSummary>> searchSongs({
    required String query,
    required SearchFilter filter,
  }) async {
    await _ensureLoaded();
    final songs = _songs!;
    final favorites = _favorites!;
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return songs
          .map(
            (c) => _toSummary(
              c.song,
              isFavorite: favorites.containsKey(c.song.nomor),
            ),
          )
          .toList();
    }

    final lower = trimmed.toLowerCase();
    final normQuery = lower
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final effectiveNorm = normQuery.isNotEmpty ? normQuery : lower;
    final exactNumber = int.tryParse(trimmed) ?? -1;

    switch (filter) {
      case SearchFilter.judul:
        final matches = <({int priority, _CachedSong item})>[];
        for (final c in songs) {
          if (c.judulLower.contains(lower) ||
              c.judulInggrisLower.contains(lower)) {
            final priority = c.judulLower.startsWith(lower)
                ? 1
                : c.judulLower.contains(lower)
                ? 2
                : 3;
            matches.add((priority: priority, item: c));
          }
        }
        matches.sort((a, b) {
          final pCmp = a.priority.compareTo(b.priority);
          if (pCmp != 0) return pCmp;
          return a.item.song.nomor.compareTo(b.item.song.nomor);
        });
        return matches
            .map(
              (m) => _toSummary(
                m.item.song,
                isFavorite: favorites.containsKey(m.item.song.nomor),
              ),
            )
            .toList();

      case SearchFilter.lirik:
        final results = <SongSummary>[];
        for (final c in songs) {
          final snippet = _findLyricSnippet(c.song, lower);
          if (snippet != null) {
            results.add(
              _toSummary(
                c.song,
                isFavorite: favorites.containsKey(c.song.nomor),
                lyricSnippet: snippet,
              ),
            );
          }
        }
        return results;

      case SearchFilter.pencipta:
        final results = <SongSummary>[];
        for (final c in songs) {
          if (c.penulisLower.contains(lower) ||
              c.komposerLower.contains(lower) ||
              c.tahunLower.contains(lower)) {
            results.add(
              _toSummary(
                c.song,
                isFavorite: favorites.containsKey(c.song.nomor),
              ),
            );
          }
        }
        return results;

      case SearchFilter.semua:
        final matches = <({int priority, _CachedSong item})>[];
        for (final c in songs) {
          final isExact = c.song.nomor == exactNumber;
          final judulMatch = c.judulLower.contains(lower);
          final engMatch = c.judulInggrisLower.contains(lower);
          final metaMatch = c.penulisLower.contains(lower) ||
              c.komposerLower.contains(lower) ||
              c.tahunLower.contains(lower);
          final searchMatch = c.searchText.contains(effectiveNorm);

          if (!isExact &&
              !judulMatch &&
              !engMatch &&
              !metaMatch &&
              !searchMatch) {
            continue;
          }

          final int priority;
          if (isExact) {
            priority = 0;
          } else if (c.judulLower.startsWith(lower)) {
            priority = 1;
          } else if (judulMatch) {
            priority = 2;
          } else if (engMatch) {
            priority = 3;
          } else if (metaMatch) {
            priority = 4;
          } else {
            priority = 5;
          }

          matches.add((priority: priority, item: c));
        }

        matches.sort((a, b) {
          final pCmp = a.priority.compareTo(b.priority);
          if (pCmp != 0) return pCmp;
          return a.item.song.nomor.compareTo(b.item.song.nomor);
        });

        return matches.map((m) {
          final snippet = m.priority == 5
              ? _findLyricSnippet(m.item.song, lower)
              : null;
          return _toSummary(
            m.item.song,
            isFavorite: favorites.containsKey(m.item.song.nomor),
            lyricSnippet: snippet,
          );
        }).toList();
    }
  }

  Future<Song?> getSongByNumber(int nomor) async {
    await _ensureLoaded();
    final cached = _songsByNumber![nomor];
    if (cached == null) return null;
    return cached.song.copyWith(isFavorite: _favorites!.containsKey(nomor));
  }

  Future<List<SongSummary>> getFavorites() async {
    await _ensureLoaded();
    final favorites = _favorites!;
    final byNumber = _songsByNumber!;

    final entries = favorites.entries
        .where((e) => byNumber.containsKey(e.key))
        .toList()
      ..sort((a, b) {
        final tsCmp = b.value.compareTo(a.value);
        if (tsCmp != 0) return tsCmp;
        return a.key.compareTo(b.key);
      });

    return entries
        .map((e) => _toSummary(byNumber[e.key]!.song, isFavorite: true))
        .toList();
  }

  Future<bool> toggleFavorite(int nomor) async {
    await _ensureLoaded();
    final favorites = _favorites!;
    final bool nextState;
    if (favorites.containsKey(nomor)) {
      favorites.remove(nomor);
      nextState = false;
    } else {
      favorites[nomor] = DateTime.now().millisecondsSinceEpoch;
      nextState = true;
    }
    await _saveFavorites(favorites);
    return nextState;
  }

  Future<List<BookSection>> getBookSections() async {
    return const [
      BookSection(
        id: 1,
        kategori: 'Pengantar',
        judul: 'Kata Sambutan',
        urutan: 1,
        isi: '',
      ),
      BookSection(
        id: 2,
        kategori: 'Pengantar',
        judul: 'Kata Pengantar',
        urutan: 2,
        isi: '',
      ),
      BookSection(
        id: 3,
        kategori: 'Liturgi',
        judul: 'Liturgi 1',
        urutan: 3,
        isi: '',
      ),
      BookSection(
        id: 4,
        kategori: 'Liturgi',
        judul: 'Liturgi 2',
        urutan: 4,
        isi: '',
      ),
      BookSection(
        id: 5,
        kategori: 'Liturgi',
        judul: 'Liturgi 3',
        urutan: 5,
        isi: '',
      ),
      BookSection(
        id: 6,
        kategori: 'Liturgi',
        judul: 'Liturgi 4',
        urutan: 6,
        isi: '',
      ),
      BookSection(
        id: 7,
        kategori: 'Sakramen',
        judul: 'Sakramen',
        urutan: 7,
        isi: '',
      ),
    ];
  }
}
