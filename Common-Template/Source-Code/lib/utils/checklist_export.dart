import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/checklist_item.dart';
import '../models/gear_category.dart';
import '../models/trip.dart';

String buildChecklistCsv({
  required Trip trip,
  required List<ChecklistItem> items,
  required List<GearCategory> categories,
}) {
  final buffer = StringBuffer();
  buffer.writeln('Item,Quantity,Category,Status,Notes');
  for (final item in items) {
    final categoryName = _resolveCategoryName(item, categories);
    final status = item.isPacked ? 'Packed' : 'Not packed';
    buffer.writeln(
      [
        _csvEscape(item.itemName),
        item.quantity.toString(),
        _csvEscape(categoryName),
        _csvEscape(status),
        _csvEscape(item.notes),
      ].join(','),
    );
  }
  return buffer.toString();
}

Future<Uint8List> buildChecklistPdfBytes({
  required Trip trip,
  required List<ChecklistItem> items,
  required List<GearCategory> categories,
}) async {
  final doc = pw.Document(title: '${trip.destination} Packing Checklist');
  final total = items.length;
  final packed = items.where((item) => item.isPacked).length;
  final remaining = total - packed;
  final percent = total == 0 ? 0 : ((packed / total) * 100).round();

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        pw.Text(
          '${trip.destination} - Packing Checklist',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          '${trip.type.label}  |  ${_tripDateLabel(trip)}',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total: $total'),
              pw.Text('Packed: $packed'),
              pw.Text('Remaining: $remaining'),
              pw.Text(
                'Completion: $percent%',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        if (items.isEmpty)
          pw.Text('No items in this checklist yet.')
        else
          pw.TableHelper.fromTextArray(
            headers: const ['Status', 'Item', 'Qty', 'Category', 'Notes'],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 6,
            ),
            data: [
              for (final item in items)
                [
                  item.isPacked ? 'Packed' : 'Not packed',
                  item.itemName,
                  '${item.quantity}',
                  _resolveCategoryName(item, categories),
                  item.notes,
                ],
            ],
          ),
      ],
    ),
  );

  return doc.save();
}

Future<void> exportChecklistPdf({
  required Trip trip,
  required List<ChecklistItem> items,
  required List<GearCategory> categories,
}) async {
  final bytes = await buildChecklistPdfBytes(
    trip: trip,
    items: items,
    categories: categories,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: '${_safeFileName(trip.destination)}_checklist.pdf',
  );
}

Future<void> printChecklist({
  required Trip trip,
  required List<ChecklistItem> items,
  required List<GearCategory> categories,
}) async {
  await Printing.layoutPdf(
    name: '${trip.destination} Packing Checklist',
    onLayout: (_) => buildChecklistPdfBytes(
      trip: trip,
      items: items,
      categories: categories,
    ),
  );
}

String _resolveCategoryName(
  ChecklistItem item,
  List<GearCategory> categories,
) {
  final id = item.categoryId;
  if (id == null) return 'Uncategorized';
  for (final cat in categories) {
    if (cat.id == id && cat.isCustom == item.hasCustomCategory) {
      return cat.name;
    }
  }
  return 'Uncategorized';
}

String _csvEscape(String value) {
  final escaped = value.replaceAll('"', '""');
  if (escaped.contains(',') ||
      escaped.contains('"') ||
      escaped.contains('\n') ||
      escaped.contains('\r')) {
    return '"$escaped"';
  }
  return escaped;
}

String _safeFileName(String name) {
  final cleaned = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return cleaned.isEmpty ? 'packing' : cleaned;
}

String _tripDateLabel(Trip trip) {
  final start = trip.startsOn;
  final end = trip.endsOn;
  if (start == null || end == null) return 'Travel dates not set';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final startText = '${months[start.month - 1]} ${start.day}, ${start.year}';
  final endText = '${months[end.month - 1]} ${end.day}, ${end.year}';
  return '$startText - $endText';
}
