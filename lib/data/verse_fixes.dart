import 'dart:convert';

import 'package:flutter/services.dart';

import 'bible.dart';

/// تصحيح التشكيل التالف في نص الكتاب (ترجمة فاندايك من bolls.life).
///
/// المصدر فيه ٣٥ آية تنوينها وشدّتها اتبوّظوا (رموز زي ÷ و¾ و E). النص الصح لكل آية منهم اتاخد من نسخة فان دايك المشكّلة
/// على موقع إنجيل (injeel.com)، واتأكدنا إن الكلمات متطابقة كلمة بكلمة مع نص المصدر (من غير التشكيل) قبل ما نعتمد أي تصحيح.
/// الملف: assets/svd_fixes.json، والمفتاح «كتاب.إصحاح.آية».
class VerseFixes {
  VerseFixes._();
  static Map<String, String> _fixes = const {};

  static Future<void> load() async {
    try {
      final raw = jsonDecode(await rootBundle.loadString('assets/svd_fixes.json')) as Map<String, dynamic>;
      _fixes = {for (final e in raw.entries) e.key: e.value as String};
    } catch (_) {/* من غير التصحيح بنفضل على التنضيف العادي */}
  }

  static String? of(int book, int chapter, int verse) => _fixes['$book.$chapter.$verse'];
}

/// نص الآية جاهز للعرض: تصحيح التشكيل لو متاح، وإلا التنضيف العادي ([cleanVerse]).
String fixVerse(int book, int chapter, int verse, String raw) => VerseFixes.of(book, chapter, verse) ?? cleanVerse(raw);
