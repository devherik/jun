// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:excel/excel.dart';

/// Result produced by [ExcelToJsonConverter].
class ExcelConversionResult {
  final String fileName;
  final String jsonString;
  final int totalSheets;
  final int totalRows;
  final String summary;

  const ExcelConversionResult({
    required this.fileName,
    required this.jsonString,
    required this.totalSheets,
    required this.totalRows,
    required this.summary,
  });
}

/// Converts Excel workbooks (.xlsx, .xls) into semantic JSON structures.
class ExcelToJsonConverter {
  const ExcelToJsonConverter();

  /// Converts workbook bytes into semantic JSON representations.
  ExcelConversionResult convertBytes(String fileName, List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    final sheetsData = <Map<String, dynamic>>[];
    final sheetSummaries = <String>[];
    var totalRows = 0;

    for (final table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null || sheet.maxRows <= 0) {
        continue;
      }

      final rows = sheet.rows;
      if (rows.isEmpty) continue;

      // Extract column headers from row 0
      final headerRow = rows[0];
      final columnNames = <String>[];
      var hasAnyHeader = false;

      for (var colIdx = 0; colIdx < headerRow.length; colIdx++) {
        final cell = headerRow[colIdx];
        final val = _extractCellValue(cell?.value);
        final headerStr = val?.toString().trim();
        final String name;
        if (headerStr != null && headerStr.isNotEmpty) {
          name = headerStr;
          hasAnyHeader = true;
        } else {
          name = 'col_${colIdx + 1}';
        }
        // Repeated headers (e.g. two "Total" columns) used to share one map key, so the later
        // column overwrote the earlier one in every row.
        columnNames.add(_uniqueName(name, columnNames));
      }

      // If entire row 0 was empty or sheet has no rows after header, check data
      final dataRows = <Map<String, dynamic>>[];
      for (var rowIdx = 1; rowIdx < rows.length; rowIdx++) {
        final row = rows[rowIdx];
        final rowMap = <String, dynamic>{};
        var rowHasData = false;

        for (var colIdx = 0; colIdx < columnNames.length; colIdx++) {
          final colName = columnNames[colIdx];
          final cell = colIdx < row.length ? row[colIdx] : null;
          final cellVal = _extractCellValue(cell?.value);
          if (cellVal != null) {
            rowHasData = true;
            rowMap[colName] = cellVal;
          } else {
            rowMap[colName] = null;
          }
        }

        if (rowHasData) {
          dataRows.add(rowMap);
          totalRows++;
        }
      }

      if (hasAnyHeader || dataRows.isNotEmpty) {
        sheetsData.add({
          'name': table,
          'rowCount': dataRows.length,
          'columns': columnNames,
          'rows': dataRows,
        });
        sheetSummaries.add('$table (${dataRows.length} rows)');
      }
    }

    final rootDoc = {'document': fileName, 'sheets': sheetsData};

    final jsonString = const JsonEncoder.withIndent('  ').convert(rootDoc);
    final summary = sheetSummaries.isEmpty
        ? 'Empty workbook (0 rows)'
        : '${sheetsData.length} ${sheetsData.length == 1 ? 'sheet' : 'sheets'}: ${sheetSummaries.join(', ')}';

    return ExcelConversionResult(
      fileName: fileName,
      jsonString: jsonString,
      totalSheets: sheetsData.length,
      totalRows: totalRows,
      summary: summary,
    );
  }

  /// Returns [name], or [name]_2, [name]_3... whichever is not taken yet.
  static String _uniqueName(String name, List<String> taken) {
    if (!taken.contains(name)) return name;
    var suffix = 2;
    while (taken.contains('${name}_$suffix')) {
      suffix++;
    }
    return '${name}_$suffix';
  }

  static String _pad2(int value) => value.toString().padLeft(2, '0');

  dynamic _extractCellValue(CellValue? cellValue) {
    if (cellValue == null) return null;
    if (cellValue is TextCellValue) {
      return cellValue.value.text?.trim() ?? cellValue.value.toString().trim();
    }
    if (cellValue is IntCellValue) return cellValue.value;
    if (cellValue is DoubleCellValue) return cellValue.value;
    if (cellValue is BoolCellValue) return cellValue.value;
    if (cellValue is DateCellValue) {
      return '${cellValue.year.toString().padLeft(4, '0')}-${cellValue.month.toString().padLeft(2, '0')}-${cellValue.day.toString().padLeft(2, '0')}';
    }
    if (cellValue is DateTimeCellValue) {
      return '${cellValue.year.toString().padLeft(4, '0')}-${_pad2(cellValue.month)}-${_pad2(cellValue.day)} '
          '${_pad2(cellValue.hour)}:${_pad2(cellValue.minute)}:${_pad2(cellValue.second)}';
    }
    if (cellValue is TimeCellValue) {
      return '${_pad2(cellValue.hour)}:${_pad2(cellValue.minute)}:${_pad2(cellValue.second)}';
    }
    return cellValue.toString().trim();
  }
}
