import 'package:looper_player/core/services/storage/local_json_store.dart';

/// Decides when the "Support Looper" sheet opens by itself.
///
/// First open after install, then every [defaultDays] days. A tap on
/// "Star on GitHub" stretches the wait to [starDays], a tap on Ko-fi to
/// [kofiDays]; "No, thanks" (or swiping it away) keeps [defaultDays].
/// Kept in LocalJsonStore rather than AppSettings so it never ends up in
/// settings backups.
class SupportPrompt {
  SupportPrompt._();

  static const int defaultDays = 3;
  static const int starDays = 5;
  static const int kofiDays = 7;
  static const String _storeKey = 'support_sheet';

  // UTC calendar day, so a DST shift can't make a 3-day gap read as 2.
  static DateTime _today() {
    final n = DateTime.now();
    return DateTime.utc(n.year, n.month, n.day);
  }

  static Future<Map<String, dynamic>> _read() async {
    final raw = await LocalJsonStore.read(_storeKey);
    return raw is Map<String, dynamic> ? raw : <String, dynamic>{};
  }

  /// Whether the sheet should open by itself now.
  static Future<bool> isDue() async {
    final data = await _read();
    final last = DateTime.tryParse(data['lastShown'] as String? ?? '');
    if (last == null) return true;
    final wait = data['intervalDays'] as int? ?? defaultDays;
    return _today().difference(last).inDays >= wait;
  }

  /// Call whenever the sheet opens: restarts the wait at [defaultDays].
  static Future<void> markShown() async {
    final data = await _read();
    data['lastShown'] = _today().toIso8601String();
    data['intervalDays'] = defaultDays;
    await LocalJsonStore.write(_storeKey, data);
  }

  /// Stretches this showing's wait to [days]; the longest tap wins.
  static Future<void> extendTo(int days) async {
    final data = await _read();
    final current = data['intervalDays'] as int? ?? defaultDays;
    if (days <= current) return;
    data['intervalDays'] = days;
    await LocalJsonStore.write(_storeKey, data);
  }
}
