import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/llm_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final String apiKey;
  final String model;
  final String baseUrl;

  const HomeScreen({
    super.key,
    required this.apiKey,
    required this.model,
    required this.baseUrl,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  InAppWebViewController? _webView;
  late LlmService _llm;
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening  = false;
  bool _isSpeaking   = false;
  bool _autoListen   = false;
  bool _sttReady     = false;
  String _status     = 'Tap mic to speak';
  String _transcript = '';

  final TextEditingController _inputCtrl = TextEditingController();
  final List<Map<String, String>> _messages = [];

  @override
  void initState() {
    super.initState();
    _llm = LlmService(
      apiKey: widget.apiKey,
      model: widget.model,
      baseUrl: widget.baseUrl,
    );
    _initSTT();
    _initTTS();
  }

  Future<void> _initSTT() async {
    await Permission.microphone.request();
    final available = await _stt.initialize(
      onError: (e) => setState(() => _status = 'STT error: $e'),
    );
    setState(() => _sttReady = available);
  }

  Future<void> _initTTS() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.95);
    await _tts.setPitch(1.15); // slightly higher pitch for waifu voice
    _tts.setCompletionHandler(() {
      setState(() => _isSpeaking = false);
      if (_autoListen) {
        Future.delayed(const Duration(milliseconds: 600), _startListening);
      }
    });
  }

  Future<void> _startListening() async {
    if (!_sttReady || _isListening) return;
    setState(() {
      _isListening = true;
      _transcript  = '';
      _status      = 'Listening... 🎤';
    });

    await _stt.listen(
      onResult: (result) {
        setState(() => _transcript = result.recognizedWords);
        if (result.finalResult && _transcript.isNotEmpty) {
          _stopListening();
          _sendMessage(_transcript);
        }
      },
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      localeId: 'en_US',
    );
  }

  Future<void> _stopListening() async {
    await _stt.stop();
    setState(() {
      _isListening = false;
      _status      = 'Processing...';
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    _inputCtrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _status = 'Thinking...';
    });

    // Set thinking pose on avatar
    _webView?.evaluateJavascript(
      source: 'waifuAPI.playMotion("squat")',
    );

    try {
      final response = await _llm.chat(_messages);

      // Extract emotion + motion tags
      final emotion = _extractTag(response, [
        'happy','sad','surprised','embarrassed',
        'thinking','excited','calm','neutral'
      ]);
      final motion = _extractTag(response, [
        'greeting','peaceSign','shoot','spin',
        'modelPose','squat','showFullBody'
      ]);
      final cleanText = _removeTags(response);

      setState(() {
        _messages.add({'role': 'assistant', 'content': cleanText});
        _status = 'Speaking...';
        _isSpeaking = true;
      });

      // Drive avatar
      if (emotion != null) {
        _webView?.evaluateJavascript(
          source: 'waifuAPI.setEmotion("$emotion")',
        );
      }
      if (motion != null) {
        _webView?.evaluateJavascript(
          source: 'waifuAPI.playMotion("$motion")',
        );
      }

      // Speak the response
      await _tts.speak(cleanText);

    } catch (e) {
      setState(() => _status = 'Error: check your API key');
    }
  }

  String? _extractTag(String text, List<String> tags) {
    final lower = text.toLowerCase();
    for (final tag in tags) {
      if (lower.contains('[$tag]')) return tag;
    }
    return null;
  }

  String _removeTags(String text) {
    final allTags = [
      'happy','sad','surprised','embarrassed','thinking',
      'excited','calm','neutral','greeting','peaceSign',
      'shoot','spin','modelPose','squat','showFullBody'
    ];
    for (final tag in allTags) {
      text = text.replaceAll('[$tag]', '').replaceAll('[${tag.toUpperCase()}]', '');
    }
    return text.trim();
  }

  @override
  void dispose() {
    _stt.stop();
    _tts.stop();
    _inputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9EDE2),
      body: Stack(
        children: [

          // ── 3D Avatar WebView (full screen) ──────────────
          Positioned.fill(
            child: InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri('https://axl-afk.github.io/waifu-assistant/'),
              ),
              initialSettings: InAppWebViewSettings(
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                transparentBackground: true,
                hardwareAcceleration: true,
              ),
              onWebViewCreated: (c) => _webView = c,
            ),
          ),

          // ── Status pill ───────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _status,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ),

          // ── Settings button ───────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 6,
            right: 12,
            child: IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    apiKey: widget.apiKey,
                    model: widget.model,
                    baseUrl: widget.baseUrl,
                    onSave: (key, model, url) {
                      _llm = LlmService(
                        apiKey: key,
                        model: model,
                        baseUrl: url,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // ── Chat history (last 4 messages) ────────────────
          Positioned(
            bottom: 110,
            left: 12, right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _messages.reversed.take(4).toList().reversed
                  .map((m) => _ChatBubble(message: m))
                  .toList(),
            ),
          ),

          // ── Bottom bar ────────────────────────────────────
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 12,
            left: 12, right: 12,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _inputCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Type to Yuki...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12,
                        ),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Btn(
                  icon: Icons.send_rounded,
                  color: Colors.white60,
                  onTap: () => _sendMessage(_inputCtrl.text),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTapDown: (_) => _startListening(),
                  onTapUp: (_) => _stopListening(),
                  onTapCancel: () => _stopListening(),
                  child: _Btn(
                    icon: _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening
                        ? const Color(0xFFFF6B9D)
                        : Colors.white60,
                    onTap: null,
                  ),
                ),
                const SizedBox(width: 8),
                _Btn(
                  icon: _autoListen
                      ? Icons.loop
                      : Icons.loop_outlined,
                  color: _autoListen
                      ? const Color(0xFFFF6B9D)
                      : Colors.white60,
                  onTap: () => setState(() => _autoListen = !_autoListen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final Map<String, String> message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message['role'] == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? Colors.white.withOpacity(0.55)
              : Colors.white.withOpacity(0.35),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message['content'] ?? '',
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _Btn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46, height: 46,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, size: 22),
      ),
    );
  }
}