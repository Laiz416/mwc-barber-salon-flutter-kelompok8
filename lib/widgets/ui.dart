import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const primary = Color(0xFF1F3E2C);
const deep = Color(0xFF152C1F);
const ink = Color(0xFF182721);
const lime = Color(0xFFB0EF6C);
const limeLight = Color(0xFFBDF583);
const soft = Color(0xFFFCFDFB);
const border = Color(0xFFD4DED3);
const muted = Color(0xFF64796B);
const warning = Color(0xFF98630C);
const danger = Color(0xFFB83232);
const bg = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
  colors: [Color(0xFFE8EFE5), Color(0xFFE8EFE5), Color(0xFFF7F6E8)]);
const greenGradient = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [primary, deep]);
const accentGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [limeLight, Color(0xFF9EE64D)]);

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 38});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .23),
    child: Image.asset('assets/images/logo.png', width: size, height: size, fit: BoxFit.cover),
  );
}

class Avatar extends StatelessWidget {
  final String photo;
  final double size;
  final bool highlighted;
  const Avatar(this.photo, {super.key, this.size = 38, this.highlighted = false});
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: const Color(0xFFD8E4D8),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, color: const Color(0xFF5A7464), size: size * .62),
    );
    return Container(
      width: size, height: size, padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(shape: BoxShape.circle, color: highlighted ? lime : border),
      child: ClipOval(
        child: photo.startsWith('https://')
            ? Image.network(
                photo,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (_, child, frame, wasSync) => wasSync || frame != null ? child : fallback,
                errorBuilder: (_, __, ___) => fallback,
              )
            : photo == 'person'
                ? fallback
                : Image.asset('assets/images/$photo.png', fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}

class MasterPhoto extends StatelessWidget {
  final String photo;
  final double size;
  const MasterPhoto(this.photo,{super.key,this.size=44});
  @override Widget build(BuildContext context){
    final fallback=Container(color:soft,child:const Icon(Icons.image_outlined,color:primary));
    return SizedBox(width:size,height:size,child:ClipRRect(borderRadius:BorderRadius.circular(10),
      child:photo.startsWith('https://')?Image.network(photo,fit:BoxFit.cover,gaplessPlayback:true,
        frameBuilder:(_,child,frame,wasSync)=>wasSync||frame!=null?child:fallback,errorBuilder:(_,__,___)=>fallback):
      ['salon','barbershop'].contains(photo)?Image.asset('assets/images/$photo.jpg',fit:BoxFit.cover,gaplessPlayback:true,errorBuilder:(_,__,___)=>fallback):fallback));
  }
}
class ScreenBackground extends StatelessWidget {
  final Widget child;
  const ScreenBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(decoration: const BoxDecoration(gradient: bg), child: child);
}

class Header extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool back;
  const Header(this.title, {super.key, this.subtitle, this.trailing, this.back = false});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: greenGradient, borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
    child: SafeArea(bottom: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 19),
      child: Row(children: [
        if (back) ...[
          CircleAction(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.maybePop(context), size: 34),
          const SizedBox(width: 10),
          const Icon(Icons.content_cut_rounded, color: Colors.white, size: 18),
        ] else const BrandLogo(),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white), maxLines: 2),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 11, color: Color(0xFFBDD0C2))),
        ])),
        if (trailing != null) ...[const SizedBox(width: 7), trailing!],
      ]),
    )),
  );
}

class TapScale extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double scale;
  const TapScale({super.key, required this.child, this.enabled = true, this.scale = .96});
  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _pressed = false;
  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: widget.enabled && _pressed ? widget.scale : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

// Fade in halaman baru di atas halaman lama yang tetap solid agar header hijau tidak bocor putih.
Widget tabTransition(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation.status == AnimationStatus.reverse ? const AlwaysStoppedAnimation<double>(1) : animation,
  child: child,
);

class SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const SmoothPageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: const Offset(-.22, 0)).animate(exit),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(enter),
        child: child,
      ),
    );
  }
}

class ExitGuard extends StatefulWidget {
  final bool enabled;
  final bool Function()? onBack;
  final Widget child;
  const ExitGuard({super.key, this.enabled = true, this.onBack, required this.child});
  @override
  State<ExitGuard> createState() => _ExitGuardState();
}

class _ExitGuardState extends State<ExitGuard> {
  bool _asking = false;
  DateTime? _lastBack;
  OverlayEntry? _toast;
  Timer? _toastTimer;

  void _clearToast() {
    _toastTimer?.cancel();
    _toastTimer = null;
    _toast?.remove();
    _toast = null;
  }

  void _showCenterToast(String text) {
    _clearToast();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            builder: (_, t, child) => Opacity(opacity: t, child: Transform.scale(scale: .94 + .06 * t, child: child)),
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: deep.withOpacity(.94),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: lime.withOpacity(.6), width: 1.2),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(.28), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.info_outline_rounded, color: lime, size: 19),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    _toast = entry;
    overlay.insert(entry);
    _toastTimer = Timer(const Duration(milliseconds: 2500), () {
      _clearToast();
      _lastBack = null;
    });
  }

  @override
  void dispose() {
    _clearToast();
    super.dispose();
  }

  Future<void> _handleBack() async {
    if (_asking || !mounted) return;
    if (widget.onBack != null && widget.onBack!()) {
      _clearToast();
      _lastBack = null;
      return;
    }
    final now = DateTime.now();
    if (_lastBack == null || now.difference(_lastBack!) > const Duration(milliseconds: 2500)) {
      _lastBack = now;
      _showCenterToast('Tekan back kembali untuk keluar aplikasi');
      return;
    }
    _clearToast();
    _lastBack = null;
    _asking = true;
    try {
      final leave = await confirmDialog(
        context,
        'Keluar dari aplikasi?',
        'Yakin ingin keluar dari aplikasi MWC BARBER?',
        confirmLabel: 'Keluar',
        icon: Icons.exit_to_app_rounded,
      );
      if (leave && mounted) await SystemNavigator.pop();
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.enabled,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && widget.enabled) _handleBack();
    },
    child: widget.child,
  );
}

class CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool dot;
  const CircleAction({super.key, required this.icon, required this.onTap, this.size = 34, this.dot = false});
  @override
  Widget build(BuildContext context) => TapScale(
    scale: .92,
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap, customBorder: const CircleBorder(),
        child: Container(width: size, height: size, decoration: BoxDecoration(
          color: Colors.white.withOpacity(.14), shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
          child: Stack(alignment: Alignment.center, children: [
            Icon(icon, color: Colors.white, size: 20),
            if (dot) const Positioned(top: 3, right: 3, child: CircleAvatar(radius: 4, backgroundColor: lime)),
          ]),
        ),
      ),
    ),
  );
}

class Surface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool dark;
  final Color? color;
  final Color? outline;
  const Surface({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.dark = false, this.color, this.outline});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOut,
    padding: padding, decoration: BoxDecoration(
      color: dark ? null : color ?? soft, gradient: dark ? greenGradient : null,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: outline ?? (dark ? primary : border), width: 1.5),
      boxShadow: [BoxShadow(color: primary.withOpacity(.07), offset: const Offset(0, 2), blurRadius: 1)],
    ),
    child: child,
  );
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool secondary;
  final double height;
  const PrimaryButton(this.text, {super.key, required this.onTap, this.icon, this.secondary = false, this.height = 48});
  @override
  Widget build(BuildContext context) => TapScale(
    enabled: onTap != null,
    child: Material(
      color: Colors.transparent, borderRadius: BorderRadius.circular(14),
      child: Ink(
        decoration: BoxDecoration(gradient: onTap == null || secondary ? null : accentGradient,
          color: onTap == null ? const Color(0xFFDCE4DB) : secondary ? const Color(0xFFEAF0EA) : null, borderRadius: BorderRadius.circular(14)),
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Container(
          constraints: BoxConstraints(minHeight: height),
          child: Center(heightFactor: 1, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: onTap == null ? muted : deep, fontSize: 14))),
              if (icon != null) ...[const SizedBox(width: 5), Icon(icon, color: deep, size: 16)],
            ]),
          )),
        )),
      ),
    ),
  );
}

class PillActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const PillActionButton({super.key, required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return TapScale(
      enabled: enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: enabled ? 1 : .52,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          child: Ink(
            decoration: BoxDecoration(
              color: enabled ? Colors.white : const Color(0xFFE7EDE6),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: enabled ? primary : border, width: 1.3),
              boxShadow: enabled ? [BoxShadow(color: primary.withOpacity(.08), offset: const Offset(0, 2), blurRadius: 4)] : null,
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(100),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 16, color: enabled ? primary : muted),
                  const SizedBox(width: 6),
                  Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: enabled ? primary : muted)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 16, color: enabled ? primary : muted),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink))),
    if (trailing != null) trailing!,
  ]);
}

class Pill extends StatelessWidget {
  final String text;
  final Color foreground, background;
  const Pill(this.text, {super.key, this.foreground = primary, this.background = const Color(0xFFE5F1E6)});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(100)),
    child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 10)),
  );
}
Widget statusPill(String status) {
  switch (status) {
    case 'Dipesan': return const Pill('DIPESAN', foreground: warning, background: Color(0xFFFFEFD6));
    case 'Dikonfirmasi': return const Pill('DIKONFIRMASI', foreground: Color(0xFF24633F), background: Color(0xFFE0F5E4));
    case 'Batal': return const Pill('BATAL', foreground: danger, background: Color(0xFFFCE6E6));
    default: return const Pill('SELESAI');
  }
}

class ChoiceChipUI extends StatelessWidget {
  final String text;
  final bool selected, enabled;
  final VoidCallback? onTap;
  final Color? selectedColor;
  const ChoiceChipUI(this.text, {super.key, required this.selected, this.enabled = true, this.onTap, this.selectedColor});
  @override
  Widget build(BuildContext context) => TapScale(
    enabled: enabled && onTap != null,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: enabled ? 1 : .46,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(100),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? selectedColor ?? deep : Colors.white.withOpacity(.95),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: selected ? (selectedColor ?? primary) : border),
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected && selectedColor == null ? Colors.white : ink,
              ),
              child: Text(text, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      ),
    ),
  );
}

class BottomMenu extends StatelessWidget {
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onTap;
  const BottomMenu({super.key, required this.labels, required this.icons, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * index / (count - 1));
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 6, 16, 9),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1C3627),
          borderRadius: BorderRadius.circular(100),
          boxShadow: [BoxShadow(color: deep.withOpacity(.18), offset: const Offset(0, 4), blurRadius: 10)],
        ),
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 48,
          child: Stack(children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(alignX, 0),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: accentGradient, borderRadius: BorderRadius.circular(100)),
                  ),
                ),
              ),
            ),
            Row(children: List.generate(count, (i) {
              final active = i == index;
              final fg = active ? deep : const Color(0xFFC1D6C6);
              return Expanded(
                child: TapScale(
                  scale: .94,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onTap(i),
                      borderRadius: BorderRadius.circular(100),
                      splashColor: lime.withOpacity(.22),
                      highlightColor: lime.withOpacity(.10),
                      child: SizedBox(
                        height: 48,
                        child: AnimatedScale(
                          scale: active ? 1.04 : 0.96,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            TweenAnimationBuilder<Color?>(
                              tween: ColorTween(end: fg),
                              duration: const Duration(milliseconds: 200),
                              builder: (_, c, __) => Icon(icons[i], color: c ?? fg, size: 20),
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: fg),
                              child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            })),
          ]),
        ),
      ),
    );
  }
}

class ActionFooter extends StatelessWidget {
  final Widget child;
  const ActionFooter({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: soft, borderRadius: BorderRadius.vertical(top: Radius.circular(18)), border: Border(top: BorderSide(color: border))),
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: SafeArea(top: false, child: child),
  );
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final double size;
  final Color iconColor;
  const IconTile(this.icon, {super.key, this.colors = const [Color(0xFF6DA98B), deep], this.size = 31, this.iconColor = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size, decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
      borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white.withOpacity(.45))),
    child: Icon(icon, size: size * .65, color: iconColor),
  );
}

// Satu gaya dialog untuk pemberitahuan, akses terbatas dan detail baca saja.
void infoDialog(BuildContext context, {
  required String title,
  required Widget content,
  Widget? badge,
  String button = 'Tutup',
}) {
  showDialog<void>(
  context: context,
  builder: (dialogContext) => Dialog(
    backgroundColor: soft,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, color: ink, fontWeight: FontWeight.w700)),
          if (badge != null) ...[const SizedBox(height: 8), Center(child: badge)],
          const SizedBox(height: 16),
          content,
          const SizedBox(height: 24),
          PrimaryButton(button, onTap: () => Navigator.pop(dialogContext)),
        ]),
      ),
    ),
  ),
  );
}

// Dialog konfirmasi menggunakan identitas visual yang sama dengan infoDialog.
Future<bool> confirmDialog(BuildContext context, String title, String description, {
  String confirmLabel = 'Konfirmasi',
  IconData icon = Icons.help_outline_rounded,
}) async => await showDialog<bool>(
  context: context,
  builder: (ctx) => Dialog(
    backgroundColor: soft,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(
            width: 56, height: 56,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: greenGradient),
            child: Icon(icon, color: lime, size: 29),
          )),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center,
            style: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(description, textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.45)),
          const SizedBox(height: 20),
          PrimaryButton(confirmLabel, onTap: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 8),
          PrimaryButton('Batal', secondary: true, onTap: () => Navigator.pop(ctx, false)),
        ]),
      ),
    ),
  ),
) ?? false;

Widget emptyState(String message, {IconData icon = Icons.event_busy_rounded}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
  child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: muted, size: 24), const SizedBox(height: 8),
    Text(message, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 13)),
  ]),
);

void accountMenu(BuildContext context, String name, VoidCallback logout) {
  showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(
    child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 16),
      PrimaryButton('Keluar', onTap: () async {
        final yes = await confirmDialog(context, 'Keluar dari akun?', 'Sesi akun akan diakhiri.', confirmLabel: 'Keluar', icon: Icons.logout_rounded);
        if (yes == true && context.mounted) { Navigator.pop(context); logout(); }
      }),
    ])),
  ));
}

class DetailLine extends StatelessWidget {
  final String label, value;
  const DetailLine(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(flex: 5, child: Text(label, style: const TextStyle(color: muted, fontSize: 13))),
    const SizedBox(width: 8),
    Expanded(flex: 6, child: Text(value, textAlign: TextAlign.end, style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w700))),
  ]));
}

class SelectableCard extends StatelessWidget {
  final bool selected, enabled;
  final VoidCallback onTap;
  final Widget child;
  const SelectableCard({super.key, required this.selected, this.enabled = true, required this.onTap, required this.child});
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected, enabled: enabled, button: true,
    child: TapScale(
      enabled: enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: enabled ? 1 : .55,
        child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(18),
          child: InkWell(onTap: enabled ? onTap : null, borderRadius: BorderRadius.circular(18),
            child: Surface(dark: selected, outline: selected ? lime : null,
              padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    ),
  );
}
