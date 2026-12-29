import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../widgets/app_background.dart';

/// Màn hình giới thiệu ứng dụng khi mở app.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onFinish, super.key});

  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_IntroPageData> _pages(SettingsController s) => [
        _IntroPageData(
          icon: Icons.account_balance_wallet_rounded,
          accentColor: const Color(0xFF0D9488),
          title: s.tr(
            'Quản lý chi tiêu thông minh',
            'Smart expense tracking',
          ),
          description: s.tr(
            'Ghi chép mọi khoản thu, chi hằng ngày nhanh chóng và phân loại rõ ràng theo từng danh mục.',
            'Record daily income and expenses quickly with clear category organization.',
          ),
        ),
        _IntroPageData(
          icon: Icons.pie_chart_rounded,
          accentColor: const Color(0xFF0284C7),
          title: s.tr(
            'Thống kê trực quan, chi tiết',
            'Visual, detailed statistics',
          ),
          description: s.tr(
            'Xem biểu đồ tròn tỷ lệ chi tiêu và biểu đồ cột 6 tháng gần nhất. Chạm vào từng phần để xem chi tiết.',
            'Explore category pie charts and 6-month bar charts. Tap any slice for full details.',
          ),
        ),
        _IntroPageData(
          icon: Icons.savings_rounded,
          accentColor: const Color(0xFF059669),
          title: s.tr(
            'Kiểm soát hạn mức ngân sách',
            'Stay within your budget',
          ),
          description: s.tr(
            'Đặt hạn mức chi tiêu theo tháng cho từng danh mục và nhận cảnh báo khi sắp chạm hoặc vượt mức.',
            'Set monthly limits per category and get alerts when nearing or exceeding them.',
          ),
        ),
        _IntroPageData(
          icon: Icons.file_download_outlined,
          accentColor: const Color(0xFF4F46E5),
          title: s.tr(
            'Báo cáo & giao diện linh hoạt',
            'Reports & flexible theme',
          ),
          description: s.tr(
            'Dễ dàng xuất dữ liệu ra file CSV để lưu trữ, đồng thời hỗ trợ chế độ Sáng / Tối dịu mắt.',
            'Export transactions to CSV anytime, with comfortable Light and Dark themes.',
          ),
        ),
      ];

  void _next(int total) {
    if (_currentIndex < total - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final SettingsController s = context.watch<SettingsController>();
    final List<_IntroPageData> pages = _pages(s);
    final bool isLast = _currentIndex == pages.length - 1;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                child: Column(
                  children: [
                    // Thanh tiêu đề trên cùng: tên ứng dụng + nút Bỏ qua
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                gradient: AppGradients.hero(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              s.tr(
                                'Quản lý chi tiêu',
                                'Expense Tracker',
                              ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        if (!isLast)
                          TextButton(
                            onPressed: widget.onFinish,
                            child: Text(
                              s.tr('Bỏ qua', 'Skip'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 64),
                      ],
                    ),

                    // Nội dung các trang giới thiệu
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: pages.length,
                        onPageChanged: (int index) {
                          setState(() => _currentIndex = index);
                        },
                        itemBuilder: (BuildContext _, int index) {
                          final _IntroPageData page = pages[index];
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 132,
                                height: 132,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: page.accentColor
                                      .withValues(alpha: 0.14),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 92,
                                    height: 92,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: page.accentColor,
                                      boxShadow: [
                                        BoxShadow(
                                          color: page.accentColor
                                              .withValues(alpha: 0.32),
                                          blurRadius: 22,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      page.icon,
                                      size: 46,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 36),
                              Text(
                                page.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                page.description,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  height: 1.5,
                                  color: colorScheme.onSurface
                                      .withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    // Chấm chỉ báo trang
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List<Widget>.generate(pages.length, (int i) {
                        final bool active = i == _currentIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: active ? 26 : 8,
                          decoration: BoxDecoration(
                            color: active
                                ? colorScheme.primary
                                : colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // Nút Tiếp theo / Bắt đầu ngay
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _next(pages.length),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: Text(
                          isLast
                              ? s.tr('Bắt đầu ngay', 'Get started')
                              : s.tr('Tiếp theo', 'Next'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroPageData {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;

  const _IntroPageData({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
  });
}
