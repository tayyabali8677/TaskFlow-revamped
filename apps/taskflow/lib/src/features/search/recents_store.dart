/// Recent searches and recent items, kept on this device in
/// `device_preferences` (never synced: what you looked at is not shared).
///
/// Both lists are small JSON strings under one key each. A value that cannot
/// be read is treated as empty, so a damaged preference never breaks the
/// palette; a write that fails is swallowed for the same reason, because the
/// palette is useful without its history.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart';

const String recentSearchesKey = 'palette.recentSearches';
const String recentItemsKey = 'palette.recentItems';

/// Most past searches and items kept.
const int maxRecentSearches = 8;
const int maxRecentItems = 6;

final class RecentsStore {
  RecentsStore(this._prefs);

  final PreferenceStore _prefs;

  Future<List<String>> searches() async {
    final raw = await _read(recentSearchesKey);
    return [
      for (final v in raw)
        if (v is String && v.trim().isNotEmpty) v,
    ];
  }

  /// Remembers [query] at the front; the same words in any case move up
  /// instead of repeating. Blank queries are ignored.
  Future<void> addSearch(String query) async {
    final text = query.trim();
    if (text.isEmpty) return;
    final list = await searches();
    list.removeWhere((q) => q.toLowerCase() == text.toLowerCase());
    list.insert(0, text);
    await _write(recentSearchesKey, list.take(maxRecentSearches).toList());
  }

  Future<void> clearSearches() => _remove(recentSearchesKey);

  Future<List<SearchResult>> items() async {
    final raw = await _read(recentItemsKey);
    final out = <SearchResult>[];
    for (final v in raw) {
      if (v is! Map) continue;
      final kind = _kindOf(v['k']);
      final id = v['i'];
      final title = v['t'];
      if (kind == null || id is! String || title is! String) continue;
      out.add(SearchResult(kind: kind, id: id, title: title));
    }
    return out;
  }

  /// Remembers an opened result. Commands are not remembered: they already
  /// appear as suggestions.
  Future<void> addItem(SearchResult result) async {
    if (result.kind == SearchKind.command) return;
    final list = await items();
    list.removeWhere((r) => r.kind == result.kind && r.id == result.id);
    list.insert(
      0,
      SearchResult(kind: result.kind, id: result.id, title: result.title),
    );
    await _write(recentItemsKey, [
      for (final r in list.take(maxRecentItems))
        {'k': r.kind.name, 'i': r.id, 't': r.title},
    ]);
  }

  Future<void> clearItems() => _remove(recentItemsKey);

  static SearchKind? _kindOf(Object? name) {
    for (final k in SearchKind.values) {
      if (k.name == name) return k;
    }
    return null;
  }

  Future<List<Object?>> _read(String key) async {
    try {
      final text = await _prefs.get(key);
      if (text == null) return [];
      final decoded = jsonDecode(text);
      return decoded is List ? List<Object?>.of(decoded) : [];
    } on Object {
      return [];
    }
  }

  Future<void> _write(String key, Object value) async {
    try {
      await _prefs.set(key, jsonEncode(value));
    } on Object {
      // History is a convenience.
    }
  }

  Future<void> _remove(String key) async {
    try {
      await _prefs.remove(key);
    } on Object {
      // See _write.
    }
  }
}

final recentsStoreProvider = FutureProvider<RecentsStore>((ref) async {
  return RecentsStore(await ref.watch(preferenceStoreProvider.future));
});
