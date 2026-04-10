import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TTSScreen extends StatefulWidget {
  const TTSScreen({super.key});

  @override
  State<TTSScreen> createState() => _TTSScreenState();
}

class _TTSScreenState extends State<TTSScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  final TextEditingController _textController = TextEditingController();
  bool _isPlaying = false;
  bool _isLoading = false;
  double _speechRate = 0.5;
  double _pitch = 1.0;
  String _selectedLanguage = 'en-US';
  String _selectedVoice = 'Default';
  List<Map<String, String>> _voices = [];

  final List<Map<String, String>> _languages = [
    {'code': 'en-US', 'label': 'English (US)'},
    {'code': 'en-GB', 'label': 'English (UK)'},
    {'code': 'ur-PK', 'label': 'Urdu'},
    {'code': 'ar-SA', 'label': 'Arabic'},
    {'code': 'fr-FR', 'label': 'French'},
    {'code': 'de-DE', 'label': 'German'},
    {'code': 'es-ES', 'label': 'Spanish'},
  ];

  @override
  void initState() {
    super.initState();
    _initTTS();
  }

  Future<void> _initTTS() async {
    await _flutterTts.setLanguage(_selectedLanguage);
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setPitch(_pitch);

    _flutterTts.setStartHandler(() {
      setState(() => _isPlaying = true);
    });

    _flutterTts.setCompletionHandler(() {
      setState(() {
        _isPlaying = false;
        _isLoading = false;
      });
    });

    _flutterTts.setErrorHandler((msg) {
      setState(() {
        _isPlaying = false;
        _isLoading = false;
      });
      _showSnackBar('Error: $msg', isError: true);
    });

    _flutterTts.setCancelHandler(() {
      setState(() {
        _isPlaying = false;
        _isLoading = false;
      });
    });

    // Load voices
    try {
      final voices = await _flutterTts.getVoices;
      if (voices != null) {
        final voiceList = <Map<String, String>>[];
        for (var v in voices) {
          if (v is Map) {
            final name = v['name']?.toString() ?? '';
            final locale = v['locale']?.toString() ?? '';
            if (name.isNotEmpty) {
              voiceList.add({'name': name, 'locale': locale});
            }
          }
        }
        setState(() {
          _voices = voiceList;
          if (_voices.isNotEmpty) _selectedVoice = _voices.first['name']!;
        });
      }
    } catch (_) {}
  }

  Future<void> _speak() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      _showSnackBar('Please enter some text first');
      return;
    }

    setState(() => _isLoading = true);
    await _flutterTts.setLanguage(_selectedLanguage);
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setPitch(_pitch);

    if (_selectedVoice != 'Default' && _voices.isNotEmpty) {
      try {
        await _flutterTts.setVoice({
          'name': _selectedVoice,
          'locale': _selectedLanguage,
        });
      } catch (_) {}
    }

    await _flutterTts.speak(text);
  }

  Future<void> _stop() async {
    await _flutterTts.stop();
    setState(() {
      _isPlaying = false;
      _isLoading = false;
    });
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFF5576C) : const Color(0xFF6C63FF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Text Input Card
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Enter your text'),
                const SizedBox(height: 10),
                TextField(
                  controller: _textController,
                  maxLines: 5,
                  maxLength: 1000,
                  style: const TextStyle(
                      color: Color(0xFFC8C8E8), fontSize: 14, height: 1.5),
                  decoration: InputDecoration(
                    hintText: 'Type something to hear it spoken aloud...',
                    hintStyle: const TextStyle(
                        color: Color(0xFF4A4A7A), fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFF0F0F1A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2E2E4D)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2E2E4D)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6C63FF)),
                    ),
                    counterStyle: const TextStyle(color: Color(0xFF4A4A7A)),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Language & Voice Row
          Row(
            children: [
              Expanded(
                child: _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Language'),
                      const SizedBox(height: 8),
                      DropdownButton<String>(
                        value: _selectedLanguage,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF1E1E35),
                        style: const TextStyle(
                            color: Color(0xFFC8C8E8), fontSize: 13),
                        underline: const SizedBox(),
                        icon: const Icon(Icons.keyboard_arrow_down,
                            color: Color(0xFF6C63FF), size: 18),
                        items: _languages
                            .map((l) => DropdownMenuItem(
                          value: l['code'],
                          child: Text(l['label']!,
                              overflow: TextOverflow.ellipsis),
                        ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedLanguage = v);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Pitch'),
                      const SizedBox(height: 2),
                      Slider(
                        value: _pitch,
                        min: 0.5,
                        max: 2.0,
                        divisions: 6,
                        activeColor: const Color(0xFF6C63FF),
                        inactiveColor: const Color(0xFF2E2E4D),
                        label: _pitch.toStringAsFixed(1),
                        onChanged: (v) => setState(() => _pitch = v),
                      ),
                      Text(
                        'Pitch: ${_pitch.toStringAsFixed(1)}×',
                        style: const TextStyle(
                            color: Color(0xFF7B7B9C), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Speed Control
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _Label('Speech speed'),
                    Text(
                      '${_speechRate.toStringAsFixed(1)}×',
                      style: const TextStyle(
                          color: Color(0xFF6C63FF),
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 8),
                    overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 16),
                    activeTrackColor: const Color(0xFF6C63FF),
                    inactiveTrackColor: const Color(0xFF2E2E4D),
                    thumbColor: Colors.white,
                    overlayColor: const Color(0x226C63FF),
                  ),
                  child: Slider(
                    value: _speechRate,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    onChanged: (v) => setState(() => _speechRate = v),
                  ),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Slow', style: TextStyle(color: Color(0xFF4A4A7A), fontSize: 10)),
                    Text('Normal', style: TextStyle(color: Color(0xFF4A4A7A), fontSize: 10)),
                    Text('Fast', style: TextStyle(color: Color(0xFF4A4A7A), fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Waveform Visualizer (decorative)
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Label('Audio preview'),
                const SizedBox(height: 10),
                _WaveformWidget(isPlaying: _isPlaying),
                if (_isPlaying)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Speaking...',
                      style: TextStyle(color: Color(0xFF6C63FF), fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Generate / Stop Button
          SizedBox(
            width: double.infinity,
            child: _isPlaying
                ? _GradientButton(
              onTap: _stop,
              colors: const [Color(0xFFF5576C), Color(0xFFE8475F)],
              icon: Icons.stop_rounded,
              label: 'Stop',
            )
                : _GradientButton(
              onTap: _isLoading ? null : _speak,
              colors: const [Color(0xFF6C63FF), Color(0xFF9B72CF)],
              icon: Icons.play_arrow_rounded,
              label: _isLoading ? 'Loading...' : 'Generate Speech',
              isLoading: _isLoading,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─── Waveform Widget ──────────────────────────────────────────────────────────
class _WaveformWidget extends StatefulWidget {
  final bool isPlaying;
  const _WaveformWidget({required this.isPlaying});

  @override
  State<_WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<_WaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heights = [14.0, 22.0, 30.0, 18.0, 36.0, 24.0, 32.0, 16.0, 28.0, 20.0, 36.0, 14.0, 24.0, 30.0, 18.0];
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(heights.length, (i) {
              final animH = widget.isPlaying
                  ? heights[i] * (0.5 + 0.5 * _controller.value * ((i % 3 == 0) ? 1 : -1).sign.abs())
                  : heights[i] * 0.4;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 3,
                  height: animH,
                  decoration: BoxDecoration(
                    color: widget.isPlaying
                        ? const Color(0xFF6C63FF)
                        : const Color(0xFF2E2E4D),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────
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
        borderRadius: BorderRadius.circular(16),
      ),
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
        letterSpacing: 0.8,
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final VoidCallback? onTap;
  final List<Color> colors;
  final IconData icon;
  final String label;
  final bool isLoading;

  const _GradientButton({
    required this.onTap,
    required this.colors,
    required this.icon,
    required this.label,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              else
                Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}