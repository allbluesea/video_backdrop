import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_backdrop/utils/file_utils.dart';

class AppConfig {
  static init() async {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeFile();
  }

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static const folderName = 'MyFiles';

  static Future<void> initializeFile() async {
    const String key = 'myFilesInitialized';

    final prefs = await SharedPreferences.getInstance();
    final initialized = prefs.getBool(key) ?? false;

    if (initialized) return;

    final files = ["sample.mp4"];
    for (var f in files) {
      final data = await rootBundle.load('assets/videos/$f');
      final path = await FileUtils.getFilePath(f);
      final file = File(path);
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    }

    await prefs.setBool(key, true);
  }
}
