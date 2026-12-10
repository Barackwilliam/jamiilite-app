import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'login.dart' show LangPill;

/// Zaidi: salio na kutoa pesa, vifurushi, usajili, mwongozo, msaada, lugha, kutoka.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final owner = s.owner ?? {};
    final sub = (owner['subscription'] as Map?) ?? {};
    Widget item(IconData icon, String label, VoidCallback onTap, {Color color = Brand.cyan, Widget? trailing}) => ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: Brand.muted),
      onTap: onTap,
    );
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Text(s.t('Zaidi'), style: headline.copyWith(fontSize: 22)),
        const SizedBox(height: 14),
        Panel(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: Brand.grad, borderRadius: BorderRadius.circular(16)),
                child: Text(
                  '${owner['business_name'] ?? '?'}'.characters.first.toUpperCase(),
                  style: headline.copyWith(fontSize: 22, color: const Color(0xFF2A1702)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${owner['business_name'] ?? ''}', style: headline.copyWith(fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(phoneDisplay(owner['phone'] as String?), style: const TextStyle(color: Brand.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              item(Icons.account_balance_wallet_rounded, s.t('Salio'), () => open(const WalletScreen()), color: Brand.orange),
              item(Icons.inventory_2_rounded, s.t('Vifurushi'), () => open(const PackagesScreen())),
              item(
                Icons.workspace_premium_rounded,
                s.t('Usajili'),
                () => launchUrl(Uri.parse('$apiBase/dashboard/usajili/'), mode: LaunchMode.externalApplication),
                color: sub['state'] == 'expired' ? Brand.red : Brand.green,
                trailing: Text(
                  sub['state'] == 'expired' ? s.t('Usajili umeisha') : '${sub['days_left'] ?? ''} ${s.t('siku zimebaki')}',
                  style: TextStyle(color: sub['state'] == 'expired' ? Brand.red : Brand.muted, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              item(
                Icons.menu_book_rounded,
                s.t('Mwongozo wa kuunganisha (PDF)'),
                () => launchUrl(Uri.parse('${owner['guide_pdf_url'] ?? '$apiBase/mwongozo/'}'), mode: LaunchMode.externalApplication),
              ),
              if ('${owner['whatsapp_number'] ?? ''}'.isNotEmpty)
                item(
                  Icons.chat_rounded,
                  s.t('Msaada kwa WhatsApp'),
                  () => launchUrl(Uri.parse('https://wa.me/${owner['whatsapp_number']}'), mode: LaunchMode.externalApplication),
                  color: Brand.green,
                ),
              item(Icons.public_rounded, s.t('Fungua website'), () => launchUrl(Uri.parse('$apiBase/dashboard/'), mode: LaunchMode.externalApplication)),
              item(
                Icons.translate_rounded,
                s.t('Lugha'),
                () {},
                trailing: LangPill(lang: s.lang, onChanged: s.setLang),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: item(Icons.logout_rounded, s.t('Toka'), () => s.signOut(), color: Brand.red),
        ),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child, this.fab});

  final String title;
  final Widget child;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: fab,
      body: NightBackground(child: child),
    );
  }
}

// --- Salio na kutoa pesa ----------------------------------------------------------------

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;
  Map<String, String> _errors = {};

  Future<void> _withdraw(Session s) async {
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      await s.api.post('wallet/withdraw/', {'amount': int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0, 'phone': _phone.text});
      _amount.clear();
      if (mounted) toast(context, s.t('Ombi limepokelewa'));
      _loader.currentState?.reload();
    } catch (e) {
      setState(() => _errors = e is ApiException && e.fields.isNotEmpty ? e.fields : {'detail': errorText(e)});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (_phone.text.isEmpty) _phone.text = phoneDisplay(s.owner?['phone'] as String?);
    return _Page(
      title: s.t('Salio'),
      child: Loader<Map<String, dynamic>>(
        key: _loader,
        load: () => s.api.get('wallet/'),
        builder: (context, w, reload) => ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Panel(
              highlight: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('Salio'), style: const TextStyle(color: Brand.muted)),
                  moneyText(w['balance'] as num, size: 32, color: Brand.yellow),
                  const SizedBox(height: 4),
                  Text('${s.t('Kiasi cha chini')}: ${tsh(w['min_withdrawal'] as num)}', style: const TextStyle(color: Brand.muted, fontSize: 13)),
                ],
              ),
            ),
            SectionTitle(s.t('Toa pesa')),
            Panel(
              child: Column(
                children: [
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.t('Kiasi (Tsh)'), errorText: _errors['amount'], prefixText: 'Tsh '),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: s.t('Tuma kwenda namba'), errorText: _errors['phone']),
                  ),
                  if (_errors['detail'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(_errors['detail']!, style: const TextStyle(color: Brand.red)),
                    ),
                  const SizedBox(height: 16),
                  PrimaryButton(label: s.t('Omba kutoa pesa'), busy: _busy, icon: Icons.north_east_rounded, onPressed: () => _withdraw(s)),
                ],
              ),
            ),
            if ((w['withdrawals'] as List).isNotEmpty) ...[
              SectionTitle(s.t('Maombi ya kutoa')),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final x in w['withdrawals'] as List)
                      ListTile(
                        title: Text(tsh((x as Map)['amount'] as num), style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${phoneDisplay(x['phone'] as String?)} · ${shortTime(x['created_at'] as String?)}',
                          style: const TextStyle(color: Brand.muted, fontSize: 12.5),
                        ),
                        trailing: Text(
                          '${x['status_label']}',
                          style: TextStyle(color: x['status'] == 'paid' ? Brand.green : (x['status'] == 'rejected' ? Brand.red : Brand.orange)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            SectionTitle(s.t('Rekodi za salio')),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final e in w['ledger'] as List)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${(e as Map)['description'].toString().isEmpty ? e['kind_label'] : e['description']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(shortTime(e['created_at'] as String?), style: const TextStyle(color: Brand.muted, fontSize: 12)),
                      trailing: Text(
                        '${(e['amount'] as num) >= 0 ? '+' : ''}${number(e['amount'] as num)}',
                        style: headline.copyWith(fontSize: 14, color: (e['amount'] as num) >= 0 ? Brand.green : Brand.text),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Vifurushi ---------------------------------------------------------------------------

class PackagesScreen extends StatefulWidget {
  const PackagesScreen({super.key});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

  Future<void> _edit(Session s, [Map? package]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _PackageSheet(s: s, package: package),
    );
    if (saved == true) _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return _Page(
      title: s.t('Vifurushi'),
      fab: FloatingActionButton(
        onPressed: () => _edit(s),
        backgroundColor: Brand.orange,
        foregroundColor: const Color(0xFF2A1702),
        child: const Icon(Icons.add_rounded),
      ),
      child: Loader<Map<String, dynamic>>(
        key: _loader,
        load: () => s.api.get('packages/'),
        builder: (context, data, reload) {
          final items = data['results'] as List;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (items.isEmpty)
                Panel(
                  child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: s.t('Bado hakuna vifurushi'),
                    action: PrimaryButton(
                      label: s.t('Weka vifurushi 4 vya kuanzia'),
                      onPressed: () async {
                        await s.api.post('packages/', {'starter': true});
                        reload();
                      },
                    ),
                  ),
                ),
              for (final p in items) ...[
                Panel(
                  onTap: () => _edit(s, p),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${(p as Map)['name']}', style: headline.copyWith(fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(
                              [
                                '${p['duration_label']}',
                                if ('${p['rate_limit']}'.isNotEmpty) '${p['rate_limit']}',
                                '${p['sold_30_days'] ?? 0} ${s.t('mauzo siku 30')}',
                              ].join(' · '),
                              style: const TextStyle(color: Brand.muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          moneyText(p['price'] as num, size: 16, color: p['is_active'] == true ? Brand.yellow : Brand.muted),
                          Text(
                            p['is_active'] == true ? s.t('Kinauzwa') : s.t('Kimesimamishwa'),
                            style: TextStyle(fontSize: 12, color: p['is_active'] == true ? Brand.green : Brand.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PackageSheet extends StatefulWidget {
  const _PackageSheet({required this.s, this.package});

  final Session s;
  final Map? package;

  @override
  State<_PackageSheet> createState() => _PackageSheetState();
}

class _PackageSheetState extends State<_PackageSheet> {
  static const _units = [(1, 'Dakika'), (60, 'Saa'), (1440, 'Siku'), (10080, 'Wiki'), (43200, 'Mwezi')];
  static const _speeds = [('', 'Bila kikomo'), ('512k/1M', '1 Mbps'), ('1M/2M', '2 Mbps'), ('1M/3M', '3 Mbps'), ('2M/5M', '5 Mbps'), ('3M/10M', '10 Mbps')];
  late final _name = TextEditingController(text: '${widget.package?['name'] ?? ''}');
  late final _price = TextEditingController(text: widget.package == null ? '' : '${widget.package!['price']}');
  late final _value = TextEditingController();
  int _unit = 60;
  String _speed = '';
  int _phones = 1;
  bool _active = true;
  bool _busy = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final p = widget.package;
    if (p != null) {
      final minutes = p['duration_minutes'] as int;
      for (final (unit, _) in _units.reversed) {
        if (minutes % unit == 0) {
          _unit = unit;
          _value.text = '${minutes ~/ unit}';
          break;
        }
      }
      _speed = '${p['rate_limit'] ?? ''}';
      _phones = (p['shared_users'] as int?) ?? 1;
      _active = p['is_active'] == true;
    } else {
      _value.text = '1';
    }
  }

  Future<void> _save() async {
    final s = widget.s;
    final body = {
      'name': _name.text,
      'price': int.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      'duration_minutes': (int.tryParse(_value.text) ?? 0) * _unit,
      'rate_limit': _speed,
      'shared_users': _phones,
      'is_active': _active,
    };
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      if (widget.package == null) {
        await s.api.post('packages/', body);
      } else {
        await s.api.patch('packages/${widget.package!['id']}/', body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _errors = e is ApiException && e.fields.isNotEmpty ? e.fields : {'detail': errorText(e)});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    Widget chip(String label, bool on, VoidCallback tap) => ChoiceChip(
      label: Text(label),
      selected: on,
      onSelected: (_) => tap(),
      selectedColor: Brand.orange.withValues(alpha: .2),
      labelStyle: TextStyle(color: on ? Brand.orange : Brand.text, fontWeight: FontWeight.w600),
      side: BorderSide(color: on ? Brand.orange : Brand.line),
      showCheckmark: false,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.package == null ? s.t('Ongeza kifurushi') : '${widget.package!['name']}', style: headline.copyWith(fontSize: 20)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: s.t('Jina la kifurushi'), hintText: 'Siku 1', errorText: _errors['name']),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('Bei (Tsh)'), errorText: _errors['price']),
            ),
            const SizedBox(height: 14),
            Text(s.t('Muda'), style: const TextStyle(color: Brand.muted)),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _value,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(errorText: _errors['duration_value']),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Wrap(spacing: 6, runSpacing: 6, children: [for (final (u, l) in _units) chip(s.t(l), _unit == u, () => setState(() => _unit = u))]),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(s.t('Kasi'), style: const TextStyle(color: Brand.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final (v, l) in _speeds) chip(s.t(l), _speed == v, () => setState(() => _speed = v))]),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(s.t('Simu kwa vocha'), style: const TextStyle(color: Brand.muted)),
                ),
                IconButton(onPressed: _phones > 1 ? () => setState(() => _phones--) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text('$_phones', style: headline.copyWith(fontSize: 18)),
                IconButton(onPressed: _phones < 10 ? () => setState(() => _phones++) : null, icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _active,
              activeThumbColor: Brand.orange,
              onChanged: (v) => setState(() => _active = v),
              title: Text(s.t('Kinauzwa')),
            ),
            if (_errors['detail'] != null) Text(_errors['detail']!, style: const TextStyle(color: Brand.red)),
            const SizedBox(height: 12),
            PrimaryButton(label: s.t('Hifadhi'), busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
