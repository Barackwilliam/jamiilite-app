import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'events.dart';
import 'format.dart';
import 'session.dart';

enum NoteKind { sale, routerUp, routerDown, info }

/// Arifa moja ndani ya app (inaonekana kama bango, kisha inabaki kwenye kituo cha arifa).
class AppNote {
  AppNote(this.kind, this.title, this.body, this.when, {this.amount, this.read = false});

  final NoteKind kind;
  final String title;
  final String body;
  final DateTime when;
  final num? amount;
  bool read;

  Map<String, dynamic> toJson() => {'k': kind.index, 't': title, 'b': body, 'w': when.toIso8601String(), 'a': amount, 'r': read};

  static AppNote fromJson(Map<String, dynamic> j) => AppNote(
    NoteKind.values[j['k'] as int],
    '${j['t']}',
    '${j['b']}',
    DateTime.tryParse('${j['w']}') ?? DateTime.now(),
    amount: j['a'] as num?,
    read: j['r'] == true,
  );
}

/// Taarifa za moja kwa moja: inauliza mfumo kila sekunde 20 app ikiwa mbele, na inatoa arifa
/// kwa mauzo mapya na routers zinazozimika au kurudi hewani.
class LiveFeed extends ChangeNotifier {
  LiveFeed(this.session, {this.interval = const Duration(seconds: 20), this.seedForShowcase = false});

  final Session session;
  final Duration interval;
  final bool seedForShowcase;

  final List<AppNote> notes = [];
  Map<String, dynamic>? overview;
  List routers = const [];
  DateTime? lastSync;
  DateTime? offlineSince;
  int version = 0;

  /// Inaitwa kila arifa mpya inapotokea (shell inaonyesha bango).
  void Function(AppNote note)? onNote;

  Timer? _timer;
  bool _busy = false;
  bool _primed = false;
  final Set<String> _seenSales = {};
  final Map<int, bool> _online = {};

  int get unread => notes.where((n) => !n.read).length;
  String get _key => 'notes:${session.owner?['id'] ?? session.owner?['phone'] ?? 'me'}';

  Future<void> start() async {
    await _restore();
    await refresh();
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => refresh());
  }

  /// Mmiliki ametoka: acha kuuliza na sahau hali ya akaunti iliyopita.
  void stop() {
    pause();
    _primed = false;
    _seenSales.clear();
    _online.clear();
    notes.clear();
    overview = null;
    routers = const [];
    offlineSince = null;
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
  }

  void resume() {
    if (_timer != null) return;
    refresh();
    _timer = Timer.periodic(interval, (_) => refresh());
  }

  Future<void> refresh() async {
    if (_busy || !session.signedIn) return;
    _busy = true;
    try {
      final r = await Future.wait([session.api.get('overview/'), session.api.get('routers/')]);
      overview = r[0];
      routers = r[1]['results'] as List;
      _detect();
      lastSync = DateTime.now();
      offlineSince = null;
      version++;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await session.signOut(remote: false);
      } else if (e.network) {
        offlineSince ??= DateTime.now();
        notifyListeners();
      }
    } catch (_) {
      // Kosa la muda mfupi: tutajaribu tena baada ya sekunde 20.
    } finally {
      _busy = false;
    }
  }

  void _detect() {
    final s = session;
    final sales = (overview?['recent_sales'] as List? ?? const []).cast<Map>();
    final fresh = <AppNote>[];
    final wasPrimed = _primed;
    for (final sale in sales.reversed) {
      final id = '${sale['id']}';
      if (_seenSales.add(id) && (_primed || seedForShowcase)) {
        fresh.add(
          AppNote(
            NoteKind.sale,
            '${s.t('Mauzo mapya')} · ${tsh(sale['amount'] as num)}',
            '${sale['package']} · ${maskPhone(sale['phone'] as String?)} · ${sale['router']}',
            parseWhen(sale['paid_at'] as String?) ?? DateTime.now(),
            amount: sale['amount'] as num,
          ),
        );
      }
    }
    for (final r in routers.cast<Map>()) {
      final id = r['id'] as int;
      final on = r['is_online'] == true;
      final before = _online[id];
      _online[id] = on;
      if (!_primed || before == null || before == on) continue;
      fresh.add(
        on
            ? AppNote(NoteKind.routerUp, '${r['name']} ${s.t('imerudi hewani')}', '${r['clients_online']} ${s.t('wateja wameunganishwa')}', DateTime.now())
            : AppNote(NoteKind.routerDown, '${r['name']} ${s.t('imezimika')}', s.t('Haijawasiliana na mfumo. Angalia umeme na internet.'), DateTime.now()),
      );
    }
    _primed = true;
    if (fresh.isEmpty) return;
    notes.insertAll(0, fresh.reversed);
    if (notes.length > 60) notes.removeRange(60, notes.length);
    _save();
    // Arifa za mwanzo (kujaza orodha) hazitoi bango; ni zile mpya tu.
    if (!wasPrimed) return;
    for (final n in fresh) {
      onNote?.call(n);
    }
  }

  void markAllRead() {
    for (final n in notes) {
      n.read = true;
    }
    _save();
    notifyListeners();
  }

  void clear() {
    notes.clear();
    _save();
    notifyListeners();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      notes
        ..clear()
        ..addAll((jsonDecode(raw) as List).map((j) => AppNote.fromJson((j as Map).cast<String, dynamic>())));
    } catch (_) {
      notes.clear();
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode([for (final n in notes) n.toJson()]));
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class LiveScope extends InheritedNotifier<LiveFeed> {
  const LiveScope({super.key, required LiveFeed feed, required super.child}) : super(notifier: feed);

  static LiveFeed of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LiveScope>()!.notifier!;

  static LiveFeed? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LiveScope>()?.notifier;
}
