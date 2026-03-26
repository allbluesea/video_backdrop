import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart' as sr;
import 'package:path/path.dart' as p;
import 'package:mime/mime.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:video_backdrop/app_config.dart';
import 'package:video_backdrop/utils/file_utils.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class LanUploadServer {
  static final LanUploadServer _instance = LanUploadServer._internal();
  factory LanUploadServer() => _instance;
  LanUploadServer._internal();
  
  HttpServer? _server;
  final int port = 8010;

  static const int _maxFileSize = 500 * 1024 * 1024;

  Future<String?> start() async {
    final router = sr.Router();

    router.get('/', (Request request) async {
      final html = await loadUploadPageHtml();
      return Response.ok(
        html,
        headers: {'Content-Type': 'text/html; charset=utf-8'},
      );
    });

    router.post('/upload', (Request request) async {
      try {
        final contentType = request.headers['Content-Type'];
        if (contentType == null ||
            !contentType.contains('multipart/form-data')) {
          return Response(400, body: 'Content-Type invalid');
        }

        final contentLength = request.contentLength ?? 0;
        if (contentLength > _maxFileSize) {
          return Response(
            413,
            body:
                'File too large. Max size is ${_maxFileSize ~/ (1024 * 1024)}MB.',
          );
        }

        final boundary = contentType.split("boundary=")[1];

        final transformer = MimeMultipartTransformer(boundary);
        final parts = transformer.bind(request.read());

        final dir = await FileUtils.getMyFilesDirectory();
        bool fileReceived = false;

        await for (final part in parts) {
          final header = part.headers['content-disposition'];
          final filenameMatch = RegExp(
            r'filename="(.+?)"',
          ).firstMatch(header ?? '');
          String? filename = filenameMatch?.group(1);

          if (filename == null) continue;

          filename = "${DateTime.now().millisecondsSinceEpoch}_$filename";
          final filePath = p.join(dir.path, filename);
          final file = File(filePath);

          final sink = file.openWrite();
          try {
            await sink.addStream(part);
            fileReceived = true;
            debugPrint('File saved: $filePath');
          } finally {
            await sink.close();
          }
        }

        if (!fileReceived) {
          return Response(400, body: 'No file uploaded');
        }

        return Response.ok(
          getUploadSuccessHtml(),
          headers: {'Content-Type': 'text/html; charset=utf-8'},
        );
      } catch (e) {
        debugPrint("Upload Error: $e");
        return Response.internalServerError(body: "Upload Failed: $e");
      }
    });

    try {
      _server = await shelf_io.serve(
        router.call,
        InternetAddress.anyIPv4,
        port,
      );
    } catch (e) {
      debugPrint("Server Start Error: $e");
      return null;
    }

    final ip = await getLocalIp();
    if (ip == null) return null;

    final url = 'http://$ip:$port';
    debugPrint('📡 Server run on $url');

    return url;
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    debugPrint('Server stopped');
  }

  bool get isRunning => _server != null;

  Future<String?> getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (var interface in interfaces) {
        if (interface.name.toLowerCase().contains("docker")) continue;

        for (var addr in interface.addresses) {
          if (!addr.isLoopback) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      debugPrint("IP Get Error: $e");
    }
    return null;
  }

  Future<String> loadUploadPageHtml() async {
    final context = AppConfig.navigatorKey.currentContext;

    String languageCode = 'en';
    if (context != null) {
      languageCode = Localizations.localeOf(context).languageCode;
    }

    try {
      return await rootBundle.loadString(
        'assets/upload_page_$languageCode.html',
      );
    } catch (e) {
      return await rootBundle.loadString('assets/upload_page_en.html');
    }
  }

  String getUploadSuccessHtml() {
    final context = AppConfig.navigatorKey.currentContext;
    if (context == null) {
      return '<div style="text-align:center;"><h1>✅ Upload successful!</h1><a href="/">Continue</a></div>';
    }
    return '<div style="text-align:center;"><h1>✅ ${AppLocalizations.of(context)?.uploadSuccessful}</h1><a href="/">${AppLocalizations.of(context)?.commonContinue}</a></div>';
  }
}
