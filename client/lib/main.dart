import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WaifuApp());
}

class WaifuApp extends StatelessWidget {
  const WaifuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yuki',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD9EDE2),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const AppRoot(),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  String _apiKey = '';
  String _model = 'llama-3.3-70b-versatile';
  String _baseUrl = 'https://api.groq.com/openai/v1';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiKey  = prefs.getString('api_key')  ?? '';
      _model   = prefs.getString('model')    ?? 'llama-3.3-70b-versatile';
      _baseUrl = prefs.getString('base_url') ?? 'https://api.groq.com/openai/v1';
      _loaded  = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Color(0xFFD9EDE2),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // First launch — no API key yet
    if (_apiKey.isEmpty) {
      return SettingsScreen(
        apiKey: _apiKey,
        model: _model,
        baseUrl: _baseUrl,
        isFirstLaunch: true,
        onSave: (key, model, url) {
          setState(() {
            _apiKey  = key;
            _model   = model;
            _baseUrl = url;
          });
        },
      );
    }

    return HomeScreen(
      apiKey: _apiKey,
      model: _model,
      baseUrl: _baseUrl,
    );
  }
}