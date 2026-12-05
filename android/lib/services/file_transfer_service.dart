import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Downloads a file the PC offered and puts it somewhere the user can actually
/// find it (public Downloads/WinDeck) instead of handing the URL to a browser.
class FileTransferService {
  static const MethodChannel _channel = MethodChannel('windeck/files');

  Future<String> downloadFromPc({
    required String url,
    required String fileName,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final safeName = _sanitizeFileName(fileName);
    final tempDir = await getTemporaryDirectory();
    final tempPath =
        '${tempDir.path}/windeck_${DateTime.now().millisecondsSinceEpoch}_$safeName';

    try {
      final response = await Dio().download(
        url,
        tempPath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(receiveTimeout: const Duration(minutes: 10)),
      );

      if (response.statusCode != 200) {
        throw Exception('PC returned HTTP ${response.statusCode}');
      }

      return await _moveToDownloads(tempPath, safeName);
    } finally {
      final temp = File(tempPath);
      if (await temp.exists()) {
        try {
          await temp.delete();
        } catch (_) {
          // Leaving the temp copy behind is harmless.
        }
      }
    }
  }

  Future<String> _moveToDownloads(String sourcePath, String fileName) async {
    try {
      final saved = await _channel.invokeMethod<String>('saveToDownloads', {
        'sourcePath': sourcePath,
        'fileName': fileName,
      });
      if (saved != null && saved.isNotEmpty) return saved;
    } on MissingPluginException {
      // Platform channel unavailable (widget tests) - fall through.
    } on PlatformException {
      // Public Downloads refused (scoped storage / no permission) - fall through.
    }

    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/WinDeck');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final target = File('${dir.path}/$fileName');
    await File(sourcePath).copy(target.path);
    return target.path;
  }

  String _sanitizeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return cleaned.isEmpty ? 'windeck_file' : cleaned;
  }
}
