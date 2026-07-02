import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  final String apiKey;
  final String model;
  final String baseUrl;
  final bool isFirstLaunch;
  final Function(String apiKey, String model, String baseUrl) onSave;

  const SettingsScreen({
    super.key,
    required this.apiKey,
    required this.model,
    required this.baseUrl,
    this.isFirstLaunch = false,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _keyCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _urlCtrl;

  final List<Map<String, String>> _presets = [
    {
      'name': 'Groq (free, fast)',
      'url': 'https://api.groq.com/openai/v1',
      'model': 'llama-3.3-70b-versatile',
    },
    {
      'name': 'Gemini Flash (free)',
      'url': 'https://generativelanguage.googleapis.com/v1beta/openai/',
      'model': 'gemini-2.0-flash',
    },
    {
      'name': 'OpenAI',
      'url': 'https://api.openai.com/v1',
      'model': 'gpt-4o-mini',
    },
    {
      'name': 'Claude',
      'url': 'https://api.anthropic.com/v1',
      'model': 'claude-3-5-haiku-20241022',
    },
    {
      'name': 'Home PC (Ollama)',
      'url': 'http://100.64.0.1:11434/v1',
      'model': 'qwen2.5:7b',
    },
  ];

  @override
  void initState() {
    super.initState();
    _keyCtrl   = TextEditingController(text: widget.apiKey);
    _modelCtrl = TextEditingController(text: widget.model);
    _urlCtrl   = TextEditingController(text: widget.baseUrl);
  }

  Future<void> _save() async {
    final key   = _keyCtrl.text.trim();
    final model = _modelCtrl.text.trim();
    final url   = _urlCtrl.text.trim();

    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an API key')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_key',  key);
    await prefs.setString('model',    model);
    await prefs.setString('base_url', url);

    widget.onSave(key, model, url);
    if (mounted && !widget.isFirstLaunch) Navigator.pop(context);
    if (mounted && widget.isFirstLaunch) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('Restart the app to start chatting! 🌸'),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9EDE2),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.isFirstLaunch ? 'Welcome to Yuki 🌸' : 'Settings'),
        automaticallyImplyLeading: !widget.isFirstLaunch,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isFirstLaunch) ...[
              const Text(
                'Choose your AI provider and enter your API key to get started.',
                style: TextStyle(fontSize: 15, color: Colors.black54),
              ),
              const SizedBox(height: 24),
            ],

            // Preset selector
            const Text('Provider', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _presets.map((p) => ActionChip(
                label: Text(p['name']!),
                backgroundColor: Colors.white.withOpacity(0.5),
                onPressed: () => setState(() {
                  _urlCtrl.text   = p['url']!;
                  _modelCtrl.text = p['model']!;
                }),
              )).toList(),
            ),
            const SizedBox(height: 20),

            // API Key
            const Text('API Key', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _keyCtrl,
              obscureText: true,
              decoration: _inputDeco('sk-... or gsk_... or AIza...'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Free keys: console.groq.com · aistudio.google.com',
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
            const SizedBox(height: 16),

            // Model
            const Text('Model', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _modelCtrl,
              decoration: _inputDeco('e.g. llama-3.3-70b-versatile'),
            ),
            const SizedBox(height: 16),

            // Base URL
            const Text('API Base URL', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              decoration: _inputDeco('https://api.groq.com/openai/v1'),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B9D),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  widget.isFirstLaunch ? 'Start Chatting! 🌸' : 'Save',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white.withOpacity(0.55),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  @override
  void dispose() {
    _keyCtrl.dispose();
    _modelCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }
}