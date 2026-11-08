/// How a finance category looks: its icon and colour.
///
/// The icon is stored as a Material Symbols name (`shopping_basket`); only the
/// names the built-in categories use are mapped, anything else gets a neutral
/// label icon. The colour is a palette key like every other entity colour.
library;

import 'package:flutter/material.dart';

import '../projects/entity_style.dart';

const Map<String, IconData> _icons = {
  'shopping_basket': Icons.shopping_basket_outlined,
  'restaurant': Icons.restaurant_outlined,
  'directions_bus': Icons.directions_bus_outlined,
  'receipt_long': Icons.receipt_long_outlined,
  'home': Icons.home_outlined,
  'health_and_safety': Icons.health_and_safety_outlined,
  'school': Icons.school_outlined,
  'shopping_bag': Icons.shopping_bag_outlined,
  'movie': Icons.movie_outlined,
  'flight': Icons.flight_outlined,
  'card_giftcard': Icons.card_giftcard_outlined,
  'more_horiz': Icons.more_horiz,
  'payments': Icons.payments_outlined,
  'storefront': Icons.storefront_outlined,
  'redeem': Icons.redeem_outlined,
  'trending_up': Icons.trending_up,
};

/// The icon of a category whose stored icon name is [name].
IconData financeCategoryIcon(String? name) =>
    _icons[name] ?? Icons.label_outline;

/// The colour of a category whose stored colour key is [key], or null.
Color? financeCategoryColour(String? key) => entityColour(key);
