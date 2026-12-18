import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'material_file_store.dart';

class PickedMaterial {
  const PickedMaterial({
    required this.name,
    required this.size,
    this.path,
    this.text,
  });

  final String name;
  final int size;
  final String? path;

  /// Contents, for plain-text files only.
  final String? text;

  static const maxBytes = 50 * 1024 * 1024;

  bool get tooLarge => size > maxBytes;
}

/// Where imported files and photos come from. Faked in tests.
abstract interface class MaterialPicker {
  /// Null when the user backs out.
  Future<PickedMaterial?> pickDocument();
  Future<PickedMaterial?> takePhoto();
}

class DeviceMaterialPicker implements MaterialPicker {
  const DeviceMaterialPicker({this.files = const MaterialFileStore()});

  final MaterialFileStore files;

  @override
  Future<PickedMaterial?> pickDocument() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'docx', 'txt'],
    );
    final file = result?.files.firstOrNull;
    if (file == null) return null;
    var path = file.path;
    String? text;
    if (path != null &&
        file.name.toLowerCase().endsWith('.txt') &&
        file.size <= PickedMaterial.maxBytes) {
      text = utf8.decode(await File(path).readAsBytes(), allowMalformed: true);
    }
    if (path != null && file.size <= PickedMaterial.maxBytes) {
      path = await files.copyIn(path, file.name);
    }
    return PickedMaterial(
      name: file.name,
      size: file.size,
      path: path,
      text: text,
    );
  }

  @override
  Future<PickedMaterial?> takePhoto() async {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return null;
    final size = await photo.length();
    return PickedMaterial(
      name: photo.name,
      size: size,
      path: size <= PickedMaterial.maxBytes
          ? await files.copyIn(photo.path, photo.name)
          : photo.path,
    );
  }
}
