import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/song.dart';

class NrmDatabase {
  NrmDatabase._();

  static final NrmDatabase instance = NrmDatabase._();

  static const String _dbName = 'nrm_app.db';
  static const int _dbVersion = 1;
  static const String _assetPath = 'assets/data/nrm_songs_clean.json';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final supportDir = await getApplicationSupportDirectory();
    final dbPath = p.join(supportDir.path, _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedInitialData(db);
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE songs (
        nomor INTEGER PRIMARY KEY,
        kitab TEXT,
        judul TEXT NOT NULL,
        judul_inggris TEXT,
        penulis_lirik TEXT,
        komposer TEXT,
        tahun TEXT,
        nada_dasar TEXT,
        birama TEXT,
        has_amen INTEGER NOT NULL DEFAULT 0,
        amen_text TEXT,
        search_text TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE song_verses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_nomor INTEGER NOT NULL,
        urutan INTEGER NOT NULL,
        tipe TEXT NOT NULL,
        label TEXT NOT NULL,
        teks TEXT NOT NULL,
        FOREIGN KEY (song_nomor) REFERENCES songs(nomor) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_song_verses_song_nomor ON song_verses(song_nomor)',
    );

    await db.execute('''
      CREATE TABLE favorites (
        song_nomor INTEGER PRIMARY KEY,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (song_nomor) REFERENCES songs(nomor) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE book_sections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kategori TEXT NOT NULL,
        judul TEXT NOT NULL,
        urutan INTEGER NOT NULL,
        isi TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedInitialData(Database db) async {
    final rawJson = await rootBundle.loadString(_assetPath);
    final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;

    final batch = db.batch();

    for (final item in decoded) {
      final map = item as Map<String, dynamic>;
      final nomor = map['nomor'] as int;

      batch.insert('songs', {
        'nomor': nomor,
        'kitab': map['kitab'] as String?,
        'judul': map['judul'] as String,
        'judul_inggris': map['judul_inggris'] as String?,
        'penulis_lirik': map['penulis_lirik'] as String?,
        'komposer': map['komposer'] as String?,
        'tahun': map['tahun'] as String?,
        'nada_dasar': map['nada_dasar'] as String?,
        'birama': map['birama'] as String?,
        'has_amen': (map['has_amen'] as bool? ?? false) ? 1 : 0,
        'amen_text': map['amen_text'] as String?,
        'search_text': map['search_text'] as String,
      });

      final baitList = map['bait'] as List<dynamic>? ?? const [];
      for (final rawVerse in baitList) {
        final v = rawVerse as Map<String, dynamic>;
        batch.insert('song_verses', {
          'song_nomor': nomor,
          'urutan': v['urutan'] as int,
          'tipe': v['tipe'] as String,
          'label': v['label'] as String,
          'teks': v['teks'] as String,
        });
      }
    }

    const skeletonSections = [
      ('Pengantar', 'Kata Sambutan', 1),
      ('Pengantar', 'Kata Pengantar', 2),
      ('Liturgi', 'Liturgi 1', 3),
      ('Liturgi', 'Liturgi 2', 4),
      ('Liturgi', 'Liturgi 3', 5),
      ('Liturgi', 'Liturgi 4', 6),
      ('Sakramen', 'Sakramen', 7),
    ];

    for (final section in skeletonSections) {
      batch.insert('book_sections', {
        'kategori': section.$1,
        'judul': section.$2,
        'urutan': section.$3,
        'isi': '',
      });
    }

    await batch.commit(noResult: true);
  }

  Future<List<SongSummary>> searchSongs({
    required String query,
    required SearchFilter filter,
  }) async {
    final db = await database;
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      final rows = await db.rawQuery('''
        SELECT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik, s.komposer,
               s.tahun, s.nada_dasar, s.birama,
               CASE WHEN f.song_nomor IS NOT NULL THEN 1 ELSE 0 END AS is_favorite
        FROM songs s
        LEFT JOIN favorites f ON f.song_nomor = s.nomor
        ORDER BY s.nomor ASC
      ''');
      return rows.map((r) => SongSummary.fromMap(r)).toList();
    }

    final lower = trimmed.toLowerCase();
    final normQuery = lower
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final likeContains = '%$lower%';
    final likePrefix = '$lower%';
    final likeNorm = '%$normQuery%';
    final exactNumber = int.tryParse(trimmed) ?? -1;

    switch (filter) {
      case SearchFilter.judul:
        final rows = await db.rawQuery(
          '''
          SELECT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik, s.komposer,
                 s.tahun, s.nada_dasar, s.birama,
                 CASE WHEN f.song_nomor IS NOT NULL THEN 1 ELSE 0 END AS is_favorite,
                 CASE
                   WHEN LOWER(s.judul) LIKE ? THEN 1
                   WHEN LOWER(s.judul) LIKE ? THEN 2
                   ELSE 3
                 END AS priority
          FROM songs s
          LEFT JOIN favorites f ON f.song_nomor = s.nomor
          WHERE LOWER(s.judul) LIKE ?
             OR LOWER(COALESCE(s.judul_inggris, '')) LIKE ?
          ORDER BY priority ASC, s.nomor ASC
          ''',
          [likePrefix, likeContains, likeContains, likeContains],
        );
        return rows.map((r) => SongSummary.fromMap(r)).toList();

      case SearchFilter.lirik:
        final rows = await db.rawQuery(
          '''
          SELECT DISTINCT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik,
                 s.komposer, s.tahun, s.nada_dasar, s.birama,
                 CASE WHEN f.song_nomor IS NOT NULL THEN 1 ELSE 0 END AS is_favorite
          FROM songs s
          INNER JOIN song_verses v ON v.song_nomor = s.nomor
          LEFT JOIN favorites f ON f.song_nomor = s.nomor
          WHERE LOWER(v.teks) LIKE ?
          ORDER BY s.nomor ASC
          ''',
          [likeContains],
        );
        final snippets = await _findLyricSnippets(
          db,
          rows.map((r) => r['nomor'] as int).toList(),
          lower,
        );
        return rows
            .map(
              (r) => SongSummary.fromMap(
                r,
                lyricSnippet: snippets[r['nomor'] as int],
              ),
            )
            .toList();

      case SearchFilter.pencipta:
        final rows = await db.rawQuery(
          '''
          SELECT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik, s.komposer,
                 s.tahun, s.nada_dasar, s.birama,
                 CASE WHEN f.song_nomor IS NOT NULL THEN 1 ELSE 0 END AS is_favorite
          FROM songs s
          LEFT JOIN favorites f ON f.song_nomor = s.nomor
          WHERE LOWER(COALESCE(s.penulis_lirik, '')) LIKE ?
             OR LOWER(COALESCE(s.komposer, '')) LIKE ?
             OR LOWER(COALESCE(s.tahun, '')) LIKE ?
          ORDER BY s.nomor ASC
          ''',
          [likeContains, likeContains, likeContains],
        );
        return rows.map((r) => SongSummary.fromMap(r)).toList();

      case SearchFilter.semua:
        final rows = await db.rawQuery(
          '''
          SELECT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik, s.komposer,
                 s.tahun, s.nada_dasar, s.birama,
                 CASE WHEN f.song_nomor IS NOT NULL THEN 1 ELSE 0 END AS is_favorite,
                 CASE
                   WHEN s.nomor = ? THEN 0
                   WHEN LOWER(s.judul) LIKE ? THEN 1
                   WHEN LOWER(s.judul) LIKE ? THEN 2
                   WHEN LOWER(COALESCE(s.judul_inggris, '')) LIKE ? THEN 3
                   WHEN LOWER(COALESCE(s.penulis_lirik, '')) LIKE ?
                     OR LOWER(COALESCE(s.komposer, '')) LIKE ?
                     OR LOWER(COALESCE(s.tahun, '')) LIKE ? THEN 4
                   ELSE 5
                 END AS priority
          FROM songs s
          LEFT JOIN favorites f ON f.song_nomor = s.nomor
          WHERE s.nomor = ?
             OR LOWER(s.judul) LIKE ?
             OR LOWER(COALESCE(s.judul_inggris, '')) LIKE ?
             OR LOWER(COALESCE(s.penulis_lirik, '')) LIKE ?
             OR LOWER(COALESCE(s.komposer, '')) LIKE ?
             OR LOWER(COALESCE(s.tahun, '')) LIKE ?
             OR s.search_text LIKE ?
          ORDER BY priority ASC, s.nomor ASC
          ''',
          [
            exactNumber,
            likePrefix,
            likeContains,
            likeContains,
            likeContains,
            likeContains,
            likeContains,
            exactNumber,
            likeContains,
            likeContains,
            likeContains,
            likeContains,
            likeContains,
            normQuery.isNotEmpty ? likeNorm : likeContains,
          ],
        );

        final lyricCandidateIds = rows
            .where((r) => (r['priority'] as int) == 5)
            .map((r) => r['nomor'] as int)
            .toList();
        final snippets = lyricCandidateIds.isEmpty
            ? const <int, String>{}
            : await _findLyricSnippets(db, lyricCandidateIds, lower);

        return rows
            .map(
              (r) => SongSummary.fromMap(
                r,
                lyricSnippet: snippets[r['nomor'] as int],
              ),
            )
            .toList();
    }
  }

  Future<Map<int, String>> _findLyricSnippets(
    Database db,
    List<int> songNumbers,
    String lowerQuery,
  ) async {
    if (songNumbers.isEmpty) return const {};
    final placeholders = List.filled(songNumbers.length, '?').join(',');
    final rows = await db.rawQuery(
      '''
      SELECT song_nomor, label, teks
      FROM song_verses
      WHERE song_nomor IN ($placeholders)
        AND LOWER(teks) LIKE ?
      ORDER BY song_nomor ASC, urutan ASC
      ''',
      [...songNumbers, '%$lowerQuery%'],
    );

    final result = <int, String>{};
    for (final row in rows) {
      final nomor = row['song_nomor'] as int;
      if (result.containsKey(nomor)) continue;
      final label = row['label'] as String;
      final teks = row['teks'] as String;
      final lines = teks.split('\n');
      final matchedLine = lines.firstWhere(
        (ln) => ln.toLowerCase().contains(lowerQuery),
        orElse: () => lines.first,
      );
      result[nomor] = '$label. ${matchedLine.trim()}';
    }
    return result;
  }

  Future<Song?> getSongByNumber(int nomor) async {
    final db = await database;
    final songRows = await db.query(
      'songs',
      where: 'nomor = ?',
      whereArgs: [nomor],
      limit: 1,
    );
    if (songRows.isEmpty) return null;

    final verseRows = await db.query(
      'song_verses',
      where: 'song_nomor = ?',
      whereArgs: [nomor],
      orderBy: 'urutan ASC',
    );
    final favRows = await db.query(
      'favorites',
      columns: ['song_nomor'],
      where: 'song_nomor = ?',
      whereArgs: [nomor],
      limit: 1,
    );

    return Song.fromMap(
      songRows.first,
      bait: verseRows.map(SongVerse.fromMap).toList(),
      isFavorite: favRows.isNotEmpty,
    );
  }

  Future<List<SongSummary>> getFavorites() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.nomor, s.judul, s.judul_inggris, s.penulis_lirik, s.komposer,
             s.tahun, s.nada_dasar, s.birama, 1 AS is_favorite
      FROM songs s
      INNER JOIN favorites f ON f.song_nomor = s.nomor
      ORDER BY f.created_at DESC, s.nomor ASC
    ''');
    return rows.map((r) => SongSummary.fromMap(r)).toList();
  }

  Future<bool> toggleFavorite(int nomor) async {
    final db = await database;
    final existing = await db.query(
      'favorites',
      columns: ['song_nomor'],
      where: 'song_nomor = ?',
      whereArgs: [nomor],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'favorites',
        where: 'song_nomor = ?',
        whereArgs: [nomor],
      );
      return false;
    } else {
      await db.insert('favorites', {
        'song_nomor': nomor,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    }
  }

  Future<List<BookSection>> getBookSections() async {
    final db = await database;
    final rows = await db.query('book_sections', orderBy: 'urutan ASC');
    return rows.map(BookSection.fromMap).toList();
  }
}
