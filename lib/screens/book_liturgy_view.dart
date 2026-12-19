import 'package:flutter/material.dart';

import '../models/song.dart';
import '../theme/app_theme.dart';

class BookSectionList extends StatelessWidget {
  const BookSectionList({
    super.key,
    required this.sections,
    required this.onSelect,
    this.selectedId,
  });

  final List<BookSection> sections;
  final ValueChanged<BookSection> onSelect;
  final int? selectedId;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (sections.isEmpty) {
      return Center(
        child: Text(
          'Memuat bagian buku...',
          style: TextStyle(fontSize: 14, color: p.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: sections.length,
      itemBuilder: (context, index) {
        final section = sections[index];
        final isSelected = selectedId == section.id;
        return Material(
          color: isSelected
              ? p.accent.withValues(alpha: 0.08)
              : Colors.transparent,
          child: InkWell(
            onTap: () => onSelect(section),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: p.border, width: 1),
                  left: isSelected
                      ? BorderSide(color: p.accent, width: 3)
                      : BorderSide.none,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.kategori,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          section.judul,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: p.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class BookSectionDetailView extends StatelessWidget {
  const BookSectionDetailView({
    super.key,
    required this.section,
    this.showBackButton = false,
  });

  final BookSection section;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasContent = section.isi.trim().isNotEmpty;

    return Column(
      children: [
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
                  showBackButton ? 10 : 18,
                  24,
                  16,
                ),
                child: Row(
                  children: [
                    if (showBackButton)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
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
                          Text(
                            section.kategori,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            section.judul,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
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
        Expanded(
          child: hasContent
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: SelectableText(
                        section.isi,
                        style: TextStyle(
                          fontSize: 17,
                          color: p.textPrimary,
                          height: 1.65,
                        ),
                      ),
                    ),
                  ),
                )
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 40,
                          color: p.textSecondary.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Isi belum ditambahkan.',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class BookSectionDetailPage extends StatelessWidget {
  const BookSectionDetailPage({super.key, required this.section});

  final BookSection section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BookSectionDetailView(
          section: section,
          showBackButton: true,
        ),
      ),
    );
  }
}
