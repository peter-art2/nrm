import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ThemeModeMenuButton extends StatelessWidget {
  const ThemeModeMenuButton({
    super.key,
    required this.themeMode,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  IconData _iconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return PopupMenuButton<ThemeMode>(
      tooltip: 'Mode tema',
      initialValue: themeMode,
      onSelected: onChanged,
      color: p.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border, width: 1),
      ),
      icon: Icon(_iconFor(themeMode), size: 20, color: p.textSecondary),
      itemBuilder: (context) => [
        _item(context, ThemeMode.light, 'Terang', Icons.light_mode_outlined),
        _item(context, ThemeMode.dark, 'Gelap', Icons.dark_mode_outlined),
        _item(
          context,
          ThemeMode.system,
          'Ikuti Sistem',
          Icons.brightness_auto_outlined,
        ),
      ],
    );
  }

  PopupMenuItem<ThemeMode> _item(
    BuildContext context,
    ThemeMode mode,
    String label,
    IconData icon,
  ) {
    final p = context.palette;
    final selected = themeMode == mode;
    return PopupMenuItem<ThemeMode>(
      value: mode,
      child: Row(
        children: [
          Icon(icon, size: 18, color: selected ? p.accent : p.textSecondary),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? p.accent : p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
