import 'dart:io';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:video_backdrop/domain/enums.dart';


class VideoControllerWrapper {
  final VideoPlayerController controller;
  final ChewieController chewieController;

  VideoControllerWrapper._(this.controller, this.chewieController);

  static Future<VideoControllerWrapper> create(
      String source, VideoType type) async {
    late VideoPlayerController videoController;
    switch (type) {
      case VideoType.asset:
        videoController = VideoPlayerController.asset(source);
        break;
      case VideoType.file:
        videoController = VideoPlayerController.file(File(source));
        break;
      case VideoType.network:
        videoController = VideoPlayerController.networkUrl(Uri.parse(source));
        break;
    }

    try {
      await videoController.initialize();
    } catch (e) {
      videoController.dispose();
      rethrow; 
    }

    final chewieController = ChewieController(
      videoPlayerController: videoController,
      autoPlay: true,
      looping: true,
      showControls: true,
      allowFullScreen: false,
      allowMuting: false,
      allowedScreenSleep: false,
    );

    return VideoControllerWrapper._(videoController, chewieController);
  }

  void dispose() {
    chewieController.dispose();
    controller.dispose();
  }
}
