import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/controllers/stats_budget_controller.dart';
import 'package:quan_ly_chi_tieu/models/budget_model.dart';

void main() {
  group('BudgetStatusItem - Logic tính toán & cảnh báo ngân sách', () {
    BudgetStatusItem createItem({
      required double limitAmount,
      required double spentAmount,
    }) {
      return BudgetStatusItem(
        budget: BudgetModel(
          id: 1,
          userId: 1,
          categoryId: 1,
          limitAmount: limitAmount,
          monthYear: '2026-12',
        ),
        categoryName: 'Ăn uống',
        iconCode: 0,
        colorValue: 0xFFE53935,
        spentAmount: spentAmount,
      );
    }

    test('Trạng thái An toàn khi chi tiêu dưới 80% hạn mức', () {
      final item = createItem(limitAmount: 1000000, spentAmount: 790000);

      expect(item.usageRatio, closeTo(0.79, 0.001));
      expect(item.usagePercent, closeTo(79.0, 0.1));
      expect(item.remainingAmount, 210000);
      expect(item.alertLevel, BudgetAlertLevel.safe);
    });

    test('Trạng thái Cảnh báo khi chi tiêu từ 80% đến đúng 100% hạn mức', () {
      final at80 = createItem(limitAmount: 1000000, spentAmount: 800000);
      final at100 = createItem(limitAmount: 1000000, spentAmount: 1000000);

      expect(at80.alertLevel, BudgetAlertLevel.warning);
      expect(at100.alertLevel, BudgetAlertLevel.warning);
      expect(at100.remainingAmount, 0);
    });

    test('Trạng thái Vượt mức khi chi tiêu lớn hơn 100% hạn mức', () {
      final item = createItem(limitAmount: 1000000, spentAmount: 1250000);

      expect(item.usageRatio, closeTo(1.25, 0.001));
      expect(item.remainingAmount, -250000);
      expect(item.alertLevel, BudgetAlertLevel.exceeded);
    });

    test('Không chia cho 0 khi limitAmount <= 0', () {
      final item = createItem(limitAmount: 0, spentAmount: 500000);

      expect(item.usageRatio, 0);
      expect(item.alertLevel, BudgetAlertLevel.safe);
    });
  });
}
