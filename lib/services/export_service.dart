import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'stats_budget_dao.dart';

/// Dịch vụ xuất dữ liệu giao dịch ra file CSV và chia sẻ qua hệ thống.
class ExportService {
  final StatsBudgetDao _dao = StatsBudgetDao();

  /// Xuất danh sách giao dịch của [userId] trong tháng [monthYear] (`YYYY-MM`)
  /// ra file `.csv` và mở hộp thoại chia sẻ/lưu file.
  ///
  /// Trả về số lượng giao dịch đã xuất (trả về `0` nếu tháng đó chưa có giao dịch).
  Future<int> exportMonthTransactionsToCsv({
    required int userId,
    required String monthYear,
  }) async {
    final List<TransactionExportRow> rows = await _dao.getTransactionsForExport(
      userId: userId,
      monthYear: monthYear,
    );

    if (rows.isEmpty) {
      return 0;
    }

    final NumberFormat amountFormat = NumberFormat('#,##0', 'vi_VN');
    final StringBuffer buffer = StringBuffer();

    // Dòng tiêu đề cột
    buffer.writeln('Ngày,Loại,Danh mục,Số tiền (VNĐ),Ghi chú');

    for (final TransactionExportRow row in rows) {
      final String typeLabel = row.type == 'income' ? 'Thu nhập' : 'Chi tiêu';
      final String formattedAmount = amountFormat.format(row.amount);

      buffer.writeln([
        _escapeCsvField(row.date),
        _escapeCsvField(typeLabel),
        _escapeCsvField(row.categoryName),
        _escapeCsvField(formattedAmount),
        _escapeCsvField(row.note),
      ].join(','));
    }

    // Thêm UTF-8 BOM (EF BB BF) để Microsoft Excel nhận diện đúng tiếng Việt
    final List<int> utf8Bom = [0xEF, 0xBB, 0xBF];
    final Uint8List csvBytes = Uint8List.fromList([
      ...utf8Bom,
      ...utf8.encode(buffer.toString()),
    ]);

    final String safeMonth = monthYear.replaceAll('-', '_');
    final String fileName = 'bao_cao_chi_tieu_$safeMonth.csv';

    if (kIsWeb) {
      // Trên trình duyệt Web không dùng được path_provider / dart:io File
      await Share.shareXFiles(
        [
          XFile.fromData(
            csvBytes,
            mimeType: 'text/csv',
            name: fileName,
          ),
        ],
        subject: 'Báo cáo chi tiêu tháng $monthYear',
        text: 'Đính kèm file báo cáo giao dịch tháng $monthYear (định dạng CSV).',
      );
      return rows.length;
    }

    // Lưu vào thư mục tạm của thiết bị (Android / iOS / Desktop)
    final Directory tempDir = await getTemporaryDirectory();
    final String filePath = p.join(tempDir.path, fileName);
    final File csvFile = File(filePath);
    await csvFile.writeAsBytes(csvBytes, flush: true);

    // Mở hộp thoại chia sẻ / lưu file của hệ điều hành
    await Share.shareXFiles(
      [
        XFile(
          csvFile.path,
          mimeType: 'text/csv',
        ),
      ],
      subject: 'Báo cáo chi tiêu tháng $monthYear',
      text: 'Đính kèm file báo cáo giao dịch tháng $monthYear (định dạng CSV).',
    );

    return rows.length;
  }

  /// Chuẩn hóa giá trị ô CSV: bọc dấu ngoặc kép nếu chứa dấu phẩy, xuống dòng hoặc ngoặc kép.
  String _escapeCsvField(String value) {
    final String cleaned = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (cleaned.contains(',') || cleaned.contains('"')) {
      final String escaped = cleaned.replaceAll('"', '""');
      return '"$escaped"';
    }
    return cleaned;
  }
}
