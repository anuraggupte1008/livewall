import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const DharmikWallpaperApp());
}

class DharmikWallpaperApp extends StatelessWidget {
  const DharmikWallpaperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dharmik Live Wallpaper',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFFF7A1A), // saffron accent
        scaffoldBackgroundColor: const Color(0xFFFDF6EC), // warm beige
      ),
      home: const VideoGridScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Bridge to native Android code.
// ---------------------------------------------------------------------------
class WallpaperBridge {
  static const _channel = MethodChannel('dharmik.live_wallpaper/channel');

  /// Copies the given bundled asset to internal storage and launches the
  /// system "set live wallpaper" picker pointed at our WallpaperService.
  static Future<bool> setAsLiveWallpaper(String assetPath) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setLiveWallpaper',
        {'assetPath': assetPath},
      );
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('setLiveWallpaper failed: ${e.message}');
      return false;
    }
  }
}

// ---------------------------------------------------------------------------
// Add your bundled video filenames here. They must exist in assets/videos/
// and be declared under pubspec.yaml -> flutter -> assets.
// ---------------------------------------------------------------------------
const List<String> kBundledVideos = [
  'assets/videos/sample1.mp4',
  'assets/videos/sample2.mp4',
  'assets/videos/sample3.mp4',
];

class VideoGridScreen extends StatelessWidget {
  const VideoGridScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a Live Wallpaper'),
        backgroundColor: const Color(0xFFFF7A1A),
        foregroundColor: Colors.white,
      ),
      body: kBundledVideos.isEmpty
          ? const Center(child: Text('No videos found in assets/videos/'))
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 9 / 16,
              ),
              itemCount: kBundledVideos.length,
              itemBuilder: (context, index) {
                final path = kBundledVideos[index];
                return VideoThumbTile(assetPath: path);
              },
            ),
    );
  }
}

class VideoThumbTile extends StatefulWidget {
  final String assetPath;
  const VideoThumbTile({super.key, required this.assetPath});

  @override
  State<VideoThumbTile> createState() => _VideoThumbTileState();
}

class _VideoThumbTileState extends State<VideoThumbTile> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final controller = VideoPlayerController.asset(widget.assetPath);
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      controller.setLooping(true);
      controller.setVolume(0);
      controller.play();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PreviewScreen(assetPath: widget.assetPath),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: Colors.black12,
          child: _ready
              ? FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller!.value.size.width,
                    height: _controller!.value.size.height,
                    child: VideoPlayer(_controller!),
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class PreviewScreen extends StatefulWidget {
  final String assetPath;
  const PreviewScreen({super.key, required this.assetPath});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late VideoPlayerController _controller;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.assetPath)
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _controller.setLooping(true);
        _controller.setVolume(0);
        _controller.play();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _setWallpaper() async {
    setState(() => _applying = true);
    final ok = await WallpaperBridge.setAsLiveWallpaper(widget.assetPath);
    setState(() => _applying = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Opening wallpaper picker — confirm to apply.'
              : 'Could not start wallpaper picker. Check device support.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Preview'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _controller.value.isInitialized
                  ? AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF7A1A),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _applying ? null : _setWallpaper,
                child: _applying
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Set as Live Wallpaper'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
