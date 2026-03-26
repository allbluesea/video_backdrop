import 'dart:async';
import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/services.dart';
import 'package:video_backdrop/domain/enums.dart';
import 'package:video_backdrop/video_controller_wrapper.dart';


class VideoBackdrop extends StatefulWidget {
  final String source;
  final VideoType videoType;
  final ValueNotifier<VideoPlayerEvent?>? fullScreenNotifier;
  final ValueNotifier<bool>? focusRequestNotifier;

  const VideoBackdrop({
    super.key,
    required this.source,
    required this.videoType,
    this.fullScreenNotifier,
    this.focusRequestNotifier,
  });

  @override
  State<VideoBackdrop> createState() => _VideoBackdropState();
}

class _VideoBackdropState extends State<VideoBackdrop> {
  VideoControllerWrapper? _controllerWrapper;
  final FocusNode _focusNode = FocusNode(debugLabel: 'VideoBackdropFocus');

  DateTime? _keyDownTime;
  Timer? _fastSeekTimer;
  Duration _accumulatedSeek = Duration.zero;

  static const _longPressThreshold = Duration(milliseconds: 300);
  static const _fastSeekInterval = Duration(milliseconds: 200);

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    widget.fullScreenNotifier?.addListener(_handleFullScreenEvent);
    widget.focusRequestNotifier?.addListener(_handleFocusRequest);
  }

  @override
  void didUpdateWidget(VideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source || oldWidget.videoType != widget.videoType) {
      _initializePlayer();
    }
  }

  void _handleFocusRequest() {
    if (widget.focusRequestNotifier?.value == true) {
      if (_focusNode.canRequestFocus) {
        _focusNode.requestFocus();
      }
      widget.focusRequestNotifier?.value = false;
    }
  }

  void _handleBackAction() {
    final chewie = _controllerWrapper?.chewieController;
    if (chewie != null && chewie.isFullScreen) {
      chewie.exitFullScreen();
      _focusNode.unfocus();
    } else {
       SystemNavigator.pop();
    }
  }

  Future<void> _initializePlayer() async {
    _controllerWrapper?.controller.pause();
    _controllerWrapper?.dispose();
    _controllerWrapper = null;
    
    if (!mounted) return;
    setState(() {}); 

    try {
      final newWrapper = await VideoControllerWrapper.create(
        widget.source,
        widget.videoType,
      );
      
      if (mounted) {
        setState(() {
          _controllerWrapper = newWrapper;
        });
        
        if (widget.focusRequestNotifier?.value == true) {
          _handleFocusRequest();
        }
      } else {
        newWrapper.dispose();
      }
    } catch (e) {
      debugPrint("Error initializing player: $e");
    }
  }

  void _handleFullScreenEvent() {
    final event = widget.fullScreenNotifier?.value;
    if (_controllerWrapper == null) return;
    if (event == VideoPlayerEvent.enterFullScreen) {
      _controllerWrapper?.chewieController.enterFullScreen();
      widget.fullScreenNotifier?.value = null;
    } else if (event == VideoPlayerEvent.exitFullScreen) {
      _controllerWrapper?.chewieController.exitFullScreen();
      widget.fullScreenNotifier?.value = null;
    }
  }

  void _startFastSeek(Duration step) {
    _fastSeekTimer?.cancel();
    _fastSeekTimer = Timer.periodic(_fastSeekInterval, (_) {
      _accumulatedSeek += step;
    });
  }

  void _stopFastSeekAndApply() {
    _fastSeekTimer?.cancel();
    if (_accumulatedSeek != Duration.zero) {
      _applySeek(_accumulatedSeek);
      _accumulatedSeek = Duration.zero;
    }
  }

  void _applySeek(Duration step) {
    final video = _controllerWrapper?.controller;
    if (video == null || !video.value.isInitialized) return;
    final newPos = video.value.position + step;
    final max = video.value.duration;
    final clamped = newPos < Duration.zero ? Duration.zero : (newPos > max ? max : newPos);
    video.seekTo(clamped);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (_controllerWrapper == null) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        final video = _controllerWrapper!.controller;
        video.value.isPlaying ? video.pause() : video.play();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
      final isLeft = key == LogicalKeyboardKey.arrowLeft;
      final stepDuration = Duration(seconds: isLeft ? -5 : 5);

      if (event is KeyDownEvent) {
        _keyDownTime ??= DateTime.now();
      } 
      else if (event is KeyUpEvent) {
        final pressed = DateTime.now().difference(_keyDownTime ?? DateTime.now());
        if (pressed < _longPressThreshold) {
          _applySeek(stepDuration);
        } else {
          _stopFastSeekAndApply();
        }
        _keyDownTime = null;
      } 
      else if (event is KeyRepeatEvent || event is KeyDownEvent) {
        if (_keyDownTime != null) {
          final pressed = DateTime.now().difference(_keyDownTime!);
          if (pressed >= _longPressThreshold && !(_fastSeekTimer?.isActive ?? false)) {
            _startFastSeek(stepDuration);
          }
        }
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored; 
    }

    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      if (event is KeyDownEvent) {
         _handleBackAction();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _fastSeekTimer?.cancel();
    widget.fullScreenNotifier?.removeListener(_handleFullScreenEvent);
    widget.focusRequestNotifier?.removeListener(_handleFocusRequest);
    _controllerWrapper?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controllerWrapper == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _focusNode.unfocus();
         _handleBackAction();
      },
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Chewie(controller: _controllerWrapper!.chewieController),
      ),
    );
  }
}
