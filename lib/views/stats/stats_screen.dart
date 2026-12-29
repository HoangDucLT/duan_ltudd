import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/stats_budget_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../../models/transaction_model.dart';
import '../../services/stats_budget_dao.dart';
import '../transactions/transaction_widgets.dart';
import 'budget_screen.dart';

/// Màn hình Thống kê (Thành viên 3):
/// - Bộ chọn tháng/năm & nút Xuất CSV trên AppBar.
/// - Biểu đồ tròn (PieChart) tỷ lệ chi tiêu theo danh mục.
/// - Biểu đồ cột (BarChart) so sánh Thu vs Chi 6 tháng gần nhất.
/// - Nút điều hướng sang màn hình Quản lý Hạn mức ngân sách.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _touchedPieIndex = -1;

  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);

  /// Xử lý khi người dùng bấm nút Xuất CSV trên AppBar.
  Future<void> _handleExportCsv(StatsBudgetController controller) async {
    final int exportedCount = await controller.exportCurrentMonthCsv();
    if (!mounted) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (exportedCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Đã xuất $exportedCount giao dịch tháng ${controller.selectedMonthYear}.',
          ),
        ),
      );
    } else if (exportedCount == 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Tháng ${controller.selectedMonthYear} chưa có giao dịch nào để xuất.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Xuất CSV thất bại. Vui lòng thử lại.'),
        ),
      );
    }
  }

  /// Mở hộp thoại chọn nhanh tháng và năm.
  Future<void> _pickMonthYear(StatsBudgetController controller) async {
    int tempYear = controller.selectedMonth.year;
    int tempMonth = controller.selectedMonth.month;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            final ColorScheme colorScheme = Theme.of(ctx).colorScheme;
            return AlertDialog(
              title: const Text('Chọn tháng thống kê'),
              content: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setDialogState(() => tempYear--),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          'Năm $tempYear',
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        IconButton(
                          onPressed: () => setDialogState(() => tempYear++),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.6,
                      ),
                      itemCount: 12,
                      itemBuilder: (BuildContext _, int index) {
                        final int month = index + 1;
                        final bool isSelected = month == tempMonth;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setDialogState(() => tempMonth = month),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'T$month',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    controller.changeMonth(DateTime(tempYear, tempMonth));
                  },
                  child: const Text('Áp dụng'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final StatsBudgetController controller =
        context.watch<StatsBudgetController>();
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Thống kê'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: controller.isExporting
                  ? null
                  : () => _handleExportCsv(controller),
              icon: controller.isExporting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    )
                  : const Icon(Icons.file_download_outlined, size: 20),
              label: const Text('Xuất CSV'),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.loadAllData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
          children: [
            // 1. Bộ chọn tháng/năm
            _MonthSelectorCard(
              selectedMonth: controller.selectedMonth,
              onPrevious: controller.previousMonth,
              onNext: controller.nextMonth,
              onTapMonth: () => _pickMonthYear(controller),
            ),
            const SizedBox(height: 12),

            // 2. Nút chuyển nhanh sang Quản lý Hạn mức ngân sách
            _BudgetShortcutCard(
              budgetCount: controller.budgetItems.length,
              exceededCount: controller.exceededBudgetCount,
              warningCount: controller.warningBudgetCount,
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BudgetScreen(),
                  ),
                );
                if (mounted) {
                  controller.loadAllData();
                }
              },
            ),
            const SizedBox(height: 16),

            if (controller.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (controller.errorMessage != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    controller.errorMessage!,
                    style: TextStyle(color: colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              // 3. Tóm tắt Thu / Chi / Chênh lệch của tháng đang chọn
              _MonthlySummaryCard(
                totalIncome: controller.totalIncomeInMonth,
                totalExpense: controller.totalExpenseInMonth,
                balance: controller.balanceInMonth,
                currencyFormat: _currencyFormat,
              ),
              const SizedBox(height: 16),

              // 4. Biểu đồ tròn (PieChart) theo danh mục (Chi tiêu / Thu nhập)
              _buildExpensePieSection(context, controller),
              const SizedBox(height: 16),

              // 5. Biểu đồ cột (BarChart) Thu vs Chi 6 tháng gần nhất
              _buildSixMonthsBarSection(context, controller),
            ],
          ],
        ),
      ),
    );
  }

  /// Mở bottom sheet hiển thị đầy đủ thông tin và danh sách giao dịch
  /// của danh mục được chọn trên biểu đồ tròn.
  void _showCategoryDetail(
    BuildContext context,
    StatsBudgetController controller,
    CategoryExpenseStat stat,
    double total,
  ) {
    final String monthYear = controller.selectedMonthYear;
    final String type = controller.pieType;
    final List<TransactionModel> txs = context
        .read<TransactionController>()
        .transactions
        .where((TransactionModel t) =>
            t.categoryId == stat.categoryId &&
            t.type == type &&
            t.date.startsWith(monthYear))
        .toList();

    final double percent = total > 0 ? (stat.totalAmount / total) * 100 : 0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return _CategoryDetailSheet(
          stat: stat,
          monthLabel:
              '${controller.selectedMonth.month.toString().padLeft(2, '0')}/${controller.selectedMonth.year}',
          isExpense: type == 'expense',
          percent: percent,
          transactions: txs,
          currencyFormat: _currencyFormat,
        );
      },
    );
  }

  /// Khối Biểu đồ tròn hiển thị tỷ lệ chi tiêu / thu nhập theo danh mục + chú thích.
  Widget _buildExpensePieSection(
    BuildContext context,
    StatsBudgetController controller,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final List<CategoryExpenseStat> items = controller.categoryExpenses;
    final double total = controller.totalPieAmountInMonth;
    final bool isExpense = controller.pieType == 'expense';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isExpense ? 'Chi tiêu theo danh mục' : 'Thu nhập theo danh mục',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (total > 0)
                  Text(
                    _currencyFormat.format(total),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: isExpense
                          ? colorScheme.error
                          : colorScheme.tertiary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'expense',
                    label: Text('Chi tiêu'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 16),
                  ),
                  ButtonSegment<String>(
                    value: 'income',
                    label: Text('Thu nhập'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 16),
                  ),
                ],
                selected: {controller.pieType},
                onSelectionChanged: (Set<String> selection) {
                  setState(() => _touchedPieIndex = -1);
                  controller.setPieType(selection.first);
                },
              ),
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    isExpense
                        ? 'Chưa có khoản chi nào trong tháng ${controller.selectedMonthYear}.'
                        : 'Chưa có khoản thu nào trong tháng ${controller.selectedMonthYear}.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 220,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 42,
                    pieTouchData: PieTouchData(
                      touchCallback: (
                        FlTouchEvent event,
                        PieTouchResponse? pieTouchResponse,
                      ) {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          if (_touchedPieIndex != -1) {
                            setState(() => _touchedPieIndex = -1);
                          }
                          return;
                        }
                        final int idx = pieTouchResponse
                            .touchedSection!.touchedSectionIndex;
                        if (event is FlTapUpEvent &&
                            idx >= 0 &&
                            idx < items.length) {
                          setState(() => _touchedPieIndex = -1);
                          _showCategoryDetail(
                            context,
                            controller,
                            items[idx],
                            total,
                          );
                          return;
                        }
                        if (idx != _touchedPieIndex) {
                          setState(() => _touchedPieIndex = idx);
                        }
                      },
                    ),
                    sections: List<PieChartSectionData>.generate(
                      items.length,
                      (int index) {
                        final CategoryExpenseStat item = items[index];
                        final bool isTouched = index == _touchedPieIndex;
                        final double percent =
                            total > 0 ? (item.totalAmount / total) * 100 : 0;

                        return PieChartSectionData(
                          color: Color(item.colorValue),
                          value: item.totalAmount,
                          title: percent >= 6
                              ? '${percent.toStringAsFixed(1)}%'
                              : '',
                          radius: isTouched ? 64 : 54,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Chạm vào biểu đồ hoặc danh mục để xem chi tiết',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              // Chú thích màu sắc, tên danh mục, tỷ lệ và số tiền VNĐ (chạm để xem chi tiết)
              ...items.map((CategoryExpenseStat item) {
                final double percent =
                    total > 0 ? (item.totalAmount / total) * 100 : 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () =>
                      _showCategoryDetail(context, controller, item, total),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Color(item.colorValue),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          iconFromCode(item.iconCode),
                          size: 18,
                          color: Color(item.colorValue),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.categoryName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '${percent.toStringAsFixed(1)}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _currencyFormat.format(item.totalAmount),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  /// Khối Biểu đồ cột so sánh Thu vs Chi trong 6 tháng gần nhất.
  Widget _buildSixMonthsBarSection(
    BuildContext context,
    StatsBudgetController controller,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final List<MonthlyIncomeExpenseStat> stats = controller.sixMonthsStats;

    // Màu cột lấy từ ColorScheme (Light: #059669/#DC2626, Dark: #34D399/#F87171)
    final Color incomeColor = colorScheme.tertiary;
    final Color expenseColor = colorScheme.error;

    // Tìm giá trị lớn nhất để đặt trần trục Y hợp lý
    double maxVal = 0;
    for (final MonthlyIncomeExpenseStat s in stats) {
      if (s.totalIncome > maxVal) maxVal = s.totalIncome;
      if (s.totalExpense > maxVal) maxVal = s.totalExpense;
    }
    final double maxY = maxVal == 0 ? 1000000 : maxVal * 1.2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thu & Chi 6 tháng gần nhất',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // Chú thích 2 màu Thu / Chi
            Row(
              children: [
                _LegendDot(color: incomeColor, label: 'Thu nhập'),
                const SizedBox(width: 16),
                _LegendDot(color: expenseColor, label: 'Chi tiêu'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 230,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (double value) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (BarChartGroupData group) =>
                          colorScheme.inverseSurface,
                      getTooltipItem: (
                        BarChartGroupData group,
                        int groupIndex,
                        BarChartRodData rod,
                        int rodIndex,
                      ) {
                        final String label =
                            rodIndex == 0 ? 'Thu' : 'Chi';
                        final String month = stats[groupIndex].monthYear;
                        return BarTooltipItem(
                          '$month\n$label: ${_currencyFormat.format(rod.toY)}',
                          TextStyle(
                            color: colorScheme.onInverseSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          return SideTitleWidget(
                            meta: meta,
                            space: 6,
                            child: Text(
                              _compactMoney(value),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final int idx = value.toInt();
                          if (idx < 0 || idx >= stats.length) {
                            return const SizedBox.shrink();
                          }
                          // Chuyển '2026-12' -> '12/26' cho gọn
                          final List<String> parts =
                              stats[idx].monthYear.split('-');
                          final String shortLabel = parts.length == 2
                              ? '${parts[1]}/${parts[0].substring(2)}'
                              : stats[idx].monthYear;

                          return SideTitleWidget(
                            meta: meta,
                            space: 6,
                            child: Text(
                              shortLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List<BarChartGroupData>.generate(
                    stats.length,
                    (int index) {
                      final MonthlyIncomeExpenseStat item = stats[index];
                      return BarChartGroupData(
                        x: index,
                        barsSpace: 4,
                        barRods: [
                          BarChartRodData(
                            toY: item.totalIncome,
                            color: incomeColor,
                            width: 11,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            toY: item.totalExpense,
                            color: expenseColor,
                            width: 11,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rút gọn nhãn trục Y (ví dụ: 1.5tr, 500k).
  String _compactMoney(double value) {
    if (value == 0) return '0';
    if (value >= 1000000) {
      final double tr = value / 1000000;
      return tr % 1 == 0
          ? '${tr.toInt()}tr'
          : '${tr.toStringAsFixed(1)}tr';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()}k';
    }
    return value.toInt().toString();
  }
}

/// Thanh chọn tháng/năm ở đầu màn hình Thống kê.
class _MonthSelectorCard extends StatelessWidget {
  final DateTime selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTapMonth;

  const _MonthSelectorCard({
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onTapMonth,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String label =
        'Tháng ${selectedMonth.month.toString().padLeft(2, '0')}/${selectedMonth.year}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: onPrevious,
              tooltip: 'Tháng trước',
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            InkWell(
              onTap: onTapMonth,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onNext,
              tooltip: 'Tháng sau',
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ điều hướng sang màn hình Quản lý Hạn mức ngân sách.
class _BudgetShortcutCard extends StatelessWidget {
  final int budgetCount;
  final int exceededCount;
  final int warningCount;
  final VoidCallback onTap;

  const _BudgetShortcutCard({
    required this.budgetCount,
    required this.exceededCount,
    required this.warningCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    String subtitleText;
    Color? badgeColor;

    if (exceededCount > 0) {
      subtitleText = 'Có $exceededCount danh mục vượt hạn mức!';
      badgeColor = colorScheme.error;
    } else if (warningCount > 0) {
      subtitleText = 'Có $warningCount danh mục sắp chạm hạn mức (>= 80%).';
      badgeColor = Colors.orange.shade700;
    } else if (budgetCount > 0) {
      subtitleText = 'Đang theo dõi $budgetCount hạn mức trong tháng.';
      badgeColor = colorScheme.primary;
    } else {
      subtitleText = 'Thiết lập hạn mức chi tiêu theo từng danh mục.';
      badgeColor = colorScheme.onSurfaceVariant;
    }

    return Card(
      color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: const Icon(Icons.account_balance_wallet_rounded),
        ),
        title: Text(
          'Hạn mức ngân sách',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitleText,
          style: textTheme.bodySmall?.copyWith(
            color: badgeColor,
            fontWeight:
                exceededCount > 0 ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ),
    );
  }
}

/// Thẻ tóm tắt Tổng Thu, Tổng Chi và Chênh lệch của tháng đang chọn.
class _MonthlySummaryCard extends StatelessWidget {
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final NumberFormat currencyFormat;

  const _MonthlySummaryCard({
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    final Color incomeColor = colorScheme.tertiary;
    final Color expenseColor = colorScheme.error;
    final Color balanceColor = balance >= 0 ? colorScheme.primary : expenseColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: _SummaryColumn(
                label: 'Thu nhập',
                amountText: currencyFormat.format(totalIncome),
                color: incomeColor,
              ),
            ),
            Container(
              width: 1,
              height: 36,
              color: colorScheme.outlineVariant,
            ),
            Expanded(
              child: _SummaryColumn(
                label: 'Chi tiêu',
                amountText: currencyFormat.format(totalExpense),
                color: expenseColor,
              ),
            ),
            Container(
              width: 1,
              height: 36,
              color: colorScheme.outlineVariant,
            ),
            Expanded(
              child: _SummaryColumn(
                label: 'Chênh lệch',
                amountText: currencyFormat.format(balance),
                color: balanceColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String amountText;
  final Color color;

  const _SummaryColumn({
    required this.label,
    required this.amountText,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              amountText,
              style: textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Bottom sheet hiển thị đầy đủ thông tin và toàn bộ giao dịch của một danh mục
/// khi người dùng chạm vào phần tương ứng trên biểu đồ tròn hoặc danh sách chú thích.
class _CategoryDetailSheet extends StatelessWidget {
  final CategoryExpenseStat stat;
  final String monthLabel;
  final bool isExpense;
  final double percent;
  final List<TransactionModel> transactions;
  final NumberFormat currencyFormat;

  const _CategoryDetailSheet({
    required this.stat,
    required this.monthLabel,
    required this.isExpense,
    required this.percent,
    required this.transactions,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color catColor = Color(stat.colorValue);
    final Color amountColor =
        isExpense ? colorScheme.error : colorScheme.tertiary;
    final DateFormat dateFormat = DateFormat('dd/MM/yyyy');

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: catColor.withValues(alpha: 0.16),
                    child: Icon(
                      iconFromCode(stat.iconCode),
                      color: catColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stat.categoryName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${isExpense ? 'Chi tiêu' : 'Thu nhập'} • Tháng $monthLabel',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryColumn(
                          label: 'Tổng tiền',
                          amountText: currencyFormat.format(stat.totalAmount),
                          color: amountColor,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: colorScheme.outlineVariant,
                      ),
                      Expanded(
                        child: _SummaryColumn(
                          label: 'Tỷ lệ',
                          amountText: '${percent.toStringAsFixed(1)}%',
                          color: catColor,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: colorScheme.outlineVariant,
                      ),
                      Expanded(
                        child: _SummaryColumn(
                          label: 'Số giao dịch',
                          amountText: '${transactions.length}',
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Danh sách giao dịch',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (transactions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Không tìm thấy giao dịch chi tiết.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: transactions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (BuildContext ctx, int index) {
                      final TransactionModel tx = transactions[index];
                      final String formattedDate =
                          dateFormat.format(DateTime.parse(tx.date));
                      return Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          onTap: () {
                            Navigator.of(context).pop();
                            openTransactionForm(ctx, tx);
                          },
                          leading: Icon(
                            iconFromCode(stat.iconCode),
                            color: catColor,
                          ),
                          title: Text(
                            tx.note.isEmpty ? 'Không có ghi chú' : tx.note,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontStyle: tx.note.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              color: tx.note.isEmpty
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            formattedDate,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: Text(
                            '${tx.isIncome ? '+' : '-'}${currencyFormat.format(tx.amount)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: amountColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
