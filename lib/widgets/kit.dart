import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'ui.dart';

/// Vipande vya UI ya premium vinavyotumika kila ukurasa, ili app yote iwe na muonekano mmoja.
/// Maandishi juu ya kitufe kikuu (kidonge), na maandishi hafifu.
Color get ink => Brand.onPill;
Color get soft => Brand.muted;

/// Kichwa cha kichupo: jina kubwa, maelezo mafupi, na kitufe upande wa kulia.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: headline.copyWith(fontSize: 30, color: Brand.text, height: 1.1)),
                if (subtitle != null) ...[const SizedBox(height: 5), Text(subtitle!, style: TextStyle(color: soft, fontSize: 14))],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Ukurasa wa ndani (unaofunguliwa juu ya vichupo): kitufe cha kurudi cha kioo na kichwa kikubwa.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, this.subtitle, required this.child, this.action});

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GlassIcon(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  ?action,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TabHeader(title: title, subtitle: subtitle),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Kitufe cha duara cha kioo (kurudi, arifa, kuongeza).
class GlassIcon extends StatelessWidget {
  const GlassIcon({super.key, required this.icon, required this.onTap, this.badge = 0, this.color, this.size = 46});

  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Brand.card,
              border: Border.all(color: Brand.line),
              boxShadow: Brand.shadow,
            ),
            child: Icon(icon, color: color ?? Brand.text, size: size * .46),
          ),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Brand.red,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Brand.bg, width: 2),
                ),
                child: Text(
                  badge > 9 ? '9+' : '$badge',
                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sehemu ya kuandika: kioo, na mpaka wa dhahabu unaowaka ukiigusa. Kosa linaonekana chini yake.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.hint,
    this.keyboard,
    this.autofill,
    this.action,
    this.obscure = false,
    this.onSubmitted,
    this.onChanged,
    this.trailing,
    this.prefix,
    this.error,
    this.autofocus = false,
    this.big = false,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final TextInputType? keyboard;
  final String? autofill;
  final TextInputAction? action;
  final bool obscure;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;
  final String? prefix;
  final String? error;
  final bool autofocus;
  final bool big;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    final bad = widget.error != null;
    final accent = bad ? Brand.red : Brand.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            widget.label,
            style: TextStyle(color: bad ? accent : (on ? Brand.text : Brand.text2), fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: widget.big ? 68 : 58,
          decoration: BoxDecoration(
            color: on ? Brand.card : Brand.well,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: (on || bad) ? accent : Brand.line, width: on ? 1.5 : 1),
            boxShadow: on ? [BoxShadow(color: accent.withValues(alpha: .18), blurRadius: 18, spreadRadius: -4)] : null,
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              if (widget.icon != null) ...[Icon(widget.icon, size: 21, color: on ? Brand.accent : Brand.muted), const SizedBox(width: 12)],
              if (widget.prefix != null) ...[
                Text(
                  widget.prefix!,
                  style: TextStyle(color: Brand.muted, fontSize: widget.big ? 22 : 16.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboard,
                  textInputAction: widget.action,
                  autofillHints: widget.autofill == null ? null : [widget.autofill!],
                  onSubmitted: widget.onSubmitted,
                  onChanged: widget.onChanged,
                  cursorColor: Brand.accent,
                  style: widget.big ? headline.copyWith(fontSize: 24, color: Brand.text) : TextStyle(fontSize: 16.5, color: Brand.text, letterSpacing: .3),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: TextStyle(color: Brand.muted.withValues(alpha: .7)),
                  ),
                ),
              ),
              if (widget.trailing != null) widget.trailing! else const SizedBox(width: 16),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: bad
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline_rounded, size: 15, color: accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(widget.error!, style: TextStyle(color: accent, fontSize: 12.5, height: 1.3)),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Kitufe kikuu: kidonge cheupe gizani (cheusi mwangani), kinabonyea kikiguswa.
class GoldButton extends StatefulWidget {
  const GoldButton({super.key, required this.label, required this.onTap, this.busy = false, this.icon = Icons.arrow_forward_rounded, this.leading});

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final IconData? icon;
  final IconData? leading;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.busy;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: widget.onTap == null ? .4 : 1,
        child: AnimatedScale(
          scale: _down ? .97 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: 58,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              color: Brand.pill,
              boxShadow: [
                BoxShadow(
                  color: (Brand.dark ? Brand.accent : const Color(0xFF0B0F17)).withValues(alpha: Brand.dark ? .22 : .25),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                  spreadRadius: -12,
                ),
              ],
            ),
            child: widget.busy
                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: ink))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.leading != null) ...[Icon(widget.leading, color: ink, size: 20), const SizedBox(width: 10)],
                      Flexible(
                        child: Text(
                          widget.label,
                          overflow: TextOverflow.ellipsis,
                          style: headline.copyWith(fontSize: 16.5, color: ink, fontWeight: FontWeight.w600, letterSpacing: -.1),
                        ),
                      ),
                      if (widget.icon != null && widget.leading == null) ...[const SizedBox(width: 10), Icon(widget.icon, color: ink, size: 20)],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Kitufe cha pili: kidonge chenye mpaka mwembamba.
class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.icon, this.color, this.height = 54});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.text;
    return Material(
      color: Brand.card,
      shape: StadiumBorder(side: BorderSide(color: color == null ? Brand.line : c.withValues(alpha: .35))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 19, color: c), const SizedBox(width: 9)],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: c),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kidonge cha kuchagua (kifurushi, idadi, kasi).
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.selected, required this.onTap, this.sub});

  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? Brand.pill : Brand.card,
          border: Border.all(color: selected ? Brand.pill : Brand.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: selected ? Brand.onPill : Brand.text),
            ),
            if (sub != null) Text(sub!, style: TextStyle(fontSize: 11.5, color: selected ? Brand.onPill.withValues(alpha: .7) : soft)),
          ],
        ),
      ),
    );
  }
}

/// Swichi ya vipande (mfano Leo / Siku 7 / Siku 30).
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.index, required this.onChanged});

  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Brand.line),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(color: Brand.pill, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(i);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: i == index ? Brand.onPill : soft, fontFamily: 'Inter'),
                            child: Text(items[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Ikoni ndani ya mraba wa rangi laini.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.color, this.size = 44});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.cyan;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: Brand.dark ? .14 : .11),
        borderRadius: BorderRadius.circular(size * .34),
      ),
      child: Icon(icon, color: c, size: size * .5),
    );
  }
}

/// Kidonge kidogo cha hali (Online, Inasubiri, Imelipwa).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.dot = true});

  final String label;
  final Color color;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: Brand.dark ? .13 : .1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Hali tupu yenye pete laini kuzunguka ikoni, na hatua moja ya wazi.
class EmptyHero extends StatelessWidget {
  const EmptyHero({super.key, required this.icon, required this.title, this.text, this.action, this.color});

  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.accent;
    return Glass(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
      child: Column(
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.withValues(alpha: .14), style: BorderStyle.solid),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: .12)),
              child: Icon(icon, color: c, size: 32),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: headline.copyWith(fontSize: 20, color: Brand.text),
          ),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: soft, fontSize: 14, height: 1.45),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 22), action!],
        ],
      ),
    );
  }
}

/// Kichwa kidogo cha sehemu ndani ya ukurasa.
class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: TextStyle(color: Brand.muted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.4),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Karatasi ya chini (fomu, uthibitisho).
Future<T?> showGlassSheet<T>(BuildContext context, {required String title, String? subtitle, required Widget Function(BuildContext) builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: Brand.dark ? .65 : .35),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .9),
            decoration: BoxDecoration(
              color: Brand.card.withValues(alpha: .97),
              border: Border(top: BorderSide(color: Brand.line)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(color: Brand.fg.withValues(alpha: .18), borderRadius: BorderRadius.circular(9)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(title, style: headline.copyWith(fontSize: 23, color: Brand.text)),
                    if (subtitle != null) ...[const SizedBox(height: 6), Text(subtitle, style: TextStyle(color: soft, fontSize: 14, height: 1.4))],
                    const SizedBox(height: 20),
                    builder(ctx),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Uthibitisho wa wazi kabla ya hatua nzito. Inarudisha true mtumiaji akikubali.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  required String cancel,
  IconData icon = Icons.help_outline_rounded,
  bool danger = false,
}) async {
  final ok = await showGlassSheet<bool>(
    context,
    title: title,
    subtitle: message,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (danger)
          GhostButton(label: confirm, icon: icon, color: Brand.red, onTap: () => Navigator.pop(ctx, true))
        else
          GoldButton(label: confirm, leading: icon, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        GhostButton(label: cancel, onTap: () => Navigator.pop(ctx, false)),
      ],
    ),
  );
  return ok == true;
}

/// Mstari wa kipimo ndogo (mfano vocha zilizotumika kati ya zote).
class ThinProgress extends StatelessWidget {
  const ThinProgress({super.key, required this.value, this.color});

  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.accent;
    return Container(
      height: 6,
      decoration: BoxDecoration(color: Brand.fg.withValues(alpha: .07), borderRadius: BorderRadius.circular(9)),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(9)),
          ),
        ),
      ),
    );
  }
}

/// Kundi la mistari ya menu ndani ya kadi moja (mipangilio, akaunti, msaada).
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) Divider(height: 1, indent: 70, endIndent: 16, color: Brand.line), children[i]],
        ],
      ),
    );
  }
}

/// Mstari mmoja wa menu: ikoni, kichwa, maelezo mafupi na mshale (au kitu cha upande wa kulia).
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.color, required this.title, this.subtitle, this.trailing, this.onTap, this.badge = 0});

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            IconTile(icon: icon, color: color, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Brand.text),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: soft, fontSize: 12.5, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(left: 8, right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(99)),
                child: Text(
                  '$badge',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: soft) : const SizedBox()),
          ],
        ),
      ),
    );
  }
}
