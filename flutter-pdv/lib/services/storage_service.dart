import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static SharedPreferences? _prefs;

  // Inicializar SharedPreferences
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Salvar string
  static Future<bool> saveString(String key, String value) async {
    await init();
    return _prefs!.setString(key, value);
  }

  // Obter string
  static Future<String?> getString(String key) async {
    await init();
    return _prefs!.getString(key);
  }

  // Salvar int
  static Future<bool> saveInt(String key, int value) async {
    await init();
    return _prefs!.setInt(key, value);
  }

  // Obter int
  static Future<int?> getInt(String key) async {
    await init();
    return _prefs!.getInt(key);
  }

  // Salvar double
  static Future<bool> saveDouble(String key, double value) async {
    await init();
    return _prefs!.setDouble(key, value);
  }

  // Obter double
  static Future<double?> getDouble(String key) async {
    await init();
    return _prefs!.getDouble(key);
  }

  // Salvar bool
  static Future<bool> saveBool(String key, bool value) async {
    await init();
    return _prefs!.setBool(key, value);
  }

  // Obter bool
  static Future<bool?> getBool(String key) async {
    await init();
    return _prefs!.getBool(key);
  }

  // Salvar lista de strings
  static Future<bool> saveStringList(String key, List<String> value) async {
    await init();
    return _prefs!.setStringList(key, value);
  }

  // Obter lista de strings
  static Future<List<String>?> getStringList(String key) async {
    await init();
    return _prefs!.getStringList(key);
  }

  // Salvar objeto JSON
  static Future<bool> saveJson(String key, Map<String, dynamic> value) async {
    await init();
    final jsonString = jsonEncode(value);
    return _prefs!.setString(key, jsonString);
  }

  // Obter objeto JSON
  static Future<Map<String, dynamic>?> getJson(String key) async {
    await init();
    final jsonString = _prefs!.getString(key);
    if (jsonString == null) return null;
    
    try {
      return jsonDecode(jsonString);
    } catch (e) {
      return null;
    }
  }

  // Remover chave
  static Future<bool> remove(String key) async {
    await init();
    return _prefs!.remove(key);
  }

  // Limpar tudo
  static Future<bool> clear() async {
    await init();
    return _prefs!.clear();
  }

  // Verificar se existe
  static Future<bool> containsKey(String key) async {
    await init();
    return _prefs!.containsKey(key);
  }

  // Obter todas as chaves
  static Future<Set<String>> getKeys() async {
    await init();
    return _prefs!.getKeys();
  }
}