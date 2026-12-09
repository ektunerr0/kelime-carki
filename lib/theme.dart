import 'package:flutter/material.dart';

class AppColors {
  // Arka plan: koyu bal / kehribar
  static const bgTop = Color(0xFF4A2A0C);
  static const bgBottom = Color(0xFF1E1206);

  static const gold = Color(0xFFFFB627);
  static const ink = Color(0xFF3B2410);

  // Petek renkleri
  static const cell = Color(0xFFFFF1CF); // boş petek
  static const cellBorder = Color(0xFFE2A93B);
  static const selecting = Color(0xFFFFD23F); // kaydırırken: sarı
  static const correct = Color(0xFF2ECC71); // doğru: yeşil
  static const found = Color(0xFF3FAE5A); // bulunmuş kelime
  static const wrong = Color(0xFFE53935); // yanlış: kırmızı
  static const hint = Color(0xFF29B6F6); // joker ile gösterilen harf
}

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, AppColors.bgBottom],
        ),
      ),
      child: child,
    );
  }
}

class CoinChip extends StatelessWidget {
  const CoinChip({super.key, required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on, color: AppColors.gold, size: 20),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Text(
              '$coins',
              key: ValueKey(coins),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
