import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// «ألحاني»: الألحان اللي المستخدم حطها في المفضلة. بنحفظ (المكتبة|رقم اللحن) ونلاقيها وقت العرض.
class HymnFavorites extends ChangeNotifier {
  HymnFavorites._(this._prefs, this._keys);
  static const _k = 'hymn_favs';
  static HymnFavorites? _instance;
  final SharedPreferences _prefs;
  final List<String> _keys;

  static Future<HymnFavorites> load() async {
    if (_instance != null) return _instance!;
    final p = await SharedPreferences.getInstance();
    return _instance = HymnFavorites._(p, List.of(p.getStringList(_k) ?? const []));
  }

  static String keyOf(String lib, String pieceId) => '$lib|$pieceId';

  List<String> get keys => List.unmodifiable(_keys);
  bool has(String lib, String pieceId) => _keys.contains(keyOf(lib, pieceId));

  void toggle(String lib, String pieceId) {
    final k = keyOf(lib, pieceId);
    _keys.contains(k) ? _keys.remove(k) : _keys.insert(0, k);
    _prefs.setStringList(_k, _keys);
    notifyListeners();
  }
}
