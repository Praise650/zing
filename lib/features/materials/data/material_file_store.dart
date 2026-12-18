import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps copies of imported files inside the app's own storage.
///
/// Pickers hand back paths in a cache that the system can clear, so without a
/// copy "Regenerate" would lose its source file.
class MaterialFileStore {
  /// [directoryPath] replaces the default folder, for tests.
  const MaterialFileStore({this.directoryPath});

  final String? directoryPath;

  Future<Directory> _root() async {
    final path =
        directoryPath ??
        p.join((await getApplicationSupportDirectory()).path, 'materials');
    return Directory(path).create(recursive: true);
  }

  /// Copies [sourcePath] into the store and returns the new path.
  Future<String> copyIn(String sourcePath, String name) async {
    final root = await _root();
    final safe = p.basename(name).replaceAll(RegExp(r'[^\w.\- ]'), '_');
    final target = p.join(
      root.path,
      '${DateTime.now().microsecondsSinceEpoch}_$safe',
    );
    await File(sourcePath).copy(target);
    return target;
  }

  /// Removes a stored copy. Paths outside the store are never touched, and
  /// failures are ignored because the file is only a cache of the original.
  Future<void> delete(String? path) async {
    if (path == null) return;
    try {
      final root = await _root();
      if (!p.isWithin(root.path, path)) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
