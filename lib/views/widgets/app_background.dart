import 'package:flutter/material.dart';

/// Nền gradient đa tầng dịu mắt (Emerald Lagoon × Deep Ocean) cho toàn ứng dụng.
///
/// Tự động thích ứng theo Light / Dark Mode và giữ độ tương phản chữ cao.
class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Color> baseColors = isDark
        ? const <Color>[
            Color(0xFF071A1D),
            Color(0xFF0B1424),
            Color(0xFF10172D),
          ]
        : const <Color>[
            Color(0xFFECFBF7),
            Color(0xFFF1F6FC),
            Color(0xFFEDF1FD),
          ];

    final Color topGlow = isDark
        ? const Color(0xFF2DD4BF).withValues(alpha: 0.14)
        : const Color(0xFF14B8A6).withValues(alpha: 0.13);

    final Color bottomGlow = isDark
        ? const Color(0xFF38BDF8).withValues(alpha: 0.11)
        : const Color(0xFF38BDF8).withValues(alpha: 0.11);

    final Color sideGlow = isDark
        ? const Color(0xFF818CF8).withValues(alpha: 0.08)
        : const Color(0xFFA7F3D0).withValues(alpha: 0.22);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: baseColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ánh sáng nền nhẹ góc trên phải
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.85),
                  radius: 1.05,
                  colors: <Color>[topGlow, Colors.transparent],
                ),
              ),
            ),
          ),
          // Ánh sáng nền nhẹ góc trái giữa
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.95, -0.15),
                  radius: 0.9,
                  colors: <Color>[sideGlow, Colors.transparent],
                ),
              ),
            ),
          ),
          // Ánh sáng nền nhẹ góc dưới trái
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.7, 0.95),
                  radius: 1.0,
                  colors: <Color>[bottomGlow, Colors.transparent],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Dải màu thương hiệu dùng chung cho thẻ số dư, logo và avatar nổi bật.
class AppGradients {
  AppGradients._();

  static LinearGradient hero(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const <Color>[
              Color(0xFF0F766E),
              Color(0xFF0E7490),
              Color(0xFF1D4ED8),
            ]
          : const <Color>[
              Color(0xFF0D9488),
              Color(0xFF0F766E),
              Color(0xFF0369A1),
            ],
    );
  }
}
