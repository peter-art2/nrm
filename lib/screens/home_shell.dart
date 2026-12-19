import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/nrm_database.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_header.dart';
import '../widgets/number_keypad_sheet.dart';
import '../widgets/song_detail_view.dart';
import '../widgets/song_list_tile.dart';
import '../widgets/theme_mode_menu.dart';
import 'book_liturgy_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.themeMode,
    required this.lyricFontSize,
    required this.slideIncludeTitle,
    required this.slideIncludeAmen,
    required this.onThemeModeChanged,
    required this.onFontSizeChanged,
    required this.onSlideIncludeTitleChanged,
    required this.onSlideIncludeAmenChanged,
  });

  final ThemeMode themeMode;
  final double lyricFontSize;
  final bool slideIncludeTitle;
  final bool slideIncludeAmen;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<bool> onSlideIncludeTitleChanged;
  final ValueChanged<bool> onSlideIncludeAmenChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const double _wideBreakpoint = 840.0;

  final NrmDatabase _db = NrmDatabase.instance;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  int _tabIndex = 0; // 0: Lagu, 1: Favorit, 2: Buku & Liturgi
  SearchFilter _filter = SearchFilter.semua;

  List<SongSummary> _allSongs = const [];
  List<SongSummary> _filteredSongs = const [];
  List<SongSummary> _favorites = const [];
  List<BookSection> _bookSections = const [];

  Song? _selectedSong;
  BookSection? _selectedBookSection;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    try {
      final all = await _db.searchSongs(query: '', filter: SearchFilter.semua);
      final favs = await _db.getFavorites();
      final sections = await _db.getBookSections();
      final firstSong = all.isNotEmpty
          ? await _db.getSongByNumber(all.first.nomor)
          : null;

      if (!mounted) return;
      setState(() {
        _allSongs = all;
        _filteredSongs = all;
        _favorites = favs;
        _bookSections = sections;
        _selectedSong = firstSong;
        _selectedBookSection = sections.isNotEmpty ? sections.first : null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Gagal membuka database lokal: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), _runSearch);
  }

  Future<void> _runSearch() async {
    final results = await _db.searchSongs(
      query: _searchController.text,
      filter: _filter,
    );
    if (!mounted) return;
    setState(() => _filteredSongs = results);
  }

  Future<void> _onFilterChanged(SearchFilter filter) async {
    setState(() => _filter = filter);
    await _runSearch();
  }

  Future<void> _refreshFavorites() async {
    final favs = await _db.getFavorites();
    final updatedAll = await _db.searchSongs(
      query: '',
      filter: SearchFilter.semua,
    );
    final updatedFiltered = await _db.searchSongs(
      query: _searchController.text,
      filter: _filter,
    );
    if (!mounted) return;
    setState(() {
      _favorites = favs;
      _allSongs = updatedAll;
      _filteredSongs = updatedFiltered;
    });
  }

  Future<bool> _toggleFavorite(int nomor) async {
    final nextFav = await _db.toggleFavorite(nomor);
    if (_selectedSong?.nomor == nomor) {
      _selectedSong = _selectedSong!.copyWith(isFavorite: nextFav);
    }
    await _refreshFavorites();
    return nextFav;
  }

  Future<void> _openSong(int nomor, {required bool isWide}) async {
    final song = await _db.getSongByNumber(nomor);
    if (song == null || !mounted) return;

    setState(() => _selectedSong = song);

    if (!isWide) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => SongDetailPage(
            initialSong: song,
            lyricFontSize: widget.lyricFontSize,
            themeMode: widget.themeMode,
            slideIncludeTitle: widget.slideIncludeTitle,
            slideIncludeAmen: widget.slideIncludeAmen,
            onToggleFavorite: _toggleFavorite,
            onFontSizeChanged: widget.onFontSizeChanged,
            onThemeModeChanged: widget.onThemeModeChanged,
            onSlideIncludeTitleChanged: widget.onSlideIncludeTitleChanged,
            onSlideIncludeAmenChanged: widget.onSlideIncludeAmenChanged,
          ),
        ),
      );
      if (mounted) {
        final refreshed = await _db.getSongByNumber(nomor);
        if (mounted && refreshed != null) {
          setState(() => _selectedSong = refreshed);
        }
      }
    }
  }

  void _openBookSection(BookSection section, {required bool isWide}) {
    setState(() => _selectedBookSection = section);
    if (!isWide) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => BookSectionDetailPage(section: section),
        ),
      );
    }
  }

  Future<void> _openKeypad({required bool isWide}) async {
    final chosen = await showNumberKeypad(
      context,
      allSongs: _allSongs,
      asDialog: isWide,
    );
    if (chosen != null && mounted) {
      setState(() => _tabIndex = 0);
      await _openSong(chosen, isWide: isWide);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: p.accent,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Menyiapkan 300 lagu NRM...',
                style: TextStyle(fontSize: 14, color: p.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: p.accent),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideBreakpoint;
        if (isWide) {
          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyG, control: true):
                  () => _openKeypad(isWide: true),
              const SingleActivator(LogicalKeyboardKey.f2): () =>
                  _openKeypad(isWide: true),
            },
            child: Focus(
              autofocus: true,
              child: _buildWideLayout(context),
            ),
          );
        }
        return _buildNarrowLayout(context);
      },
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // Left panel (~360px)
            Container(
              width: 360,
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(right: BorderSide(color: p.border, width: 1)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
                    child: Row(
                      children: [
                        const Expanded(child: BrandHeader(logoSize: 36)),
                        ThemeModeMenuButton(
                          themeMode: widget.themeMode,
                          onChanged: widget.onThemeModeChanged,
                        ),
                      ],
                    ),
                  ),
                  _buildCompactTabBar(context),
                  const Divider(height: 1),
                  Expanded(child: _buildTabContent(context, isWide: true)),
                ],
              ),
            ),
            // Right reading panel
            Expanded(
              child: ColoredBox(
                color: p.background,
                child: _tabIndex == 2
                    ? (_selectedBookSection != null
                          ? BookSectionDetailView(section: _selectedBookSection!)
                          : _emptyDetailPlaceholder('Pilih bagian buku'))
                    : (_selectedSong != null
                          ? SongDetailView(
                              song: _selectedSong!,
                              lyricFontSize: widget.lyricFontSize,
                              themeMode: widget.themeMode,
                              slideIncludeTitle: widget.slideIncludeTitle,
                              slideIncludeAmen: widget.slideIncludeAmen,
                              onToggleFavorite: () =>
                                  _toggleFavorite(_selectedSong!.nomor),
                              onFontSizeChanged: widget.onFontSizeChanged,
                              onThemeModeChanged: widget.onThemeModeChanged,
                              onSlideIncludeTitleChanged:
                                  widget.onSlideIncludeTitleChanged,
                              onSlideIncludeAmenChanged:
                                  widget.onSlideIncludeAmenChanged,
                            )
                          : _emptyDetailPlaceholder('Pilih lagu dari daftar')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNarrowLayout(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(bottom: BorderSide(color: p.border, width: 1)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: BrandHeader(logoSize: 34, compact: true),
                  ),
                  ThemeModeMenuButton(
                    themeMode: widget.themeMode,
                    onChanged: widget.onThemeModeChanged,
                  ),
                ],
              ),
            ),
            Expanded(child: _buildTabContent(context, isWide: false)),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (index) => setState(() => _tabIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.music_note_outlined),
              selectedIcon: Icon(Icons.music_note_rounded),
              label: 'Lagu',
            ),
            NavigationDestination(
              icon: Icon(Icons.star_border_rounded),
              selectedIcon: Icon(Icons.star_rounded),
              label: 'Favorit',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Buku & Liturgi',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactTabBar(BuildContext context) {
    final p = context.palette;
    const labels = ['Lagu', 'Favorit', 'Buku & Liturgi'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _tabIndex = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _tabIndex == i
                        ? p.accent.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _tabIndex == i
                          ? p.accent.withValues(alpha: 0.35)
                          : p.border,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _tabIndex == i
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _tabIndex == i ? p.accent : p.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabContent(BuildContext context, {required bool isWide}) {
    switch (_tabIndex) {
      case 0:
        return _buildSongsTab(context, isWide: isWide);
      case 1:
        return _buildFavoritesTab(context, isWide: isWide);
      case 2:
        return BookSectionList(
          sections: _bookSections,
          selectedId: isWide ? _selectedBookSection?.id : null,
          onSelect: (s) => _openBookSection(s, isWide: isWide),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSongsTab(BuildContext context, {required bool isWide}) {
    final p = context.palette;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari nomor, judul, lirik, pencipta...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: p.textSecondary,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _runSearch();
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 44,
                width: 44,
                child: Material(
                  color: p.buttonBackground,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _openKeypad(isWide: isWide),
                    child: Tooltip(
                      message: isWide
                          ? 'Lompat nomor (Ctrl+G / F2)'
                          : 'Lompat nomor lagu',
                      child: Icon(
                        Icons.dialpad_rounded,
                        size: 20,
                        color: p.buttonForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: SearchFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final f = SearchFilter.values[index];
              final selected = _filter == f;
              return ChoiceChip(
                label: Text(f.label),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => _onFilterChanged(f),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? p.accent : p.textSecondary,
                ),
                side: BorderSide(
                  color: selected ? p.accent.withValues(alpha: 0.45) : p.border,
                  width: 1,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        const Divider(height: 1),
        Expanded(
          child: _filteredSongs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Tidak ada lagu yang cocok.',
                      style: TextStyle(fontSize: 14, color: p.textSecondary),
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _filteredSongs.length,
                  itemBuilder: (context, index) {
                    final song = _filteredSongs[index];
                    return SongListTile(
                      song: song,
                      isSelected: isWide && _selectedSong?.nomor == song.nomor,
                      onTap: () => _openSong(song.nomor, isWide: isWide),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFavoritesTab(BuildContext context, {required bool isWide}) {
    final p = context.palette;

    if (_favorites.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_border_rounded,
                size: 40,
                color: p.gold.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 10),
              Text(
                'Belum ada lagu favorit.',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tekan ikon bintang pada lagu untuk menyimpannya di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: _favorites.length,
      itemBuilder: (context, index) {
        final song = _favorites[index];
        return SongListTile(
          song: song,
          isSelected: isWide && _selectedSong?.nomor == song.nomor,
          onTap: () => _openSong(song.nomor, isWide: isWide),
        );
      },
    );
  }

  Widget _emptyDetailPlaceholder(String message) {
    final p = context.palette;
    return Center(
      child: Text(
        message,
        style: TextStyle(fontSize: 15, color: p.textSecondary),
      ),
    );
  }
}
