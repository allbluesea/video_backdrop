import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// 视频来源类型
enum VideoSourceType { localFile, file, network, lan }

/// 视频播放类型（asset / file / network）
enum VideoType { asset, file, network }

/// 播放器事件（全屏 / 退出全屏）
enum VideoPlayerEvent { enterFullScreen, exitFullScreen }

extension VideoSourceTypeUI on VideoSourceType {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    switch (this) {
      case VideoSourceType.localFile:
        return l10n.myVideos;
      case VideoSourceType.file:
        return l10n.selectVideo;
      case VideoSourceType.network:
        return l10n.mediaLink;
      case VideoSourceType.lan:
        return l10n.lanTransfer;
    }
  }

  IconData get icon {
    switch (this) {
      case VideoSourceType.localFile:
        return Icons.video_library;
      case VideoSourceType.file:
        return Icons.folder_open;
      case VideoSourceType.network:
        return Icons.link;
      case VideoSourceType.lan:
        return Icons.wifi;
    }
  }
}