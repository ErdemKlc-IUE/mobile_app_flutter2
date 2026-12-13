import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';
import '../services/pdf_export.dart';
import '../services/report_export.dart';

enum _ExportKind { pdf, excel }

/// Araç çubuğundaki dışa aktarma düğmesi. Yöneticinin verdiği izne göre:
/// PDF ve Excel ikisi de açıksa menü, biri açıksa tek düğme gösterir;
/// ikisi de kapalıysa hiç görünmez.
class ExportButton extends StatelessWidget {
  /// Paylaşılacak raporu üretir; null ise düğme pasiftir (veri yok).
  final ReportTable Function()? report;
  const ExportButton({super.key, required this.report});

  Future<void> _run(BuildContext context, _ExportKind kind) async {
    final build = report;
    if (build == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final table = build();
      if (kind == _ExportKind.pdf) {
        await PdfExport.share(table);
      } else {
        await ExcelExport.share(table);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.exportFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppConfig>(
      valueListenable: appConfig.current,
      builder: (context, config, _) {
        final pdf = config.exportPdf, excel = config.exportExcel;
        if (!pdf && !excel) return const SizedBox.shrink();
        if (pdf && excel) {
          return PopupMenuButton<_ExportKind>(
            icon: const Icon(Icons.ios_share),
            tooltip: AppStrings.exportTitle,
            enabled: report != null,
            color: AppColors.cardBackground,
            onSelected: (k) => _run(context, k),
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: _ExportKind.pdf,
                  child: _item(
                      Icons.picture_as_pdf_outlined, AppStrings.exportPdf)),
              PopupMenuItem(
                  value: _ExportKind.excel,
                  child: _item(Icons.grid_on, AppStrings.exportExcel)),
            ],
          );
        }
        final kind = pdf ? _ExportKind.pdf : _ExportKind.excel;
        return IconButton(
          icon: Icon(pdf ? Icons.picture_as_pdf_outlined : Icons.grid_on),
          tooltip: pdf ? AppStrings.exportPdf : AppStrings.exportExcel,
          onPressed: report == null ? null : () => _run(context, kind),
        );
      },
    );
  }

  Widget _item(IconData icon, String label) => Row(children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppDimens.spacingSm),
        Flexible(
            child: Text(label, style: TextStyle(color: AppColors.textPrimary))),
      ]);
}
