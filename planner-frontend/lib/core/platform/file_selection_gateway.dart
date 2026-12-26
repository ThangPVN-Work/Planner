import 'package:planner_frontend/core/constants/task_import_limits.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

final class SelectedImageFile {
  const SelectedImageFile({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;
  int get byteSize => bytes.length;
}

typedef ImportFile = ({String name, Uint8List bytes});

abstract interface class FileSelectionGateway {
  Future<ImportFile?> pickImport();
  Future<SelectedImageFile?> pickTaskImage();
}

final class SystemFileSelectionGateway implements FileSelectionGateway {
  const SystemFileSelectionGateway();

  @override
  Future<ImportFile?> pickImport() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: AppStrings.appExcelJson,
          extensions: ['xlsx', 'json'],
        ),
      ],
    );
    if (file == null) return null;
    if (await file.length() > TaskImportLimits.maxFileBytes) {
      throw const FormatException(AppStrings.appDungLuongToiDa10Mb);
    }
    return (name: file.name, bytes: await file.readAsBytes());
  }

  static const XTypeGroup _imageTypeGroup = XTypeGroup(
    label: AppStrings.appImagesPngJpegWebp,
    extensions: <String>['png', 'jpg', 'jpeg', 'webp'],
    mimeTypes: <String>['image/png', 'image/jpeg', 'image/webp'],
  );

  @override
  Future<SelectedImageFile?> pickTaskImage() async {
    final file = await openFile(acceptedTypeGroups: const [_imageTypeGroup]);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final mime = _inferMime(file.name, file.mimeType);
    return SelectedImageFile(fileName: file.name, mimeType: mime, bytes: bytes);
  }

  String _inferMime(String name, String? reported) {
    if (reported != null &&
        {'image/png', 'image/jpeg', 'image/webp'}.contains(reported)) {
      return reported;
    }
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
