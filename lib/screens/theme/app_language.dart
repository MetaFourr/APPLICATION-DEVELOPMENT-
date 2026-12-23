import 'dart:convert';

import 'package:flutter/material.dart' as m;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart';

const String _kLangPrefKey = 'himommy_lang_code';

const Map<String, String> languageNames = {
  'en': 'English',
  'ms': 'Bahasa Melayu',
  'zh': '中文 (Mandarin)',
};

final m.ValueNotifier<m.Locale> appLocale =
    m.ValueNotifier<m.Locale>(const m.Locale('en'));

Map<String, Map<String, String>> _bundles = {
  'en': {},
  'ms': {},
  'zh': {},
};

String normalizeLangCode(String? code) {
  switch (code?.toLowerCase()) {
    case 'ms':
    case 'bm':
    case 'my':
      return 'ms';
    case 'zh':
    case 'zh_cn':
    case 'zh-hans':
    case 'zh-hant':
      return 'zh';
    default:
      return 'en';
  }
}

Future<void> _loadBundles() async {
  for (final code in const ['en', 'ms', 'zh']) {
    try {
      final raw = await rootBundle.loadString('assets/i18n/$code.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _bundles[code] = decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (e) {
      m.debugPrint('Failed to load assets/i18n/$code.json: $e');
    }
  }
}

Future<void> _saveLocalLang(String code) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangPrefKey, code);
  } catch (e) {
    m.debugPrint('Could not cache language locally: $e');
  }
}

Future<void> syncLanguageFromUser(User user, {bool persistLocal = true}) async {
  final metaLang = user.userMetadata?['lang'];
  if (metaLang is! String || metaLang.isEmpty) return;
  final code = normalizeLangCode(metaLang);
  appLocale.value = m.Locale(code);
  if (persistLocal) {
    await _saveLocalLang(code);
  }
}

/// Call once in main(), after Supabase.initialize.
Future<void> initLanguage() async {
  await _loadBundles();
  m.debugPrint(
    'I18N -> en:${_bundles['en']?.length} '
    'ms:${_bundles['ms']?.length} '
    'zh:${_bundles['zh']?.length}',
  );

  try {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_kLangPrefKey);
    if (cached != null && languageNames.containsKey(cached)) {
      appLocale.value = m.Locale(cached);
    }
  } catch (e) {
    m.debugPrint('Could not load cached language: $e');
  }

  final currentUser = supabase.auth.currentUser;
  if (currentUser != null) {
    await syncLanguageFromUser(currentUser, persistLocal: false);
  }

  supabase.auth.onAuthStateChange.listen((event) {
    if (event.event == AuthChangeEvent.signedIn ||
        event.event == AuthChangeEvent.userUpdated) {
      final user = event.session?.user;
      if (user != null) {
        syncLanguageFromUser(user, persistLocal: true);
      }
    }
  });
}

Future<void> setLanguage(String nameOrCode) async {
  final trimmed = nameOrCode.trim().toLowerCase();
  final String code;

  if (languageNames.containsKey(trimmed)) {
    code = trimmed;
  } else if (trimmed == 'chinese' ||
      trimmed == 'mandarin' ||
      trimmed.contains('中文') ||
      trimmed.contains('mandarin')) {
    code = 'zh';
  } else if (trimmed == 'malay' ||
      trimmed == 'bahasa melayu' ||
      trimmed.contains('melayu') ||
      trimmed.contains('malay')) {
    code = 'ms';
  } else {
    code = languageNames.entries
        .firstWhere(
          (e) => e.value.toLowerCase() == trimmed,
          orElse: () => const MapEntry('en', 'English'),
        )
        .key;
  }

  appLocale.value = m.Locale(code);
  await _saveLocalLang(code);

  if (supabase.auth.currentUser == null) return;
  try {
    await supabase.auth.updateUser(UserAttributes(data: {'lang': code}));
  } catch (e) {
    m.debugPrint('Could not save language: $e');
  }
}

String _interpolate(String template, Map<String, String>? args) {
  if (args == null || args.isEmpty) return template;
  var out = template;
  args.forEach((key, value) {
    out = out.replaceAll('{$key}', value);
  });
  return out;
}

extension TranslateExt on m.BuildContext {
  String tr(String key, {Map<String, String>? args}) {
    final code = normalizeLangCode(m.Localizations.localeOf(this).languageCode);
    final template = _bundles[code]?[key] ?? _bundles['en']?[key] ?? key;
    return _interpolate(template, args);
  }
}

/// Temporary compatibility wrapper so account_pages.dart and account_screen.dart
/// compile while you migrate them to m.Text(context.tr(...)).
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;

  @override
  m.Widget build(m.BuildContext context) => m.Text(
        context.tr(data),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
      );
}