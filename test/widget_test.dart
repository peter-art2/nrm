import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nrm_sola_gratia/data/copy_formatter.dart';
import 'package:nrm_sola_gratia/models/song.dart';
import 'package:nrm_sola_gratia/theme/app_theme.dart';
import 'package:nrm_sola_gratia/widgets/brand_header.dart';

void main() {
  const sampleSong = Song(
    nomor: 1,
    kitab: 'Rohani',
    judul: 'Beribu Lidah Patutlah',
    judulInggris: 'O for a thousand tongues to sing',
    penulisLirik: 'Charles Wesley (1739)',
    komposer: 'C.G Glaser (1784-1829)',
    tahun: '1739, 1784-1829',
    nadaDasar: 'As=1',
    birama: '3/2',
    hasAmen: true,
    amenText: 'Amen',
    isFavorite: false,
    bait: [
      SongVerse(
        urutan: 1,
        tipe: 'bait',
        label: '1',
        teks: 'Beribu lidah patutlah memuji Tuhanku.',
      ),
      SongVerse(
        urutan: 2,
        tipe: 'reff',
        label: 'Reff',
        teks: 'Pujilah Tuhan.',
      ),
    ],
  );

  test('CopyFormatter formats single, all, and slide text properly', () {
    expect(
      CopyFormatter.formatSingleVerse(sampleSong.bait.first),
      'Beribu lidah patutlah memuji Tuhanku.',
    );

    expect(
      CopyFormatter.formatAllVerses(sampleSong),
      '1. Beribu lidah patutlah memuji Tuhanku.\n\nReff: Pujilah Tuhan.\n\nAmen',
    );

    expect(
      CopyFormatter.formatSlide(
        sampleSong,
        includeTitle: true,
        includeAmen: false,
      ),
      '1. Beribu Lidah Patutlah\n\nBeribu lidah patutlah memuji Tuhanku.\n\nPujilah Tuhan.',
    );

    expect(
      CopyFormatter.formatSlide(
        sampleSong,
        includeTitle: false,
        includeAmen: true,
      ),
      'Beribu lidah patutlah memuji Tuhanku.\n\nPujilah Tuhan.\n\nAmen',
    );
  });

  test('AppTheme defines exact light and dark palette accents', () {
    expect(AppPalette.light.accent, const Color(0xFFE4002B));
    expect(AppPalette.dark.accent, const Color(0xFFFF4D6A));
    expect(AppPalette.dark.buttonBackground, const Color(0xFFD90429));
  });

  testWidgets('BrandHeader renders app title and church subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: BrandHeader()),
      ),
    );

    expect(find.text('Nyanyian Rohani Methodist'), findsOneWidget);
    expect(find.text('GMI Sola Gratia Sei Sengkol'), findsOneWidget);
  });
}
