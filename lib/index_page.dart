import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:video_backdrop/components/focus_navigation_layer.dart';
import 'package:video_backdrop/components/focusable_surface.dart';
import 'package:video_backdrop/components/video_source_dialog.dart';
import 'package:video_backdrop/domain/enums.dart';
import 'package:video_backdrop/my_files_page.dart';
import 'package:video_backdrop/utils/file_utils.dart';
import 'package:video_backdrop/video_backdrop.dart';
import 'package:video_backdrop/services/lan_upload_server.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class IndexPage extends StatefulWidget {
  const IndexPage({super.key});

  @override
  State<IndexPage> createState() => _IndexPageState();
}

class _IndexPageState extends State<IndexPage> {
  String? _videoSource;
  VideoType? _videoType;
  LanUploadServer? _lanServer;

  final ValueNotifier<VideoPlayerEvent?> videoEventNotifier = ValueNotifier(
    null,
  );
  final ValueNotifier<bool> _focusRequestNotifier = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    videoEventNotifier.dispose();
    _focusRequestNotifier.dispose();
    _lanServer?.stop();
    super.dispose();
  }

  Future<void> _showSourceMenu() async {
    final result = await showDialog<VideoSourceType>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => const VideoSourceDialog(),
    );
    if (!mounted || result == null) return;
    _chooseSource(result);
  }

  void _chooseSource(VideoSourceType sourceType) async {
    String? path;
    switch (sourceType) {
      case VideoSourceType.localFile:
        _videoType = VideoType.file;
        if (!mounted) return;
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyFilesPage()),
        );
        if (result != null) path = result;
        break;
      case VideoSourceType.file:
        _videoType = VideoType.file;
        final result = await FileUtils.pickVideo();
        if (result != null) path = result;
        break;
      case VideoSourceType.network:
        path = await _showInputDialog(
          context,
          AppLocalizations.of(context)!.inputVideoLink,
        );
        if (path != null && path.isNotEmpty) _videoType = VideoType.network;
        break;
      case VideoSourceType.lan:
        _showLanUpload();
        break;
    }

    if (path != null && mounted) {
      setState(() {
        _videoSource = path!;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusRequestNotifier.value = true;
      });
    }
  }

  Future<void> _showLanUpload() async {
    if (_lanServer != null && _lanServer!.isRunning) return;

    _lanServer = LanUploadServer();
    final url = await _lanServer!.start();

    if (url == null || !mounted) {
      _lanServer = null;
      return;
    }
    
    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            content: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 20),
                  QrImageView(data: url, size: 300),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.commonClose),
              ),
            ],
          );
        },
      );
    } finally {
      await _lanServer?.stop();
      _lanServer = null;
    }
  }

  Future<String?> _showInputDialog(BuildContext context, String title) async {
    String input = '';
    return showDialog<String>(
      context: context,
      builder: (context) {
        return FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: AlertDialog(
            title: Text(title),
            content: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowDown): () {
                  FocusScope.of(context).nextFocus();
                },
                const SingleActivator(LogicalKeyboardKey.tab): () {
                  FocusScope.of(context).nextFocus();
                },
              },
              child: TextField(
                autofocus: true,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) {
                  FocusScope.of(context).nextFocus();
                },
                onChanged: (value) => input = value,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.inputFullLinkPrompt,
                ),
              ),
            ),
            actions: [
              FocusableSurface(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.commonCancel),
              ),
              FocusableSurface(
                onPressed: () => Navigator.pop(context, input),
                child: Text(AppLocalizations.of(context)!.commonConfirm),
              ),
            ],
          ),
        );
      },
    );
  }

  void _goFullScreen() {
    videoEventNotifier.value = VideoPlayerEvent.enterFullScreen;
  }

  Widget _buildCenterChild() {
    if (_videoSource != null && _videoType != null) {
      return VideoBackdrop(
        source: _videoSource!,
        videoType: _videoType!,
        fullScreenNotifier: videoEventNotifier,
        focusRequestNotifier: _focusRequestNotifier,
      );
    }
    return FocusableSurface(
      autofocus: true,
      showBorder: false,
      onPressed: _showSourceMenu,
      child: Text(
        AppLocalizations.of(context)!.selectVideo,
        style: TextStyle(color: Colors.white, fontSize: 20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.black54,
            actions: [
              FocusableSurface(
                onPressed: _showSourceMenu,
                child: Icon(Icons.video_library, color: Colors.white),
              ),
              const SizedBox(width: 20),
              FocusableSurface(
                onPressed: _goFullScreen,
                child: Icon(Icons.fullscreen, color: Colors.white),
              ),
            ],
          ),
          body: FocusNavigationLayer(child: Center(child: _buildCenterChild())),
        ),
      ],
    );
  }
}
