/// Per-screen view state that survives a restart: the last smart view, sort,
/// grouping, density and scroll offset (03 section 5: "remember last smart
/// view, filters, scroll").
///
/// Stored in `device_preferences` through [PreferenceStore] (per install,
/// excluded from backups, never replicated). Keys are `view.<screen>.<field>`.
///
/// Writes are debounced per key: a scroll position changes 60 times a second
/// and must cost one write. [flush] writes what is pending now; the provider
/// flushes when its scope is disposed. A failed write is dropped silently
/// (the state is a convenience, never worth an error toast) and reported to
/// [onError].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/data_providers.dart';

/// What a screen remembers. Null fields were never saved (or were cleared).
class ViewState {
  const ViewState({
    this.smartView,
    this.sort,
    this.groupBy,
    this.density,
    this.scrollOffset,
  });

  final SmartView? smartView;
  final TaskSort? sort;
  final TaskGroupBy? groupBy;
  final TfDensity? density;
  final double? scrollOffset;
}

class ViewStateStore {
  ViewStateStore(
    this._prefs, {
    this.debounce = const Duration(milliseconds: 400),
    void Function(Object error, StackTrace stack)? onError,
  }) : _onError = onError;

  final PreferenceStore _prefs;

  /// How long a value must stay unchanged before it is written.
  final Duration debounce;
  final void Function(Object error, StackTrace stack)? _onError;

  final Map<String, String?> _pending = {};
  final Map<String, Timer> _timers = {};
  bool _disposed = false;

  static String keyOf(String screen, String field) => 'view.$screen.$field';

  // ─── Typed accessors ────────────────────────────────────────────────────

  Future<ViewState> load(String screen) async {
    final view = await _read(screen, 'smartView');
    final sort = await _read(screen, 'sort');
    final group = await _read(screen, 'groupBy');
    final density = await _read(screen, 'density');
    final scroll = await _read(screen, 'scroll');
    return ViewState(
      smartView: _byName(SmartView.values, view),
      sort: _parseSort(sort),
      groupBy: _byName(TaskGroupBy.values, group),
      density: _byName(TfDensity.values, density),
      scrollOffset: _parseOffset(scroll),
    );
  }

  void setSmartView(String screen, SmartView? value) =>
      _write(screen, 'smartView', value?.name);

  void setSort(String screen, TaskSort? value) => _write(
        screen,
        'sort',
        value == null
            ? null
            : '${value.field.name}:${value.descending ? 'desc' : 'asc'}',
      );

  void setGroupBy(String screen, TaskGroupBy? value) =>
      _write(screen, 'groupBy', value?.name);

  void setDensity(String screen, TfDensity? value) =>
      _write(screen, 'density', value?.name);

  /// Negative, NaN and infinite offsets are ignored (a list in overscroll).
  void setScrollOffset(String screen, double? value) {
    if (value != null && (value.isNaN || value.isInfinite || value < 0)) return;
    _write(screen, 'scroll', value?.toStringAsFixed(1));
  }

  /// A screen-specific string field (for example which groups are collapsed).
  Future<String?> readField(String screen, String field) =>
      _read(screen, field);

  /// Saves [value] (null clears it) as [field] of [screen]. Same debounce and
  /// failure behaviour as the typed setters.
  void writeField(String screen, String field, String? value) =>
      _write(screen, field, value);

  /// Forgets everything saved for [screen].
  void clear(String screen) {
    for (final field in const [
      'smartView',
      'sort',
      'groupBy',
      'density',
      'scroll',
    ]) {
      _write(screen, field, null);
    }
  }

  // ─── Writes ─────────────────────────────────────────────────────────────

  void _write(String screen, String field, String? value) {
    if (_disposed) return;
    final key = keyOf(screen, field);
    _pending[key] = value;
    _timers[key]?.cancel();
    _timers[key] = Timer(debounce, () => unawaited(_flushKey(key)));
  }

  Future<void> _flushKey(String key) async {
    _timers.remove(key)?.cancel();
    if (!_pending.containsKey(key)) return;
    final value = _pending.remove(key);
    try {
      if (value == null) {
        await _prefs.remove(key);
      } else {
        await _prefs.set(key, value);
      }
    } catch (error, stack) {
      _onError?.call(error, stack);
    }
  }

  /// Writes everything pending now.
  Future<void> flush() =>
      Future.wait([for (final key in _pending.keys.toList()) _flushKey(key)]);

  /// Flushes and stops accepting writes.
  Future<void> dispose() async {
    final done = flush();
    _disposed = true;
    await done;
  }

  // ─── Reads ──────────────────────────────────────────────────────────────

  Future<String?> _read(String screen, String field) async {
    final key = keyOf(screen, field);
    // A write still waiting its turn is the truth.
    if (_pending.containsKey(key)) return _pending[key];
    try {
      return await _prefs.get(key);
    } catch (error, stack) {
      _onError?.call(error, stack);
      return null;
    }
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    if (name == null) return null;
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null; // a value from a newer or older version: use the default
  }

  static TaskSort? _parseSort(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final field = _byName(TaskSortField.values, parts[0]);
    if (field == null || (parts[1] != 'asc' && parts[1] != 'desc')) return null;
    return TaskSort(field, descending: parts[1] == 'desc');
  }

  static double? _parseOffset(String? raw) {
    final value = raw == null ? null : double.tryParse(raw);
    return value == null || value.isNaN || value.isInfinite || value < 0
        ? null
        : value;
  }
}

/// The store, once the database is up. Flushes pending writes when the scope
/// goes away.
final viewStateStoreProvider = FutureProvider<ViewStateStore>((ref) async {
  final prefs = await ref.watch(preferenceStoreProvider.future);
  final store = ViewStateStore(prefs);
  ref.onDispose(() => unawaited(store.dispose()));
  return store;
});
