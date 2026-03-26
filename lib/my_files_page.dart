import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:video_backdrop/components/focus_navigation_layer.dart';
import 'package:video_backdrop/components/focusable_surface.dart';
import 'package:video_backdrop/utils/file_utils.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';


class MyFilesPage extends StatefulWidget {
  const MyFilesPage({super.key});

  @override
  State<MyFilesPage> createState() => _MyFilesPageState();
}

class _MyFilesPageState extends State<MyFilesPage> {
  List<File> videoFiles =[];

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    final files = await FileUtils.getVideoFiles();
    if (!mounted) return;
    setState(() => videoFiles = files);
  }

  Future<void> _pickVideo() async {
    final result = await FileUtils.pickVideo();
    if (result != null) {
      _loadVideos();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.myVideos),
        actions:[
          FocusableSurface(
            borderRadius: BorderRadius.circular(20),
            onPressed: _pickVideo,
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: Icon(Icons.add, size: 28),
            ),
          ),
        ],
      ),
      body: FocusNavigationLayer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const double minItemWidth = 200;
            final int crossAxisCount = (constraints.maxWidth / minItemWidth)
                .floor()
                .clamp(1, 10);

            const double spacing = 16;
            const double childAspectRatio = 16 / 9; 

            return GridView.builder(
              padding: const EdgeInsets.all(spacing),
              itemCount: videoFiles.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: childAspectRatio,
              ),
              itemBuilder: (context, index) {
                final file = videoFiles[index];

                return FocusableSurface(
                  autofocus: index == 0,
                  padding: EdgeInsets.zero,
                  borderRadius: BorderRadius.circular(12),
                  onPressed: () {
                    Navigator.pop(context, file.path);
                  },
                  child: Stack(
                    children:[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          color: Colors.black12,
                          child: VideoThumbnailWidget(videoPath: file.path), 
                        ),
                      ),
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(
                            file.path.split('/').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class VideoThumbnailWidget extends StatefulWidget {
  final String videoPath;
  
  const VideoThumbnailWidget({super.key, required this.videoPath});

  @override
  State<VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<VideoThumbnailWidget> {
  Future<Uint8List?>? _thumbFuture;

  @override
  void initState() {
    super.initState();
    _thumbFuture = VideoThumbnail.thumbnailData(
      video: widget.videoPath,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 200,
      quality: 75,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _thumbFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          );
        }
        return const Center(
          child: Icon(Icons.broken_image, color: Colors.white54, size: 32),
        );
      },
    );
  }
}
