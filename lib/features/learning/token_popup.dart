import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/style/geo_look.dart';
import '../../l10n/l10n.dart';
import '../settings/app_preferences.dart';
import 'streaks.dart';
import 'token_icon.dart';

/// Shows the new token over [child] once on the day it is earned.
class TokenCelebration extends ConsumerStatefulWidget {
  const TokenCelebration({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<TokenCelebration> createState() => _TokenCelebrationState();
}

class _TokenCelebrationState extends ConsumerState<TokenCelebration> {
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(streakProvider, (_, next) {
      final streak = next.asData?.value;
      if (_handled || streak == null || !streak.tokenEarnedToday) return;
      _handled = true;
      _celebrate(streak.tokens);
    }, fireImmediately: true);
  }

  Future<void> _celebrate(int tokens) async {
    final store = AppPreferencesStore(ref.read(databaseProvider));
    final area = ref.read(selectedContinentProvider);
    try {
      final day = dateKey(DateTime.now());
      if (!await store.claimTokenPopup(area, day)) return;
    } catch (e) {
      // Only a greeting: the card in the summary tells the same.
      debugPrint('Token popup: $e');
      return;
    }
    // The summary appears first, so the token has something to land on.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) await showTokenPopup(context, tokens: tokens, earned: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The turning token and one sentence on what it does; [earned] welcomes a
/// new one, otherwise it explains the token.
Future<void> showTokenPopup(
  BuildContext context, {
  required int tokens,
  required bool earned,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: const Color(0xA6101614),
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260),
  transitionBuilder: (_, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(
        begin: .9,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  ),
  pageBuilder: (_, _, _) => _TokenPopup(tokens: tokens, earned: earned),
);

class _TokenPopup extends StatelessWidget {
  const _TokenPopup({required this.tokens, required this.earned});
  final int tokens;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = GeoLook.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: earned ? l10n.newToken : l10n.tokenTitle,
              child: Material(
                color: look.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(look.dialogRadius),
                  side: look.line,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(child: SpinningToken(burst: earned)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            earned ? l10n.newToken : l10n.tokenTitle,
                            textAlign: TextAlign.center,
                            style: text.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              earned
                                  ? l10n.tokenMeaning
                                  : l10n.tokenInfo(tokenEveryDays),
                              textAlign: TextAlign.center,
                              style: text.bodyLarge,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _Slots(tokens),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(earned ? l10n.tokenThanks : l10n.gotIt),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tokens held now and the free places for more.
class _Slots extends StatelessWidget {
  const _Slots(this.tokens);
  final int tokens;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.tokensLabel(tokens, maxTokens),
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        for (var i = 0; i < maxTokens; i++)
          i < tokens
              ? const TokenIcon(size: 28)
              : Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: GeoLook.of(context).fieldBorder,
                      width: 1.5,
                    ),
                  ),
                ),
      ],
    ),
  );
}

/// The token tossed up, then slowly turning: the kuna on one side, its paw on
/// the other. Stands still when the phone asks for less motion.
class SpinningToken extends StatefulWidget {
  const SpinningToken({super.key, this.size = 144, this.burst = false});
  final double size;

  /// Little stars around a new token.
  final bool burst;

  @override
  State<SpinningToken> createState() => _SpinningTokenState();
}

class _SpinningTokenState extends State<SpinningToken>
    with TickerProviderStateMixin {
  late final _toss = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4600),
  );
  bool _started = false, _landed = false;

  @override
  void initState() {
    super.initState();
    _toss
      ..addListener(() {
        if (_landed || _toss.value < _landing) return;
        _landed = true;
        if (widget.burst) HapticFeedback.mediumImpact();
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_still) _turn.repeat();
      });
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still) {
      _turn
        ..stop()
        ..value = 0;
      _toss.value = 1;
    } else if (!_started) {
      _toss.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _toss.dispose();
    _turn.dispose();
    super.dispose();
  }

  static const _landing = .62;

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final height = size * 1.62;
    final front = Image.asset(
      'assets/v2/token_duzy.webp',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
    );
    final back = CustomPaint(size: Size.square(size), painter: _PawPainter());
    return SizedBox(
      height: height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_toss, _turn]),
        builder: (context, _) {
          final toss = _toss.value, turn = _turn.value;
          final rise = (toss / _landing).clamp(0.0, 1.0);
          final lift = math.sin(rise * math.pi) * size * .2;
          final scale = .25 + .75 * Curves.easeOutBack.transform(rise);
          // Three quick turns, then slow ones that linger on the kuna.
          final angle =
              6 * math.pi * Curves.easeOutCubic.transform(toss) +
              2 * math.pi * turn -
              .7 * math.sin(2 * math.pi * turn);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _GlowPainter(
                    turn: turn,
                    strength: rise,
                    radius: size * 1.15,
                    stars: widget.burst ? toss : 0,
                    coin: size / 2,
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -lift),
                child: Transform.scale(
                  scale: scale,
                  child: _Coin(
                    angle: angle,
                    size: size,
                    front: front,
                    back: back,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Golds of the drawn parts, taken from the picture of the token.
abstract final class _Gold {
  static const light = Color(0xFFFBE08A);
  static const middle = Color(0xFFE5AE3A);
  static const deep = Color(0xFFB0741B);
  static const dark = Color(0xFF7C4A0E);
}

/// A thick coin turned by [angle] around its upright axis.
class _Coin extends StatelessWidget {
  const _Coin({
    required this.angle,
    required this.size,
    required this.front,
    required this.back,
  });
  final double angle, size;
  final Widget front, back;

  @override
  Widget build(BuildContext context) {
    final side = math.sin(angle), face = math.cos(angle);
    final half = size * .04 * side;
    // The nearer face hides the farther one; the rim shows between them.
    final near = face >= 0 ? half : -half;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RimPainter(near: near, face: face.abs()),
            ),
          ),
          Positioned.fill(
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.translationValues(near, 0, 0)
                ..scaleByDouble(math.max(face.abs(), .002), 1, 1, 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  face >= 0 ? front : back,
                  // Light glides over the metal as it turns.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment(-1.6 + side * 2.4, -1),
                        end: Alignment(1.0 + side * 2.4, 1),
                        stops: const [.36, .5, .64],
                        colors: const [
                          Color(0x00FFFFFF),
                          Color(0x59FFF6D8),
                          Color(0x00FFFFFF),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter({required this.near, required this.face});

  /// Offset of the nearer face, and how open it is (0 edge-on, 1 full).
  final double near, face;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - .5, c = size.center(Offset.zero);
    Rect oval(double x) => Rect.fromCenter(
      center: c.translate(x, 0),
      width: 2 * r * face,
      height: 2 * r,
    );
    final band = Rect.fromLTRB(
      c.dx - near.abs(),
      c.dy - r,
      c.dx + near.abs(),
      c.dy + r,
    );
    final rim = Path.combine(
      PathOperation.union,
      Path()..addOval(oval(-near)),
      Path()..addRect(band),
    );
    canvas.drawPath(
      Path.combine(PathOperation.union, rim, Path()..addOval(oval(near))),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_Gold.middle, _Gold.light, _Gold.deep, _Gold.dark],
          stops: [0, .3, .75, 1],
        ).createShader(Offset.zero & size),
    );
    // Milled edge.
    final notch = Paint()
      ..color = _Gold.dark.withValues(alpha: .45)
      ..strokeWidth = 1;
    final out = near > 0 ? -1 : 1;
    for (var i = -17; i <= 17; i++) {
      final a = i * math.pi / 36;
      final x = c.dx + out * r * face * math.cos(a), y = c.dy + r * math.sin(a);
      canvas.drawLine(Offset(x + near, y), Offset(x - near, y), notch);
    }
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.near != near || old.face != face;
}

/// Reverse of the token: a raised paw print.
class _PawPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, c = size.center(Offset.zero);
    Paint gold(List<Color> colors) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Offset.zero & size);
    canvas
      ..drawCircle(c, r, gold(const [_Gold.light, _Gold.middle, _Gold.deep]))
      ..drawCircle(c, r * .86, gold(const [_Gold.dark, _Gold.middle]))
      ..drawCircle(c, r * .82, gold(const [_Gold.deep, _Gold.middle]));
    void paw(Offset shift, Paint paint) {
      void pad(double x, double y, double w, double h, double turn) => canvas
        ..save()
        ..translate(c.dx + x * r + shift.dx, c.dy + y * r + shift.dy)
        ..rotate(turn)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: w * r, height: h * r),
          paint,
        )
        ..restore();
      pad(0, .24, .62, .48, 0);
      pad(-.4, -.08, .23, .34, -.5);
      pad(-.15, -.32, .24, .37, -.15);
      pad(.15, -.32, .24, .37, .15);
      pad(.4, -.08, .23, .34, .5);
    }

    paw(Offset(r * .022, r * .028), Paint()..color = _Gold.dark);
    paw(Offset.zero, gold(const [_Gold.light, _Gold.middle]));
  }

  @override
  bool shouldRepaint(_PawPainter old) => false;
}

/// Soft rays behind the token and the stars that fly off a new one.
class _GlowPainter extends CustomPainter {
  const _GlowPainter({
    required this.turn,
    required this.strength,
    required this.radius,
    required this.stars,
    required this.coin,
  });
  final double turn, strength, radius, stars, coin;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    Shader glow(double alpha) => RadialGradient(
      colors: [
        _Gold.middle.withValues(alpha: alpha * strength),
        _Gold.middle.withValues(alpha: 0),
      ],
      stops: const [.35, 1],
    ).createShader(Rect.fromCircle(center: c, radius: radius));
    canvas
      ..drawCircle(c, radius, Paint()..shader = glow(.3))
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(turn * math.pi / 6)
      ..translate(-c.dx, -c.dy);
    final rays = Path();
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      rays.addPolygon([
        c,
        c + Offset(math.cos(a - .11), math.sin(a - .11)) * radius,
        c + Offset(math.cos(a + .11), math.sin(a + .11)) * radius,
      ], true);
    }
    canvas
      ..drawPath(rays, Paint()..shader = glow(.42))
      ..restore();
    final t = ((stars - .4) / .6).clamp(0.0, 1.0);
    if (t == 0 || t == 1) return;
    final paint = Paint()..color = _Gold.middle.withValues(alpha: 1 - t * t);
    for (var i = 0; i < 14; i++) {
      final a = i * 2 * math.pi / 14 + (i.isEven ? .12 : -.1);
      final far =
          coin * (.9 + (i % 3) * .16 + .75 * Curves.easeOut.transform(t));
      final p = c + Offset(math.cos(a), math.sin(a)) * far;
      canvas.drawPath(_star(p, (4.5 + (i % 3) * 2) * (1 - t * .5)), paint);
    }
  }

  static Path _star(Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final p =
          c +
          Offset(math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)) *
              (i.isEven ? r : r * .34);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.turn != turn || old.strength != strength || old.stars != stars;
}
