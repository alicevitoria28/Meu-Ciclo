import 'package:flutter/material.dart';

class NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const NavItem(this.icon, this.selectedIcon, this.label);
}

/// Barra de navegação flutuante, feita à mão para ter contraste garantido:
/// item ativo = "pílula" colorida com ícone escuro; inativos = ícone e texto claros.
class AppNavBar extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  final Color background;
  final Color activeBackground;
  final Color activeForeground;
  final Color inactiveForeground;
  final Color borderColor;

  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
    required this.background,
    required this.activeBackground,
    required this.activeForeground,
    required this.inactiveForeground,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: borderColor),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _tile(i, i == index)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tile(int i, bool selected) {
    final it = items[i];
    final fg = selected ? activeForeground : inactiveForeground;
    // Expõe o estado da aba aos leitores de tela além do feedback visual.
    return Semantics(
      button: true,
      selected: selected,
      label: it.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? activeBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? it.selectedIcon : it.icon, size: 24, color: fg),
            const SizedBox(height: 3),
            Text(
              it.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: fg),
            ),
          ]),
        ),
      ),
    );
  }
}
