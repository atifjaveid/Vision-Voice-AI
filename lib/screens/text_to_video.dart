import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:gal/gal.dart';

class TextToVideoScreen extends StatefulWidget {
  const TextToVideoScreen({super.key});

  @override
  State<TextToVideoScreen> createState() => _TextToVideoScreenState();
}

class _TextToVideoScreenState extends State<TextToVideoScreen> {
  final TextEditingController _promptController = TextEditingController();

  static const String _replicateApiToken =
      'Enter your Token here';
  static const String _modelPath = 'minimax/video-01';

  bool _isGenerating = false;
  String? _errorMessage;
  String? _videoPath;
  VideoPlayerController? _videoController;
  bool _videoInitialized = false;
  String _statusMessage = '';
  bool _promptOptimizer = true;

  final List<Map<String, String>> _promptExamples = [
    {'text': 'A golden retriever running on a beach at sunset'},
    {'text': 'Timelapse of clouds over a mountain range'},
    {'text': 'A futuristic city with flying cars at night'},
    {'text': 'Waves crashing on rocky cliffs, dramatic lighting'},
    {'text': 'A campfire in the forest with sparks flying'},
  ];

  @override
  void dispose() {
    _promptController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _generateVideo() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      _showSnackBar('Please enter a prompt first');
      return;
    }

    _videoController?.dispose();
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _videoPath = null;
      _videoInitialized = false;
      _statusMessage = 'Submitting to our AI...';
    });

    try {
      final headers = {
        'Authorization': 'Bearer $_replicateApiToken',
        'Content-Type': 'application/json',
        'Prefer': 'wait',
      };

      final createUrl = Uri.parse(
          'https://api.replicate.com/v1/models/$_modelPath/predictions');
      final createResp = await http
          .post(
            createUrl,
            headers: headers,
            body: jsonEncode({
              'input': {
                'prompt': prompt,
                'prompt_optimizer': _promptOptimizer,
              },
            }),
          )
          .timeout(const Duration(seconds: 65));

      if (createResp.statusCode != 200 &&
          createResp.statusCode != 201 &&
          createResp.statusCode != 202) {
        String msg = 'Submission failed (${createResp.statusCode})';
        try {
          final j = jsonDecode(createResp.body);
          msg = j['detail'] ?? j['error'] ?? j['title'] ?? msg;
        } catch (_) {}
        throw Exception(msg);
      }

      final createJson = jsonDecode(createResp.body);
      final earlyOutput = _extractVideoUrl(createJson['output']);
      if (earlyOutput != null) {
        await _downloadAndPlay(earlyOutput);
        return;
      }

      final predictionId = createJson['id']?.toString();
      if (predictionId == null)
        throw Exception('No prediction ID returned: ${createResp.body}');

      setState(() => _statusMessage = 'Queued — waiting...');

      final pollUrl =
          Uri.parse('https://api.replicate.com/v1/predictions/$predictionId');
      final pollHeaders = {
        'Authorization': 'Bearer $_replicateApiToken',
        'Content-Type': 'application/json',
      };

      final deadline = DateTime.now().add(const Duration(minutes: 10));
      int elapsed = 0;

      while (DateTime.now().isBefore(deadline)) {
        await Future.delayed(const Duration(seconds: 5));
        elapsed += 5;
        setState(() => _statusMessage = 'Generating... (${elapsed}s)');

        final pollResp = await http
            .get(pollUrl, headers: pollHeaders)
            .timeout(const Duration(seconds: 15));
        if (pollResp.statusCode != 200) continue;

        final pollJson = jsonDecode(pollResp.body);
        final status = (pollJson['status'] ?? '').toString().toLowerCase();

        if (status == 'succeeded') {
          final videoUrl = _extractVideoUrl(pollJson['output']);
          if (videoUrl == null)
            throw Exception(
                'Prediction succeeded but no video URL found:\n${pollResp.body}');
          await _downloadAndPlay(videoUrl);
          return;
        } else if (status == 'failed' || status == 'canceled') {
          throw Exception(pollJson['error']?.toString() ??
              'Prediction $status on Replicate');
        }
      }
      throw Exception('Timed out after 10 minutes');
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isGenerating = false;
        _statusMessage = '';
      });
    }
  }

  Future<void> _downloadAndPlay(String url) async {
    setState(() => _statusMessage = 'Downloading video...');

    final dlResp =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 120));
    if (dlResp.statusCode != 200)
      throw Exception('Download failed (${dlResp.statusCode})');

    final dir = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/ai_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
    await file.writeAsBytes(dlResp.bodyBytes);

    setState(() {
      _videoPath = file.path;
      _statusMessage = 'Loading player...';
    });

    final controller = VideoPlayerController.file(file);
    await controller.initialize();
    controller.setLooping(true);

    setState(() {
      _videoController = controller;
      _videoInitialized = true;
      _isGenerating = false;
      _statusMessage = '';
    });
    controller.play();
  }

  // ── Save video to gallery ─────────────────────────────────────────────────
  Future<void> _saveVideo() async {
    if (_videoPath == null) return;

    try {
      final hasAccess = await Gal.hasAccess(toAlbum: false);
      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: false);
        if (!granted) {
          _showSnackBar('Storage permission denied');
          return;
        }
      }

      await Gal.putVideo(_videoPath!);
      _showSnackBar('Video saved to gallery ✓');
    } on GalException catch (e) {
      _showSnackBar('Error saving: ${e.type.toString()}');
    } catch (e) {
      _showSnackBar('Error saving: ${e.toString()}');
    }
  }

  String? _extractVideoUrl(dynamic output) {
    if (output == null) return null;
    if (output is String && output.startsWith('http')) return output;
    if (output is List && output.isNotEmpty) {
      final first = output.first;
      if (first is String && first.startsWith('http')) return first;
    }
    return null;
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFF5576C) : const Color(0xFF6C63FF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Prompt Card ───────────────────────────────────────────────────
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Video Prompt'),
                const SizedBox(height: 10),
                TextField(
                  controller: _promptController,
                  maxLines: 3,
                  style: const TextStyle(
                      color: Color(0xFFC8C8E8), fontSize: 14, height: 1.5),
                  decoration: InputDecoration(
                    hintText: 'Describe the video scene you want to create...',
                    hintStyle:
                        const TextStyle(color: Color(0xFF4A4A7A), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFF0F0F1A),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF2E2E4D))),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF2E2E4D))),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF00D4AA))),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(height: 10),
                const _Label('Quick Examples'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _promptExamples.map((ex) {
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _promptController.text = ex['text']!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F0F1A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF2E2E4D)),
                        ),
                        child: Text(ex['text']!,
                            style: const TextStyle(
                                color: Color(0xFF9B9BC8), fontSize: 11)),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Options Card (Prompt Optimizer) — FIXED overflow ──────────────
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label + badge on separate row to prevent overflow
                Row(
                  children: [
                    const _Label('Prompt Optimizer'),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F2027),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color: const Color(0xFF00D4AA).withOpacity(0.4)),
                      ),
                      child: const Text(
                        'minimax/video-01',
                        style: TextStyle(
                            color: Color(0xFF00D4AA),
                            fontSize: 9,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Let our AI enhance your prompt automatically',
                        style:
                            TextStyle(color: Color(0xFF7B7B9C), fontSize: 11),
                      ),
                    ),
                    Switch(
                      value: _promptOptimizer,
                      onChanged: (v) => setState(() => _promptOptimizer = v),
                      activeColor: const Color(0xFF00D4AA),
                      inactiveThumbColor: const Color(0xFF4A4A7A),
                      inactiveTrackColor: const Color(0xFF2E2E4D),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Generate Button ───────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: _isGenerating ? null : _generateVideo,
              child: Opacity(
                opacity: _isGenerating ? 0.7 : 1.0,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF00D4AA), Color(0xFF0099CC)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isGenerating)
                        const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                      else
                        const Icon(Icons.movie_creation_outlined,
                            color: Colors.white, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        _isGenerating ? _statusMessage : 'Generate Video',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Result Card ───────────────────────────────────────────────────
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _Label('Result'),
                    if (_videoInitialized && _videoController != null)
                      // Save button
                      GestureDetector(
                        onTap: _saveVideo,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2E1A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color:
                                    const Color(0xFF4CAF50).withOpacity(0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.download_rounded,
                                  color: Color(0xFF4CAF50), size: 14),
                              SizedBox(width: 4),
                              Text('Save',
                                  style: TextStyle(
                                      color: Color(0xFF4CAF50),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_isGenerating)
                  _VideoGeneratingPlaceholder(statusMessage: _statusMessage)
                else if (_errorMessage != null)
                  _ErrorView(message: _errorMessage!)
                else if (_videoInitialized && _videoController != null)
                  _VideoPlayer(controller: _videoController!)
                else
                  const _EmptyVideoPreview(),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─── Video Player with full controls ─────────────────────────────────────────

class _VideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;

  const _VideoPlayer({required this.controller});

  @override
  State<_VideoPlayer> createState() => _VideoPlayerState();
}

class _VideoPlayerState extends State<_VideoPlayer> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _seekRelative(Duration delta) {
    final current = widget.controller.value.position;
    final total = widget.controller.value.duration;
    final targetMs =
        (current + delta).inMilliseconds.clamp(0, total.inMilliseconds);
    final target = Duration(milliseconds: targetMs);
    widget.controller.seekTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.controller.value;
    final ar = value.aspectRatio;
    final position = value.position;
    final duration = value.duration;
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      children: [
        // Video frame
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: ar > 0 ? ar : 16 / 9,
            child: VideoPlayer(widget.controller),
          ),
        ),
        const SizedBox(height: 10),

        // Progress bar
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            activeTrackColor: const Color(0xFF00D4AA),
            inactiveTrackColor: const Color(0xFF2E2E4D),
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: progress.toDouble(),
            onChanged: (v) {
              final target =
                  Duration(milliseconds: (v * duration.inMilliseconds).round());
              widget.controller.seekTo(target);
            },
          ),
        ),

        // Time labels
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDuration(position),
                  style:
                      const TextStyle(color: Color(0xFF7B7B9C), fontSize: 10)),
              Text(_formatDuration(duration),
                  style:
                      const TextStyle(color: Color(0xFF7B7B9C), fontSize: 10)),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Playback controls
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Rewind 10s
            _ControlButton(
              icon: Icons.replay_10,
              onTap: () => _seekRelative(const Duration(seconds: -10)),
              color: const Color(0xFF9B9BC8),
            ),
            const SizedBox(width: 20),
            // Play / Pause
            GestureDetector(
              onTap: () {
                if (value.isPlaying) {
                  widget.controller.pause();
                } else {
                  widget.controller.play();
                }
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF00D4AA), Color(0xFF0099CC)]),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF00D4AA).withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3))
                  ],
                ),
                child: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white, size: 26),
              ),
            ),
            const SizedBox(width: 20),
            // Forward 10s
            _ControlButton(
              icon: Icons.forward_10,
              onTap: () => _seekRelative(const Duration(seconds: 10)),
              color: const Color(0xFF9B9BC8),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Loop indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.loop, color: Color(0xFF7B7B9C), size: 12),
            SizedBox(width: 4),
            Text('Looping',
                style: TextStyle(color: Color(0xFF7B7B9C), fontSize: 11)),
          ],
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _ControlButton(
      {required this.icon, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF2E2E4D),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _VideoGeneratingPlaceholder extends StatefulWidget {
  final String statusMessage;

  const _VideoGeneratingPlaceholder({required this.statusMessage});

  @override
  State<_VideoGeneratingPlaceholder> createState() =>
      _VideoGeneratingPlaceholderState();
}

class _VideoGeneratingPlaceholderState
    extends State<_VideoGeneratingPlaceholder>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.2, end: 0.7).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: Color.lerp(
              const Color(0xFF0F0F1A), const Color(0xFF001A1A), _anim.value),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
                color: Color(0xFF00D4AA), strokeWidth: 2),
            const SizedBox(height: 14),
            const Text('AI is generating...',
                style: TextStyle(color: Color(0xFF00D4AA), fontSize: 13)),
            const SizedBox(height: 4),
            Text(
              widget.statusMessage.isNotEmpty
                  ? widget.statusMessage
                  : 'Typically takes 60–120 seconds',
              style: const TextStyle(color: Color(0xFF4A4A7A), fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyVideoPreview extends StatelessWidget {
  const _EmptyVideoPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 160,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2E2E4D)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.video_library_outlined,
              color: Color(0xFF2E2E4D), size: 48),
          SizedBox(height: 10),
          Text('Generated video will appear here',
              style: TextStyle(color: Color(0xFF4A4A7A), fontSize: 12)),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF2A0F0F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5576C).withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFF5576C), size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: Color(0xFFF5576C), fontSize: 12, height: 1.5))),
        ],
      ),
    );
  }
}

// ─── Shared ───────────────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFF1E1E35),
          borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
          color: Color(0xFF7B7B9C),
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8),
    );
  }
}
