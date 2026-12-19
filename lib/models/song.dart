enum SearchFilter {
  semua('Semua'),
  judul('Judul'),
  lirik('Lirik'),
  pencipta('Pencipta/Tahun');

  const SearchFilter(this.label);
  final String label;
}

class SongVerse {
  const SongVerse({
    required this.urutan,
    required this.tipe,
    required this.label,
    required this.teks,
  });

  final int urutan;
  final String tipe;
  final String label;
  final String teks;

  bool get isReff => tipe.toLowerCase() == 'reff';

  factory SongVerse.fromMap(Map<String, Object?> map) {
    return SongVerse(
      urutan: map['urutan'] as int,
      tipe: map['tipe'] as String,
      label: map['label'] as String,
      teks: map['teks'] as String,
    );
  }
}

class SongSummary {
  const SongSummary({
    required this.nomor,
    required this.judul,
    required this.judulInggris,
    required this.penulisLirik,
    required this.komposer,
    required this.tahun,
    required this.nadaDasar,
    required this.birama,
    required this.isFavorite,
    this.lyricSnippet,
  });

  final int nomor;
  final String judul;
  final String? judulInggris;
  final String? penulisLirik;
  final String? komposer;
  final String? tahun;
  final String? nadaDasar;
  final String? birama;
  final bool isFavorite;
  final String? lyricSnippet;

  factory SongSummary.fromMap(
    Map<String, Object?> map, {
    String? lyricSnippet,
  }) {
    return SongSummary(
      nomor: map['nomor'] as int,
      judul: map['judul'] as String,
      judulInggris: map['judul_inggris'] as String?,
      penulisLirik: map['penulis_lirik'] as String?,
      komposer: map['komposer'] as String?,
      tahun: map['tahun'] as String?,
      nadaDasar: map['nada_dasar'] as String?,
      birama: map['birama'] as String?,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      lyricSnippet: lyricSnippet,
    );
  }
}

class Song {
  const Song({
    required this.nomor,
    required this.kitab,
    required this.judul,
    required this.judulInggris,
    required this.penulisLirik,
    required this.komposer,
    required this.tahun,
    required this.nadaDasar,
    required this.birama,
    required this.hasAmen,
    required this.amenText,
    required this.isFavorite,
    required this.bait,
  });

  final int nomor;
  final String? kitab;
  final String judul;
  final String? judulInggris;
  final String? penulisLirik;
  final String? komposer;
  final String? tahun;
  final String? nadaDasar;
  final String? birama;
  final bool hasAmen;
  final String? amenText;
  final bool isFavorite;
  final List<SongVerse> bait;

  Song copyWith({bool? isFavorite}) {
    return Song(
      nomor: nomor,
      kitab: kitab,
      judul: judul,
      judulInggris: judulInggris,
      penulisLirik: penulisLirik,
      komposer: komposer,
      tahun: tahun,
      nadaDasar: nadaDasar,
      birama: birama,
      hasAmen: hasAmen,
      amenText: amenText,
      isFavorite: isFavorite ?? this.isFavorite,
      bait: bait,
    );
  }

  factory Song.fromMap(
    Map<String, Object?> map, {
    required List<SongVerse> bait,
    required bool isFavorite,
  }) {
    return Song(
      nomor: map['nomor'] as int,
      kitab: map['kitab'] as String?,
      judul: map['judul'] as String,
      judulInggris: map['judul_inggris'] as String?,
      penulisLirik: map['penulis_lirik'] as String?,
      komposer: map['komposer'] as String?,
      tahun: map['tahun'] as String?,
      nadaDasar: map['nada_dasar'] as String?,
      birama: map['birama'] as String?,
      hasAmen: (map['has_amen'] as int? ?? 0) == 1,
      amenText: map['amen_text'] as String?,
      isFavorite: isFavorite,
      bait: bait,
    );
  }
}

class BookSection {
  const BookSection({
    required this.id,
    required this.kategori,
    required this.judul,
    required this.urutan,
    required this.isi,
  });

  final int id;
  final String kategori;
  final String judul;
  final int urutan;
  final String isi;

  factory BookSection.fromMap(Map<String, Object?> map) {
    return BookSection(
      id: map['id'] as int,
      kategori: map['kategori'] as String,
      judul: map['judul'] as String,
      urutan: map['urutan'] as int,
      isi: map['isi'] as String,
    );
  }
}
