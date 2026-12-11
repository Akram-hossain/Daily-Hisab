import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../theme/palette.dart';
import 'village.dart';

/// Large title + optional trailing control, with the village behind it.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.caption,
    required this.title,
    this.trailing,
  });

  final String caption;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption.toUpperCase(),
                  style: AppText.caption.copyWith(color: c.text3),
                ),
                const SizedBox(height: 6),
                Text(title, style: AppText.title.copyWith(color: c.text)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.panel,
      shape: const CircleBorder(),
      elevation: Theme.of(context).brightness == Brightness.dark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 19, color: c.textBright),
        ),
      ),
    );
  }
}

/// Wraps a screen body with the base colour and the village artwork.
class VillageScaffold extends StatelessWidget {
  const VillageScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.c.base,
      child: Stack(children: [const VillageBackground(), child]),
    );
  }
}

class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final items = [
      (Icons.home_outlined, Icons.home, l.t('today')),
      (Icons.receipt_long_outlined, Icons.receipt_long, l.t('ledger')),
      null,
      (Icons.bar_chart_outlined, Icons.bar_chart, l.t('insight')),
      (Icons.adjust_outlined, Icons.adjust, l.t('limits')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.bar,
        border: Border(top: BorderSide(color: c.hair)),
      ),
      padding: EdgeInsets.fromLTRB(
        8,
        11,
        8,
        13 + MediaQuery.paddingOf(context).bottom * 0.5,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: items[i] == null
                  ? _AddButton(onTap: onAdd)
                  : _Tab(
                      item: items[i]!,
                      selected: _tabIndex(i) == index,
                      onTap: () => onSelect(_tabIndex(i)),
                    ),
            ),
        ],
      ),
    );
  }

  /// The raised add button sits in the middle of five slots but is not a
  /// tab, so slots 3 and 4 map to tabs 2 and 3.
  int _tabIndex(int slot) => slot > 2 ? slot - 1 : slot;
}

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.selected, required this.onTap});

  final (IconData, IconData, String) item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.accent : c.text4;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? item.$2 : item.$1, size: 21, color: color),
            const SizedBox(height: 6),
            Text(
              item.$3.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.72,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Transform.translate(
      offset: const Offset(0, -30),
      child: Center(
        child: Material(
          color: c.fill,
          shape: const CircleBorder(),
          elevation: 8,
          shadowColor: c.fill.withValues(alpha: 0.4),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(Icons.add, size: 26, color: c.onFill),
            ),
          ),
        ),
      ),
    );
  }
}
