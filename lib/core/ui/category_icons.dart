import 'package:flutter/material.dart';

/// The drawn icon that stands for each emoji a category or account can carry.
///
/// The emoji stays what is stored, backed up and synced — this is only how it
/// is shown on the phone, so existing data needs no migration and the macOS
/// app keeps its emoji.
const _icons = <String, IconData>{
  // Categories (every choice in the category icon picker).
  '🍔': Icons.restaurant_rounded,
  '🚕': Icons.directions_car_rounded,
  '🛒': Icons.shopping_bag_rounded,
  '🧾': Icons.receipt_long_rounded,
  '🎬': Icons.movie_rounded,
  '💊': Icons.medication_rounded,
  '🏠': Icons.home_rounded,
  '📦': Icons.inventory_2_rounded,
  '☕': Icons.local_cafe_rounded,
  '🍺': Icons.sports_bar_rounded,
  '🎁': Icons.redeem_rounded,
  '✈': Icons.flight_rounded,
  '⛽': Icons.local_gas_station_rounded,
  '📱': Icons.smartphone_rounded,
  '💡': Icons.lightbulb_rounded,
  '👕': Icons.checkroom_rounded,
  '🏥': Icons.local_hospital_rounded,
  '🎓': Icons.school_rounded,
  '🐶': Icons.pets_rounded,
  '💇': Icons.content_cut_rounded,
  '🏋': Icons.fitness_center_rounded,
  '🎮': Icons.sports_esports_rounded,
  '📚': Icons.menu_book_rounded,
  '🚌': Icons.directions_bus_rounded,
  '💳': Icons.credit_card_rounded,
  '💰': Icons.paid_rounded,
  '🍎': Icons.shopping_basket_rounded,
  '🌮': Icons.fastfood_rounded,
  '🎧': Icons.headphones_rounded,
  '🛍': Icons.shopping_cart_rounded,
  '🏦': Icons.account_balance_rounded,
  '🛡': Icons.shield_rounded,
  '📺': Icons.tv_rounded,
  '🌐': Icons.language_rounded,
  '💧': Icons.water_drop_rounded,
  '🅿': Icons.local_parking_rounded,
  '🚗': Icons.garage_rounded,
  '📈': Icons.show_chart_rounded,
  '💼': Icons.work_rounded,
  '🎗': Icons.volunteer_activism_rounded,
  '👶': Icons.child_care_rounded,
  '🐾': Icons.cruelty_free_rounded,
  '🧺': Icons.local_laundry_service_rounded,
  '🖥': Icons.computer_rounded,
  '🎂': Icons.cake_rounded,
  '🧳': Icons.luggage_rounded,
  '🍕': Icons.local_pizza_rounded,
  '🧧': Icons.currency_rupee_rounded,
  '🔧': Icons.build_rounded,
  '🧴': Icons.soap_rounded,
  // Only in the custom account type picker.
  '🪙': Icons.monetization_on_rounded,
  '📉': Icons.trending_down_rounded,
  '👴': Icons.elderly_rounded,
  '🎯': Icons.track_changes_rounded,
  '🔑': Icons.key_rounded,
  '🌱': Icons.spa_rounded,
  '♻': Icons.recycling_rounded,
  '💸': Icons.payments_rounded,
  '🏆': Icons.emoji_events_rounded,
  '🐷': Icons.savings_rounded,
  '⚡': Icons.bolt_rounded,
  '🌍': Icons.public_rounded,
  '🔒': Icons.lock_rounded,
  '🏢': Icons.apartment_rounded,
  // Only in the event picker.
  '🎉': Icons.celebration_rounded,
  '🏗': Icons.construction_rounded,
  '🔖': Icons.bookmark_rounded,
  '🏖': Icons.beach_access_rounded,
  // Placeholders used when an expense's category is missing.
  '🔁': Icons.repeat_rounded,
};

/// Spoken names for the icon pickers.
const _names = <String, String>{
  '🍔': 'Food',
  '🚕': 'Travel',
  '🛒': 'Shopping',
  '🧾': 'Bills',
  '🎬': 'Films',
  '💊': 'Medicine',
  '🏠': 'Home',
  '📦': 'Box',
  '☕': 'Coffee',
  '🍺': 'Drinks',
  '🎁': 'Gifts',
  '✈': 'Flights',
  '⛽': 'Fuel',
  '📱': 'Phone',
  '💡': 'Electricity',
  '👕': 'Clothes',
  '🏥': 'Hospital',
  '🎓': 'Education',
  '🐶': 'Pets',
  '💇': 'Haircut',
  '🏋': 'Gym',
  '🎮': 'Games',
  '📚': 'Books',
  '🚌': 'Bus',
  '💳': 'Card',
  '💰': 'Money',
  '🍎': 'Groceries',
  '🌮': 'Snacks',
  '🎧': 'Music',
  '🛍': 'Shopping cart',
  '🏦': 'Bank',
  '🛡': 'Insurance',
  '📺': 'TV',
  '🌐': 'Internet',
  '💧': 'Water',
  '🅿': 'Parking',
  '🚗': 'Car',
  '📈': 'Investments',
  '💼': 'Work',
  '🎗': 'Donations',
  '👶': 'Baby',
  '🐾': 'Pet care',
  '🧺': 'Laundry',
  '🖥': 'Computer',
  '🎂': 'Birthdays',
  '🧳': 'Holiday',
  '🍕': 'Pizza',
  '🧧': 'Cash gifts',
  '🔧': 'Repairs',
  '🧴': 'Personal care',
  '🪙': 'Coin',
  '📉': 'Falling chart',
  '👴': 'Retirement',
  '🎯': 'Target',
  '🔑': 'Key',
  '🌱': 'Plant',
  '♻': 'Recycling',
  '💸': 'Cash',
  '🏆': 'Trophy',
  '🐷': 'Piggy bank',
  '⚡': 'Power',
  '🌍': 'World',
  '🔒': 'Lock',
  '🏢': 'Building',
  '🎉': 'Party',
  '🏗': 'Building work',
  '🔖': 'Bookmark',
  '🏖': 'Beach',
};

/// Some emoji are stored with a trailing "show as emoji" mark, some without.
String _key(String emoji) => emoji.replaceAll('\uFE0F', '').trim();

/// Null when [emoji] has no drawn counterpart — a restored backup can hold any
/// emoji at all, and that one is then shown as itself.
IconData? iconForEmoji(String emoji) => _icons[_key(emoji)];

String nameForEmoji(String emoji) => _names[_key(emoji)] ?? emoji;

/// A category's icon at [size], drawn if possible, otherwise its emoji.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.emoji, {super.key, required this.size, this.color});

  final String emoji;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final icon = iconForEmoji(emoji);
    if (icon != null) return Icon(icon, size: size, color: color);
    return SizedBox.square(
      dimension: size,
      child: FittedBox(
        child: Text(emoji, style: const TextStyle(fontSize: 20, height: 1.15)),
      ),
    );
  }
}
