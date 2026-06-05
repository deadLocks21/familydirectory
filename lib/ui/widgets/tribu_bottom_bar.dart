import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Barre de navigation flottante « familial chaleureux ».
/// Détachée des bords, coins arrondis, ombre douce. L'onglet actif porte une
/// pastille sauge (icône + label), les autres restent en icône atténuée.
class TribuBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<TribuBottomBarItem> items;

  const TribuBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SafeArea(
      top: false,
      child: Align(
        // Largeur bornée + alignée à gauche : barre compacte en desktop/tablette,
        // sans la faire flotter (aucun effet sur mobile, plus étroit).
        // heightFactor: 1.0 → l'Align épouse la hauteur de la barre (sinon il
        // s'étire et la centre verticalement dans la page) ; centré horizontalement
        // en bas, comme à l'origine, mais avec largeur bornée.
        alignment: Alignment.center,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.outline),
              boxShadow: [
                BoxShadow(
                  color: colors.textPrimary.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _BarItem(
                      item: items[i],
                      selected: i == selectedIndex,
                      colors: colors,
                      onTap: () => onChanged(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  final TribuBottomBarItem item;
  final bool selected;
  final AppColors colors;
  final VoidCallback onTap;

  const _BarItem({
    required this.item,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? colors.onAccentSoft : colors.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 48,
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? item.selectedIcon : item.icon, size: 20, color: fg),
            // Le label n'apparaît que sur l'onglet actif → barre épurée.
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class TribuBottomBarItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const TribuBottomBarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}
