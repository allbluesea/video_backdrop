import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

class FileUtils {
  static const folderName = 'MyFiles';

  static Future<Directory> getMyFilesDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/$folderName');

    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  static Future<String> getFilePath(String fileName) async {
    final folder = await getMyFilesDirectory();
    return '${folder.path}/$fileName';
  }

  static Future<bool> fileExists(String fileName) async {
    final path = await getFilePath(fileName);
    return File(path).exists();
  }

  static Future<List<File>> getVideoFiles() async {
    final folder = await getMyFilesDirectory();
    final list = folder.listSync().whereType<File>();

    final videoExtensions = ['mp4', 'mov', 'mkv', 'avi', 'webm'];

    return list.where((file) {
      final ext = file.path.split('.').last.toLowerCase();
      return videoExtensions.contains(ext);
    }).toList();
  }
  
  static FutureOr<String?> pickVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result == null || result.files.single.path == null) return null;
    final originalPath = result.files.single.path!;
    final originalFile = File(originalPath);

    final appDocDir = await getMyFilesDirectory();
    final targetDir = appDocDir.path;

    final fileName = p.basename(originalPath);

    final newPath = p.join(targetDir, fileName);

    await originalFile.copy(newPath);
    return newPath;
  }
}
