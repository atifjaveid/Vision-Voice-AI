import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:gal/gal.dart';

class ImageGenScreen extends StatefulWidget {
  const ImageGenScreen({super.key});

  @override
  State<ImageGenScreen> createState() => _ImageGenScreenState();
}

class _ImageGenScreenState extends State<ImageGenScreen> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _negPromptController = TextEditingController();

  bool _isGenerating = false;
  Uint8List? _imageBytes;
  String? _errorMessage;

  String _selectedModelKey = 'flux';
  String _selectedStyle = 'Photorealistic';
  String _selectedAspect = '768x512';

  final List<Map<String, String>> _models = [
    {'key': 'flux', 'label': 'FLUX ⚡', 'hint': 'Best quality • Default model'},
    {'key': 'flux-realism', 'label': 'FLUX Realism 📷', 'hint': 'Optimised for photorealistic images'},
    {'key': 'flux-anime', 'label': 'FLUX Anime 🌸', 'hint': 'Anime & illustration style'},
    {'key': 'flux-3d', 'label': 'FLUX 3D 🎮', 'hint': '3D render style'},
    {'key': 'turbo', 'label': 'Turbo ⚡⚡', 'hint': 'Fastest generation speed'},
  ];

  final List<Map<String, String>> _promptExamples = [
    {'text': 'A golden retriever running on a beach at sunset'},
    {'text': 'Timelapse of clouds over a mountain range'},
    {'text': 'A futuristic city with flying cars at night'},
    {'text': 'Waves crashing on rocky cliffs, dramatic lighting'},
    {'text': 'A campfire in the forest with sparks flying'},
  ];

  final List<Map<String, String>> _aspects = [
    {'label': 'Landscape', 'value': '768x512'},
    {'label': 'Portrait', 'value': '512x768'},
    {'label': 'Square', 'value': '512x512'},
    {'label': 'Wide', 'value': '1024x512'},
  ];

  final List<Map<String, dynamic>> _styles = [
    {'label': 'Photorealistic', 'icon': Icons.photo_camera, 'suffix': ', photorealistic, 8k, ultra detailed, cinematic lighting'},
    {'label': 'Anime', 'icon': Icons.animation, 'suffix': ', anime style, vibrant colors, detailed illustration'},
    {'label': 'Oil Painting', 'icon': Icons.brush, 'suffix': ', oil painting style, artistic, textured, masterpiece'},
    {'label': 'Pixel Art', 'icon': Icons.grid_on, 'suffix': ', pixel art, retro game style, 16-bit'},
    {'label': 'Watercolor', 'icon': Icons.water_drop, 'suffix': ', watercolor painting, soft colors, artistic'},
    {'label': '3D Render', 'icon': Icons.view_in_ar, 'suffix': ', 3D render, octane render, highly detailed, studio lighting'},
  ];

  Map<String, String> get _selectedModel =>
      _models.firstWhere((m) => m['key'] == _selectedModelKey);

  String get _fullPrompt {
    final text = _promptController.text.trim();
    final styleData = _styles.firstWhere((s) => s['label'] == _selectedStyle);
    final neg = _negPromptController.text.trim();
    if (neg.isNotEmpty) {
      return '$text${styleData['suffix']} | negative: $neg';
    }
    return '$text${styleData['suffix']}';
  }

  Future<void> _generateImage() async {
    if (_promptController.text.trim().isEmpty) {
      _showSnackBar('Enter a prompt first');
      return;
    }

    setState(() {
      _isGenerating = true;
      _imageBytes = null;
      _errorMessage = null;
    });

    try {
      final parts = _selectedAspect.split('x');
      final width = parts[0];
      final height = parts[1];
      final seed = DateTime.now().millisecondsSinceEpoch % 99999;
      final encodedPrompt = Uri.encodeComponent(_fullPrompt);

      final url = Uri.parse(
        'https://image.pollinations.ai/prompt/$encodedPrompt'
            '?model=$_selectedModelKey'
            '&width=$width'
            '&height=$height'
            '&seed=$seed'
            '&nologo=true'
            '&enhance=true',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 120));

      if (response.statusCode == 200) {
        setState(() {
          _imageBytes = response.bodyBytes;
          _isGenerating = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Generation failed (${response.statusCode}).\nTry a different prompt or model.';
          _isGenerating = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error: ${e.toString()}';
        _isGenerating = false;
      });
    }
  }

  // ── Download image to gallery ─────────────────────────────────────────────
  Future<void> _downloadImage() async {
    if (_imageBytes == null) return;

    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          _showSnackBar('Storage permission denied');
          return;
        }
      }

      await Gal.putImageBytes(
        _imageBytes!,
        name: 'ai_image_${DateTime.now().millisecondsSinceEpoch}',
      );
      _showSnackBar('Image saved to gallery ✓');
    } on GalException catch (e) {
      _showSnackBar('Error saving: ${e.type.toString()}');
    } catch (e) {
      _showSnackBar('Error saving: ${e.toString()}');
    }
  }

  // ── Open fullscreen viewer ────────────────────────────────────────────────
  void _openFullscreen() {
    if (_imageBytes == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullscreenImageViewer(
          imageBytes: _imageBytes!,
          onDownload: _downloadImage,
        ),
      ),
    );
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFF093FB),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    _negPromptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Prompt card ──
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Prompt'),
                const SizedBox(height: 10),
                TextField(
                  controller: _promptController,
                  maxLines: 3,
                  style: const TextStyle(color: Color(0xFFC8C8E8), fontSize: 14),
                  decoration: _inputDecoration(
                    hint: 'Describe the image you want to create...',
                    focusColor: const Color(0xFFF093FB),
                  ),
                ),
                const SizedBox(height: 10),
                const _Label('Quick examples'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _promptExamples.map((ex) {
                    return GestureDetector(
                      onTap: () => setState(() => _promptController.text = ex['text']!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F0F1A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF2E2E4D)),
                        ),
                        child: Text(ex['text']!, style: const TextStyle(color: Color(0xFF9B9BC8), fontSize: 11)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const _Label('Negative Prompt'),
                const SizedBox(height: 8),
                TextField(
                  controller: _negPromptController,
                  maxLines: 2,
                  style: const TextStyle(color: Color(0xFFC8C8E8), fontSize: 13),
                  decoration: _inputDecoration(
                    hint: 'e.g. blurry, low quality, ugly, watermark...',
                    focusColor: const Color(0xFFF5576C),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Style presets ──
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Style Preset'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _styles.map((style) {
                    final isSelected = _selectedStyle == style['label'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedStyle = style['label']),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF2A1A2E) : const Color(0xFF0F0F1A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? const Color(0xFFF093FB) : const Color(0xFF2E2E4D),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              style['icon'] as IconData,
                              size: 14,
                              color: isSelected ? const Color(0xFFF093FB) : const Color(0xFF7B7B9C),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              style['label'],
                              style: TextStyle(
                                color: isSelected ? const Color(0xFFF093FB) : const Color(0xFF7B7B9C),
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Aspect ratio ──
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Aspect Ratio'),
                const SizedBox(height: 10),
                Row(
                  children: _aspects.map((a) {
                    final isSelected = _selectedAspect == a['value'];
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedAspect = a['value']!),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF2A1A2E) : const Color(0xFF0F0F1A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? const Color(0xFFF093FB) : const Color(0xFF2E2E4D),
                            ),
                          ),
                          child: Text(
                            a['label']!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isSelected ? const Color(0xFFF093FB) : const Color(0xFF7B7B9C),
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Model selector ──
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _Label('Model'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A7A4A),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Pollinations • 100% Free',
                        style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButton<String>(
                  value: _selectedModelKey,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF1E1E35),
                  style: const TextStyle(color: Color(0xFFC8C8E8), fontSize: 13),
                  underline: const SizedBox(),
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFFF093FB), size: 18),
                  items: _models
                      .map((m) => DropdownMenuItem<String>(
                    value: m['key'],
                    child: Text(m['label']!, style: const TextStyle(color: Color(0xFFC8C8E8))),
                  ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedModelKey = v);
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedModel['hint']!,
                  style: const TextStyle(color: Color(0xFF7B7B9C), fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Generate button ──
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: _isGenerating ? null : _generateImage,
              child: AnimatedOpacity(
                opacity: _isGenerating ? 0.7 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFF093FB), Color(0xFFF5576C)]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _isGenerating
                        ? []
                        : [BoxShadow(color: const Color(0xFFF093FB).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isGenerating)
                        const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      else
                        const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _isGenerating ? 'Generating...' : 'Generate Image',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Result card ──
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _Label('Result'),
                    if (_imageBytes != null)
                      Row(
                        children: [
                          // Download button
                          GestureDetector(
                            onTap: _downloadImage,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A2E1A),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.5)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.download_rounded, color: Color(0xFF4CAF50), size: 14),
                                  SizedBox(width: 4),
                                  Text('Save', style: TextStyle(color: Color(0xFF4CAF50), fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Fullscreen button
                          GestureDetector(
                            onTap: _openFullscreen,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1A2E),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFF093FB).withOpacity(0.5)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.fullscreen, color: Color(0xFFF093FB), size: 14),
                                  SizedBox(width: 4),
                                  Text('View', style: TextStyle(color: Color(0xFFF093FB), fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Clear button
                          GestureDetector(
                            onTap: () => setState(() { _imageBytes = null; _errorMessage = null; }),
                            child: const Icon(Icons.close, color: Color(0xFF7B7B9C), size: 16),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_isGenerating)
                  const _GeneratingPlaceholder()
                else if (_errorMessage != null && _imageBytes == null)
                  _ErrorView(message: _errorMessage!, onRetry: _generateImage)
                else if (_imageBytes != null)
                    GestureDetector(
                      onTap: _openFullscreen,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(_imageBytes!, width: double.infinity, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.fullscreen, color: Colors.white, size: 18),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const _EmptyPreview(),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, required Color focusColor}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF4A4A6A), fontSize: 13),
      filled: true,
      fillColor: const Color(0xFF0F0F1A),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2E2E4D))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2E2E4D))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: focusColor)),
      contentPadding: const EdgeInsets.all(14),
    );
  }
}

// ─── Fullscreen Image Viewer ──────────────────────────────────────────────────

class _FullscreenImageViewer extends StatefulWidget {
  final Uint8List imageBytes;
  final VoidCallback onDownload;

  const _FullscreenImageViewer({required this.imageBytes, required this.onDownload});

  @override
  State<_FullscreenImageViewer> createState() => _FullscreenImageViewerState();
}

class _FullscreenImageViewerState extends State<_FullscreenImageViewer> {
  bool _showControls = true;
  final TransformationController _transformController = TransformationController();

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _showControls = !_showControls),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Zoomable image
            InteractiveViewer(
              transformationController: _transformController,
              minScale: 0.5,
              maxScale: 5.0,
              child: Center(
                child: Image.memory(widget.imageBytes, fit: BoxFit.contain),
              ),
            ),

            // Top bar
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back button
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                        ),
                      ),
                      // Action buttons
                      Row(
                        children: [
                          // Reset zoom
                          GestureDetector(
                            onTap: _resetZoom,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.zoom_out_map, color: Colors.white, size: 18),
                            ),
                          ),
                          // Download
                          GestureDetector(
                            onTap: () {
                              widget.onDownload();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFFF093FB), Color(0xFFF5576C)]),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.download_rounded, color: Colors.white, size: 16),
                                  SizedBox(width: 6),
                                  Text('Save to Gallery', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom hint
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Pinch to zoom • Tap to toggle controls',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared Widgets ────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF1E1E35), borderRadius: BorderRadius.circular(16)),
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
      style: const TextStyle(color: Color(0xFF7B7B9C), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.8),
    );
  }
}

class _GeneratingPlaceholder extends StatelessWidget {
  const _GeneratingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(color: const Color(0xFF2A1A2E), borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(color: Color(0xFFF093FB), strokeWidth: 2.5)),
          const SizedBox(height: 14),
          const Text('Generating your image...', style: TextStyle(color: Color(0xFF9B9BBC), fontSize: 13)),
          const SizedBox(height: 4),
          Text('This may take a few seconds', style: TextStyle(color: const Color(0xFF7B7B9C).withOpacity(0.7), fontSize: 11)),
        ],
      ),
    );
  }
}

class _EmptyPreview extends StatelessWidget {
  const _EmptyPreview();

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
          Icon(Icons.image_outlined, color: Color(0xFF2E2E4D), size: 48),
          SizedBox(height: 8),
          Text('Your image will appear here', style: TextStyle(color: Color(0xFF3E3E5D), fontSize: 12)),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF2A0F0F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5576C).withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.error_outline, color: Color(0xFFF5576C), size: 18)),
              const SizedBox(width: 10),
              Expanded(child: Text(message, style: const TextStyle(color: Color(0xFFF5576C), fontSize: 12, height: 1.5))),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3A1515),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF5576C).withOpacity(0.5)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh, color: Color(0xFFF5576C), size: 14),
                  SizedBox(width: 6),
                  Text('Try Again', style: TextStyle(color: Color(0xFFF5576C), fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}