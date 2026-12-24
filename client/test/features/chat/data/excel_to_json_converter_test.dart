// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jun_client/src/features/chat/data/excel_to_json_converter.dart';

void main() {
  group('ExcelToJsonConverter Tests', () {
    late ExcelToJsonConverter converter;

    setUp(() {
      converter = const ExcelToJsonConverter();
    });

    test('converts simple single-sheet excel workbook to semantic JSON', () {
      final excel = Excel.createExcel();
      // Rename or use default Sheet1
      const sheetName = 'SalesData';
      excel.rename('Sheet1', sheetName);
      final sheet = excel[sheetName];

      sheet.appendRow([
        TextCellValue('Item'),
        TextCellValue('Category'),
        TextCellValue('Price'),
        TextCellValue('InStock'),
      ]);
      sheet.appendRow([
        TextCellValue('Apple'),
        TextCellValue('Fruit'),
        DoubleCellValue(1.5),
        BoolCellValue(true),
      ]);
      sheet.appendRow([
        TextCellValue('Carrot'),
        TextCellValue('Vegetable'),
        IntCellValue(2),
        BoolCellValue(false),
      ]);

      final bytes = excel.encode()!;
      final result = converter.convertBytes('groceries.xlsx', bytes);

      expect(result.fileName, equals('groceries.xlsx'));
      expect(result.totalSheets, equals(1));
      expect(result.totalRows, equals(2));
      expect(result.summary, contains('SalesData (2 rows)'));

      final decoded = jsonDecode(result.jsonString) as Map<String, dynamic>;
      expect(decoded['document'], equals('groceries.xlsx'));
      final sheets = decoded['sheets'] as List<dynamic>;
      expect(sheets.length, equals(1));

      final firstSheet = sheets[0] as Map<String, dynamic>;
      expect(firstSheet['name'], equals('SalesData'));
      expect(firstSheet['rowCount'], equals(2));
      expect(
        firstSheet['columns'],
        equals(['Item', 'Category', 'Price', 'InStock']),
      );

      final rows = firstSheet['rows'] as List<dynamic>;
      expect(rows.length, equals(2));
      expect(rows[0]['Item'], equals('Apple'));
      expect(rows[0]['Category'], equals('Fruit'));
      expect(rows[0]['Price'], equals(1.5));
      expect(rows[0]['InStock'], equals(true));

      expect(rows[1]['Item'], equals('Carrot'));
      expect(rows[1]['Price'], equals(2));
      expect(rows[1]['InStock'], equals(false));
    });

    test('includes every row in the JSON output', () {
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue('Name'), TextCellValue('Score')]);
      sheet.appendRow([TextCellValue('Alice'), IntCellValue(95)]);
      sheet.appendRow([TextCellValue('Bob'), IntCellValue(88)]);

      final bytes = excel.encode()!;
      final result = converter.convertBytes('scores.xlsx', bytes);

      expect(result.jsonString, contains('"Name": "Alice"'));
      expect(result.jsonString, contains('"Score": 95'));
      expect(result.jsonString, contains('"Name": "Bob"'));
    });

    test('handles empty sheet gracefully without failing', () {
      final excel = Excel.createExcel();
      // Default empty Sheet1
      final bytes = excel.encode()!;
      final result = converter.convertBytes('empty.xlsx', bytes);

      expect(result.totalRows, equals(0));
      final decoded = jsonDecode(result.jsonString) as Map<String, dynamic>;
      expect(decoded['sheets'], isEmpty);
    });

    test('generates fallback column names if headers are blank', () {
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      // Row 0 has a null / empty first cell
      sheet.appendRow([null, TextCellValue('SecondColumn')]);
      sheet.appendRow([TextCellValue('Value1'), TextCellValue('Value2')]);

      final bytes = excel.encode()!;
      final result = converter.convertBytes('fallback.xlsx', bytes);

      final decoded = jsonDecode(result.jsonString) as Map<String, dynamic>;
      final sheets = decoded['sheets'] as List<dynamic>;
      final columns = sheets[0]['columns'] as List<dynamic>;
      expect(columns[0], equals('col_1'));
      expect(columns[1], equals('SecondColumn'));
    });

    test('duplicated headers keep every column instead of overwriting', () {
      // Cost spreadsheets often repeat a header ("Total"): the second column used to overwrite
      // the first in every row, silently dropping data.
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      sheet.appendRow([
        TextCellValue('Total'),
        TextCellValue('Total'),
        TextCellValue('Total_2'),
      ]);
      sheet.appendRow([IntCellValue(1), IntCellValue(2), IntCellValue(3)]);

      final result = converter.convertBytes('costs.xlsx', excel.encode()!);
      final doc = jsonDecode(result.jsonString) as Map<String, dynamic>;
      final sheetData = (doc['sheets'] as List).single as Map<String, dynamic>;
      final row = (sheetData['rows'] as List).single as Map<String, dynamic>;

      expect(sheetData['columns'], ['Total', 'Total_2', 'Total_2_2']);
      expect(row, {'Total': 1, 'Total_2': 2, 'Total_2_2': 3});
    });

    test('dates and times are zero-padded ISO strings', () {
      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];
      sheet.appendRow([TextCellValue('When'), TextCellValue('At')]);
      sheet.appendRow([
        DateTimeCellValue(
          year: 2026,
          month: 3,
          day: 5,
          hour: 7,
          minute: 4,
          second: 9,
        ),
        TimeCellValue(hour: 7, minute: 4, second: 9),
      ]);

      final result = converter.convertBytes('dates.xlsx', excel.encode()!);

      expect(result.jsonString, contains('"When": "2026-03-05 07:04:09"'));
      expect(result.jsonString, contains('"At": "07:04:09"'));
    });
  });
}
