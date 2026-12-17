import 'package:flutter/material.dart';

/// Icon + colour for each prayer in the "What do you want to pray?" menus, so
/// the home sheet and the locked-app gate always look the same.
({IconData icon, Color color}) prayerChoiceStyle(String type) {
  const gold = Color(0xFFE9B949);
  const blue = Color(0xFF1E5FFF);
  const red = Color(0xFFE5484D);
  return switch (type) {
    'rosary' => (icon: Icons.brightness_7, color: gold),
    'thanksgiving' => (icon: Icons.favorite, color: blue),
    'blessed_sacrament' => (icon: Icons.wb_sunny_outlined, color: gold),
    'holy_virgin' => (icon: Icons.local_florist, color: blue),
    'talk_with_god' => (icon: Icons.forum_outlined, color: blue),
    'saint_joseph' => (icon: Icons.eco_outlined, color: gold),
    'saint_michael' => (icon: Icons.shield_outlined, color: red),
    'before_meals' => (icon: Icons.restaurant, color: gold),
    'after_meals' => (icon: Icons.restaurant_menu, color: blue),
    _ => (icon: Icons.volunteer_activism, color: gold),
  };
}
