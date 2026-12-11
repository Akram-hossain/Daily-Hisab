import 'package:flutter/material.dart';

import '../../theme/palette.dart';

IconData iconFor(String key) {
  switch (key) {
    case 'food':
      return Icons.restaurant_outlined;
    case 'bazar':
      return Icons.shopping_basket_outlined;
    case 'travel':
      return Icons.directions_bus_outlined;
    case 'bill':
      return Icons.bolt_outlined;
    case 'health':
      return Icons.medical_services_outlined;
    case 'education':
      return Icons.menu_book_outlined;
    case 'family':
      return Icons.group_outlined;
    case 'wage':
      return Icons.payments_outlined;
    case 'biz':
      return Icons.storefront_outlined;
    case 'rent':
      return Icons.home_outlined;
    case 'gift':
      return Icons.card_giftcard_outlined;
    default:
      return Icons.more_horiz;
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.icon,
    required this.colorKey,
    this.size = 38,
    this.plain = false,
  });

  final String icon;
  final String colorKey;
  final double size;

  /// Grey chrome rather than a category colour — used in Settings rows.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: plain ? c.tintGrey : c.tintFor(colorKey),
        shape: BoxShape.circle,
      ),
      child: Icon(
        iconFor(icon),
        size: size * 0.45,
        color: plain ? c.textBright : c.inkFor(colorKey),
      ),
    );
  }
}
