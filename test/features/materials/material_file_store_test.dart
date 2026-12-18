import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:zing/features/materials/data/material_file_store.dart';

void main() {
  late Directory tmp;
  late MaterialFileStore store;
  late File source;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('zing_store_');
    store = MaterialFileStore(directoryPath: p.join(tmp.path, 'store'));
    source = File(p.join(tmp.path, 'cache', 'Notes.pdf'))
      ..createSync(recursive: true)
      ..writeAsStringSync('hello');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('copies the file into the store, leaving the original', () async {
    final copy = await store.copyIn(source.path, 'Notes.pdf');
    expect(p.isWithin(p.join(tmp.path, 'store'), copy), isTrue);
    expect(copy, endsWith('Notes.pdf'));
    expect(File(copy).readAsStringSync(), 'hello');
    expect(source.existsSync(), isTrue);
  });

  test('keeps the copy after the original is cleared', () async {
    final copy = await store.copyIn(source.path, 'Notes.pdf');
    source.deleteSync();
    expect(File(copy).existsSync(), isTrue);
  });

  test('sanitises names so a copy cannot escape the store', () async {
    final copy = await store.copyIn(source.path, '../../evil?.pdf');
    expect(p.isWithin(p.join(tmp.path, 'store'), copy), isTrue);
  });

  test('two imports of the same name do not collide', () async {
    final a = await store.copyIn(source.path, 'Notes.pdf');
    final b = await store.copyIn(source.path, 'Notes.pdf');
    expect(a, isNot(b));
  });

  test('delete removes a stored copy', () async {
    final copy = await store.copyIn(source.path, 'Notes.pdf');
    await store.delete(copy);
    expect(File(copy).existsSync(), isFalse);
  });

  test('delete never touches files outside the store', () async {
    await store.delete(source.path);
    expect(source.existsSync(), isTrue);
  });

  test('delete ignores null and missing paths', () async {
    await store.delete(null);
    await store.delete(p.join(tmp.path, 'store', 'missing.pdf'));
  });
}
