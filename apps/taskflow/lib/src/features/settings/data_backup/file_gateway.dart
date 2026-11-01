/// Native file dialogs, behind one interface so tests inject bytes.
///
/// `file_picker` 13.2.0 is the only package that offers both an open dialog and
/// a save dialog that writes the bytes itself on Windows and on Android (the
/// Storage Access Framework). `file_selector` has no Android save dialog. This
/// is the only file that imports it.
///
/// Unverified on a device: the Windows dialogs and the Android SAF pickers
/// (docs/handoff/OWNER-CHECKLIST.md, section "Import, backup and restore").
library;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A file the user chose, already read into memory.
final class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// The dialogs the Data and backup screen needs.
abstract interface class FileGateway {
  /// Asks the user for a file to read. Null when they cancel.
  ///
  /// Does not filter by extension: the old app wrote `.taskflow`,
  /// `.taskflow.gz` and `.json`, backups are `.tfbackup`, and Android's picker
  /// cannot filter unknown extensions reliably. Content is validated instead,
  /// before anything is written.
  Future<PickedFile?> pickFile({required String dialogTitle});

  /// Asks the user where to save [bytes]. Returns false when they cancel.
  /// Throws if the write itself fails.
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  });
}

final class FilePickerGateway implements FileGateway {
  const FilePickerGateway();

  @override
  Future<PickedFile?> pickFile({required String dialogTitle}) async {
    final file = await FilePicker.pickFile(dialogTitle: dialogTitle);
    if (file == null) return null;
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final saved = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    return saved != null;
  }
}

/// Override in tests with a fake.
final fileGatewayProvider = Provider<FileGateway>(
  (ref) => const FilePickerGateway(),
);
