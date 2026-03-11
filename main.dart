import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PreferencesManager.getInstance(); // Ініціалізація Singleton
  runApp(const MyApp());
}

// --- СЕРВІС (PreferencesManager Singleton) ---
class PreferencesManager {
  static PreferencesManager? _instance;
  static SharedPreferences? _prefs;

  PreferencesManager._();

  static Future<PreferencesManager> getInstance() async {
    _instance ??= PreferencesManager._();
    _prefs ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  // Метод для збереження будь-якого значення
  Future<void> saveData(String key, dynamic value) async {
    if (value is String) await _prefs?.setString(key, value);
    if (value is int) await _prefs?.setInt(key, value);
    if (value is bool) await _prefs?.setBool(key, value);
    if (value is double) await _prefs?.setDouble(key, value);
    if (value is List<String>) await _prefs?.setStringList(key, value);
  }

  dynamic getData(String key, dynamic defaultValue) {
    return _prefs?.get(key) ?? defaultValue;
  }

  Future<void> clear() async => await _prefs?.clear();

  String exportJson() {
    Map<String, dynamic> allData = {};
    _prefs?.getKeys().forEach((key) {
      allData[key] = _prefs?.get(key);
    });
    return const JsonEncoder.withIndent('  ').convert(allData);
  }
}

// --- UI ДОДАТОК ---
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Settings Manager',
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      home: const SettingsScreen(),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _prefs = PreferencesManager._instance!;

  // Контролери для профілю
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Поточні значення
  int _age = 18;
  double _fontSize = 16.0;
  String _theme = 'system';
  String _language = 'Українська';
  bool _isCompact = false;
  bool _push = true;
  bool _emailNotify = false;
  List<String> _categories = ['Технології', 'Освіта'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    setState(() {
      _nameController.text = _prefs.getData('name', 'Вероніка');
      _emailController.text = _prefs.getData('email', 'test@mail.com');
      _age = _prefs.getData('age', 20);
      _fontSize = _prefs.getData('fontSize', 16.0);
      _theme = _prefs.getData('theme', 'system');
      _language = _prefs.getData('lang', 'Українська');
      _isCompact = _prefs.getData('compact', false);
      _push = _prefs.getData('push', true);
      _emailNotify = _prefs.getData('emailNotify', false);
      _categories = _prefs.getData('categories', <String>['Технології']);
    });
  }

  void _autoSave(String key, dynamic value) {
    _prefs.saveData(key, value);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Збережено: $key'),
        duration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Налаштування (9.1)'),
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: _showExport),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetSettings,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection('Профіль', [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Ім'я"),
              onChanged: (v) => _autoSave('name', v),
            ),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: "Email"),
              onChanged: (v) => _autoSave('email', v),
            ),
            const SizedBox(height: 10),
            Text("Вік: $_age"),
            Slider(
              value: _age.toDouble(),
              min: 1,
              max: 100,
              onChanged: (v) => setState(() => _age = v.toInt()),
              onChangeEnd: (v) => _autoSave('age', v.toInt()),
            ),
          ]),

          _buildSection('Вигляд (UI)', [
            const Text("Тема"),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'light', label: Text('Light')),
                ButtonSegment(value: 'dark', label: Text('Dark')),
                ButtonSegment(value: 'system', label: Text('System')),
              ],
              selected: {_theme},
              onSelectionChanged: (v) {
                setState(() => _theme = v.first);
                _autoSave('theme', v.first);
              },
            ),
            const SizedBox(height: 15),
            Text("Розмір шрифту: ${_fontSize.toInt()}"),
            Slider(
              value: _fontSize,
              min: 12,
              max: 24,
              onChanged: (v) => setState(() => _fontSize = v),
              onChangeEnd: (v) => _autoSave('fontSize', v),
            ),
            SwitchListTile(
              title: const Text("Компактний режим"),
              value: _isCompact,
              onChanged: (v) {
                setState(() => _isCompact = v);
                _autoSave('compact', v);
              },
            ),
          ]),

          _buildSection('Категорії', [
            Wrap(
              spacing: 8,
              children: _categories
                  .map(
                    (cat) => Chip(
                      label: Text(cat),
                      onDeleted: () {
                        setState(() => _categories.remove(cat));
                        _autoSave('categories', _categories);
                      },
                    ),
                  )
                  .toList(),
            ),
            TextButton(
              onPressed: () => _addCategory(),
              child: const Text("+ Додати категорію"),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const Divider(),
        ...children,
        const SizedBox(height: 25),
      ],
    );
  }

  void _addCategory() {
    setState(() => _categories.add("Нова ${_categories.length + 1}"));
    _autoSave('categories', _categories);
  }

  void _resetSettings() async {
    await _prefs.clear();
    _loadSettings();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Налаштування скинуто')));
  }

  void _showExport() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text("JSON Експорт"),
        content: SingleChildScrollView(child: Text(_prefs.exportJson())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}
