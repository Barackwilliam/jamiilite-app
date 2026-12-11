import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../events.dart' show maskPhone;
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Salio na kutoa pesa. Kutoa kunathibitishwa kwa password (simu ikiibiwa, token peke yake haitoshi).
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  Map<String, String> _errors = {};

  int get _value => int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _start(Session s, Map w) async {
    final balance = (w['balance'] as num?) ?? 0;
    final min = (w['min_withdrawal'] as num?) ?? 0;
    final errors = <String, String>{};
    if (_value <= 0) {
      errors['amount'] = s.t('Andika kiasi unachotaka kutoa.');
    } else if (_value < min) {
      errors['amount'] = '${s.t('Kiasi cha chini ni')} ${tsh(min)}.';
    } else if (_value > balance) {
      errors['amount'] = '${s.t('Salio lako ni')} ${tsh(balance)} ${s.t('tu')}.';
    }
    if (_phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 9) errors['phone'] = s.t('Andika namba sahihi ya simu.');
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    final done = await showGlassSheet<bool>(
      context,
      title: s.t('Thibitisha kutoa pesa'),
      subtitle: s.t('Andika password yako kuthibitisha ni wewe.'),
      builder: (ctx) => _ConfirmWithdraw(s: s, amount: _value, phone: _phone.text),
    );
    if (done == true && mounted) {
      _amount.clear();
      HapticFeedback.mediumImpact();
      showNotice(context, NoticeKind.success, s.t('Ombi limepokelewa'), message: s.t('Pesa zitatumwa kwenye namba yako baada ya kuthibitishwa.'));
      _loader.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (_phone.text.isEmpty) _phone.text = phoneDisplay(s.owner?['phone'] as String?);
    return SubPage(
      title: s.t('Salio'),
      subtitle: s.t('Pesa kutoka mauzo yako'),
      child: Loader<Map<String, dynamic>>(
        key: _loader,
        load: () => s.api.get('wallet/'),
        builder: (context, w, reload) {
          final balance = (w['balance'] as num?) ?? 0;
          final withdrawals = (w['withdrawals'] as List? ?? const []).cast<Map>();
          final ledger = (w['ledger'] as List? ?? const []).cast<Map>();
          return RefreshIndicator(
            color: Brand.orange,
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                _BalanceHero(balance: balance, min: (w['min_withdrawal'] as num?) ?? 0, s: s),
                Label(s.t('Toa pesa')),
                Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppField(
                        controller: _amount,
                        label: s.t('Kiasi'),
                        prefix: 'Tsh',
                        hint: '0',
                        big: true,
                        keyboard: TextInputType.number,
                        error: _errors['amount'],
                        onChanged: (_) => setState(() => _errors.remove('amount')),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final v in [5000, 10000, 50000])
                            if (v <= balance) ChoicePill(label: number(v), selected: _value == v, onTap: () => setState(() => _amount.text = '$v')),
                          if (balance > 0)
                            ChoicePill(label: s.t('Yote'), selected: _value == balance, onTap: () => setState(() => _amount.text = '${balance.toInt()}')),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AppField(
                        controller: _phone,
                        label: s.t('Tuma kwenda namba'),
                        icon: Icons.phone_iphone_rounded,
                        keyboard: TextInputType.phone,
                        error: _errors['phone'],
                      ),
                      const SizedBox(height: 18),
                      GoldButton(label: s.t('Toa pesa'), leading: Icons.north_east_rounded, onTap: balance > 0 ? () => _start(s, w) : null),
                      if (balance <= 0) ...[
                        const SizedBox(height: 10),
                        Text(
                          s.t('Salio likiongezeka kutoka mauzo, utaweza kutoa hapa.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: soft, fontSize: 12.5),
                        ),
                      ],
                    ],
                  ),
                ),
                if (withdrawals.isNotEmpty) ...[
                  Label(s.t('Maombi ya kutoa')),
                  Glass(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(children: [for (final x in withdrawals) _WithdrawalRow(x: x)]),
                  ),
                ],
                Label(s.t('Rekodi za salio')),
                if (ledger.isEmpty)
                  EmptyHero(icon: Icons.receipt_long_rounded, title: s.t('Bado hakuna rekodi'), text: s.t('Kila mauzo na kila pesa unayotoa itaonekana hapa.'))
                else
                  Glass(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(children: [for (final e in ledger) _LedgerRow(e: e)]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.balance, required this.min, required this.s});

  final num balance;
  final num min;
  final Session s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B4FD6), Color(0xFF0B2A86), Color(0xFF061B5C)]),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
        boxShadow: [BoxShadow(color: const Color(0xFF1E6BFF).withValues(alpha: .4), blurRadius: 40, spreadRadius: -14, offset: const Offset(0, 20))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -70,
            top: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Brand.yellow.withValues(alpha: .35), Brand.yellow.withValues(alpha: 0)]),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(s.t('Salio unaloweza kutoa'), style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 13.5)),
                  const Spacer(),
                  const BrandLogo(size: 34, glow: false),
                ],
              ),
              const SizedBox(height: 10),
              CountUp(
                value: balance,
                prefix: 'Tsh ',
                style: headline.copyWith(fontSize: 36, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 15, color: Colors.white.withValues(alpha: .6)),
                  const SizedBox(width: 6),
                  Text('${s.t('Kiasi cha chini')}: ${tsh(min)}', style: TextStyle(color: Colors.white.withValues(alpha: .65), fontSize: 12.5)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

(Color, String) withdrawalStatus(String status) => switch (status) {
  'paid' => (Brand.green, 'paid'),
  'rejected' => (const Color(0xFFFF6B6B), 'rejected'),
  _ => (Brand.yellow, 'pending'),
};

class _WithdrawalRow extends StatelessWidget {
  const _WithdrawalRow({required this.x});

  final Map x;

  @override
  Widget build(BuildContext context) {
    final (color, _) = withdrawalStatus('${x['status']}');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          IconTile(icon: Icons.north_east_rounded, color: color, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tsh(x['amount'] as num), style: headline.copyWith(fontSize: 15.5, color: Colors.white)),
                const SizedBox(height: 2),
                Text('${phoneDisplay(x['phone'] as String?)} · ${shortTime(x['created_at'] as String?)}', style: const TextStyle(color: soft, fontSize: 12.5)),
              ],
            ),
          ),
          StatusChip(label: '${x['status_label']}', color: color),
        ],
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.e});

  final Map e;

  @override
  Widget build(BuildContext context) {
    final amount = (e['amount'] as num?) ?? 0;
    final plus = amount >= 0;
    final raw = '${e['description']}'.isEmpty ? '${e['kind_label']}' : '${e['description']}';
    // Namba za wateja zinafichwa nusu hata kwenye rekodi.
    final text = raw.replaceAllMapped(RegExp(r'\b255\d{9}\b'), (m) => maskPhone(m.group(0)));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: (plus ? Brand.green : Colors.white).withValues(alpha: .1)),
            child: Icon(plus ? Icons.south_west_rounded : Icons.north_east_rounded, size: 17, color: plus ? Brand.green : soft),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                ),
                Text(shortTime(e['created_at'] as String?), style: const TextStyle(color: soft, fontSize: 12)),
              ],
            ),
          ),
          Text('${plus ? '+' : ''}${number(amount)}', style: headline.copyWith(fontSize: 14.5, color: plus ? Brand.green : Colors.white)),
        ],
      ),
    );
  }
}

class _ConfirmWithdraw extends StatefulWidget {
  const _ConfirmWithdraw({required this.s, required this.amount, required this.phone});

  final Session s;
  final int amount;
  final String phone;

  @override
  State<_ConfirmWithdraw> createState() => _ConfirmWithdrawState();
}

class _ConfirmWithdrawState extends State<_ConfirmWithdraw> {
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;
  String? _general;

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
      _general = null;
    });
    try {
      await widget.s.api.post('wallet/withdraw/', {'amount': widget.amount, 'phone': widget.phone, 'password': _password.text});
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      final fields = e is ApiException ? e.fields : const <String, String>{};
      setState(() {
        if (fields['password'] != null) {
          _error = fields['password'];
        } else {
          _general = fields.isNotEmpty ? fields.values.first : errorText(e);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25), borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              const IconTile(icon: Icons.north_east_rounded, color: Brand.yellow, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tsh(widget.amount), style: headline.copyWith(fontSize: 22, color: Colors.white)),
                    Text('${s.t('kwenda')} ${widget.phone}', style: const TextStyle(color: soft, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppField(
          controller: _password,
          label: s.t('Password'),
          icon: Icons.lock_outline_rounded,
          obscure: _hide,
          autofocus: true,
          error: _error,
          onSubmitted: (_) => _send(),
          trailing: IconButton(
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: soft, size: 21),
            onPressed: () => setState(() => _hide = !_hide),
          ),
        ),
        if (_general != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _general!)],
        const SizedBox(height: 20),
        GoldButton(label: s.t('Thibitisha'), leading: Icons.verified_user_rounded, busy: _busy, onTap: _send),
        const SizedBox(height: 10),
        GhostButton(label: s.t('Ghairi'), onTap: () => Navigator.of(context).pop(false)),
      ],
    );
  }
}
