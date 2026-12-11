import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Every icon a category can wear, in the order the picker shows them:
/// the everyday spending first, then the things money comes from, then
/// the rest. The map is the single source — the picker reads its keys,
/// so an icon can never exist in one place and not the other.
///
/// Keys are stored in the database, so renaming one orphans the
/// categories that use it. Add freely; rename never.
const categoryIcons = <String, IconData>{
  // Day to day.
  'bazar': Icons.shopping_basket_outlined,
  'food': Icons.restaurant_outlined,
  'tea': Icons.local_cafe_outlined,
  'snacks': Icons.bakery_dining_outlined,
  'travel': Icons.directions_bus_outlined,
  'taxi': Icons.local_taxi_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'bike': Icons.two_wheeler_outlined,
  'car': Icons.directions_car_outlined,

  // The house.
  'rent': Icons.home_outlined,
  'bill': Icons.bolt_outlined,
  'water': Icons.water_drop_outlined,
  'gas': Icons.local_fire_department_outlined,
  'internet': Icons.wifi_outlined,
  'phone': Icons.smartphone_outlined,
  'repair': Icons.handyman_outlined,
  'tools': Icons.build_outlined,
  'furniture': Icons.chair_outlined,
  'laundry': Icons.local_laundry_service_outlined,

  // People.
  'family': Icons.group_outlined,
  'baby': Icons.child_friendly_outlined,
  'education': Icons.menu_book_outlined,
  'health': Icons.medical_services_outlined,
  'medicine': Icons.medication_outlined,
  'gift': Icons.card_giftcard_outlined,
  'charity': Icons.volunteer_activism_outlined,
  'mosque': Icons.mosque_outlined,
  'pet': Icons.pets_outlined,

  // Wants.
  'clothes': Icons.checkroom_outlined,
  'salon': Icons.content_cut_outlined,
  'sports': Icons.sports_soccer_outlined,
  'movie': Icons.movie_outlined,
  'music': Icons.music_note_outlined,
  'game': Icons.sports_esports_outlined,
  'subscription': Icons.subscriptions_outlined,
  'party': Icons.celebration_outlined,
  'travel_trip': Icons.flight_outlined,

  // Money coming in.
  'wage': Icons.payments_outlined,
  'biz': Icons.storefront_outlined,
  'freelance': Icons.laptop_mac_outlined,
  'sale': Icons.sell_outlined,
  'bonus': Icons.workspace_premium_outlined,
  'interest': Icons.savings_outlined,
  'dividend': Icons.trending_up_outlined,
  'remittance': Icons.send_to_mobile_outlined,
  'pension': Icons.elderly_outlined,
  'refund': Icons.replay_outlined,
  'harvest': Icons.agriculture_outlined,
  'livestock': Icons.grass_outlined,
  'tuition': Icons.school_outlined,

  // Money moving around.
  'bank': Icons.account_balance_outlined,
  'card': Icons.credit_card_outlined,
  'loan': Icons.request_quote_outlined,
  'tax': Icons.receipt_long_outlined,
  'fee': Icons.description_outlined,
  'other': Icons.more_horiz,
};

IconData iconFor(String key) => categoryIcons[key] ?? Icons.more_horiz;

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
