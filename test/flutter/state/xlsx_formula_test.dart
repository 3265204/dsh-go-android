import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dsh_app/state/content/sheet_files.dart';
import 'package:flutter_test/flutter_test.dart';

SheetGrid workbook(String cells) {
  final archive = Archive();
  void add(String file, String xml) => archive.add(ArchiveFile.bytes(file, utf8.encode(xml)));
  add('xl/workbook.xml', '<workbook><sheets><sheet name="统计" r:id="r1"/></sheets></workbook>');
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships><Relationship Type="worksheet" Target="worksheets/sheet1.xml" Id="r1"/></Relationships>',
  );
  add('xl/worksheets/sheet1.xml', '<worksheet><sheetData><row r="1">$cells</row></sheetData></worksheet>');
  return parseXlsx(Uint8List.fromList(ZipEncoder().encode(archive))).single;
}

void main() {
  test('uncalculated Excel formulas are not blank in the local table', () {
    final sheet = workbook('<c><v>14</v></c><c><f>A1*3</f><v/></c><c><f>A1&lt;7</f></c><c><v>9</v></c>');
    expect(sheet.needsCalculation, isTrue);
    expect(sheet.rows.single, ['14', '=A1*3', '=A1<7', '9']);
  });

  test('a cached formula, including zero, retains its saved result', () {
    final sheet = workbook('<c><f>6*7</f><v>42</v></c><c><f>0</f><v>0</v></c><c t="b"><f>1=2</f><v>0</v></c>');
    expect(sheet.needsCalculation, isFalse);
    expect(sheet.rows.single, ['42', '0', 'FALSE']);
  });

  test('shared formula and blank string results stay distinct', () {
    final shared = workbook('<c><f t="shared" si="2"/></c><c/><c><v>1</v></c>');
    expect(shared.needsCalculation, isTrue);
    expect(shared.rows.single, ['=…', '', '1']);
    final blank = workbook('<c t="str"><f>""</f><v/></c><c><v>7</v></c>');
    expect(blank.needsCalculation, isFalse);
    expect(blank.rows.single, ['', '7']);
  });
}
