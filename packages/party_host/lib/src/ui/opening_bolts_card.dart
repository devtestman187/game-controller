import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../night/opening_plan.dart';
import '../text/opening_text.dart';
import 'opening_cards.dart';

/// Beat 4's body for [OpeningScreen.boltsBeat]: [OpeningBoltsCard].
Widget openingBoltsCard(BuildContext context, OpeningPlan plan, {required bool phone}) =>
    OpeningBoltsCard(plan: plan, phone: phone);

/// A bolt: the look's focus yellow in an ink outline, [size] frame px tall.
class OpeningBolt extends StatelessWidget {
  const OpeningBolt({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return SizedBox(
      width: size + 6,
      height: size + 6,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.bolt_rounded, size: size + 6, color: look.colors.ink),
          Icon(Icons.bolt_rounded, size: size, color: look.colors.focus),
        ],
      ),
    );
  }
}

/// Beat 4 (opening1a, "How Bolts work"): a cream panel with how a game pays on the left, what Bolts buy on the right,
/// and the "Game 1" banner under it when game 1 is known. Every word comes from [OpeningText] and every number from
/// the [plan], so a change to the rules or the pay shows here without a change to this file. A Kids night says the
/// same words: the plan's Kids flag changes nothing in beat 4.
class OpeningBoltsCard extends StatelessWidget {
  const OpeningBoltsCard({super.key, required this.plan, required this.phone});

  final OpeningPlan plan;

  /// Whether the host is a phone: a shorter banner, so the panel keeps its room above Skip.
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final name = plan.gameName;
    return Column(
      children: [
        Expanded(
          child: KeyedSubtree(
            key: const Key('openingBoltsPanel'),
            child: OpeningPaper(
              padding: const EdgeInsets.all(ToySizes.space16),
              child: Row(
                children: [
                  Expanded(flex: 3, child: _PayColumn(plan: plan)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: ToySizes.space16),
                    child: SizedBox(width: 2, child: ColoredBox(color: look.colors.ink.withValues(alpha: 0.18))),
                  ),
                  Expanded(flex: 2, child: _PriceColumn(plan: plan)),
                ],
              ),
            ),
          ),
        ),
        if (name != null) ...[
          const SizedBox(height: ToySizes.space12),
          Container(
            key: const Key('openingBoltsBanner'),
            height: phone ? 52 : 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: look.colors.focus,
              borderRadius: BorderRadius.circular(ToySizes.cardCorner),
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: Text(
              OpeningText.gameOne(name),
              style: (phone ? look.type.button : look.type.title).copyWith(color: look.colors.ink),
              maxLines: 1,
            ),
          ),
        ],
      ],
    );
  }
}

/// The left side: what every game pays, the pay boxes of the plan's [OpeningPay], and the last game's multiplier.
class _PayColumn extends StatelessWidget {
  const _PayColumn({required this.plan});

  final OpeningPlan plan;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final head = look.type.button.copyWith(color: look.colors.ink, height: 1.15);
    final body = look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.2);
    final label = ToyType.frameSmall.copyWith(color: look.colors.ink.withValues(alpha: 0.7), height: 1.2);
    final team = plan.pay == OpeningPay.team;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(OpeningText.everyGamePays, style: head),
        if (!plan.solo) Text(OpeningText.winEarnMore, style: body),
        const SizedBox(height: ToySizes.space8),
        if (team) ...[
          Text(OpeningText.shapeRacePays, style: label),
          const SizedBox(height: ToySizes.space4),
          Row(
            children: [
              Expanded(
                child: _PayBox(
                  key: const Key('openingPayWinning'),
                  label: OpeningText.winningTeam,
                  amount: OpeningText.paysEach(plan.winnerBolts!),
                  fill: look.colors.focus,
                ),
              ),
              const SizedBox(width: ToySizes.space12),
              Expanded(
                child: _PayBox(
                  key: const Key('openingPayOther'),
                  label: OpeningText.otherTeam,
                  amount: OpeningText.paysEach(plan.loserBolts!),
                  fill: Colors.white,
                ),
              ),
            ],
          ),
        ] else if (plan.pay == OpeningPay.solo)
          _SoloBox(bolts: plan.soloBolts!),
        if (plan.pay != OpeningPay.none) const SizedBox(height: ToySizes.space8),
        _LastGamePill(multiplier: plan.lastGameMultiplier),
      ],
    );
  }
}

/// One team's box: its name over a bolt and its pay.
class _PayBox extends StatelessWidget {
  const _PayBox({super.key, required this.label, required this.amount, required this.fill});

  final String label;
  final String amount;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space8, vertical: ToySizes.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const OpeningBolt(size: 26),
                const SizedBox(width: ToySizes.space4),
                Text(amount, style: look.type.button.copyWith(color: look.colors.ink, height: 1.1)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The solo box: "Shape Race pays" and the bolts of first place, in one white box.
class _SoloBox extends StatelessWidget {
  const _SoloBox({required this.bolts});

  final int bolts;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('openingPaySolo'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                OpeningText.shapeRacePays,
                style: look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800),
              ),
            ),
            const OpeningBolt(size: 26),
            const SizedBox(width: ToySizes.space4),
            Text(OpeningText.soloPays(bolts), style: look.type.button.copyWith(color: look.colors.ink)),
          ],
        ),
      ),
    );
  }
}

/// The red pill: "The last game pays x2".
class _LastGamePill extends StatelessWidget {
  const _LastGamePill({required this.multiplier});

  final int multiplier;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.colors.bad,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space12, vertical: ToySizes.space4),
        child: Row(
          children: [
            const OpeningBolt(size: 24),
            Expanded(
              child: Text(
                OpeningText.lastGamePays(multiplier),
                textAlign: TextAlign.center,
                style: look.type.body.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 30),
          ],
        ),
      ),
    );
  }
}

/// The right side: what Bolts do, as bolts equal one tile, and the price.
class _PriceColumn extends StatelessWidget {
  const _PriceColumn({required this.plan});

  final OpeningPlan plan;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final head = look.type.button.copyWith(color: look.colors.ink, height: 1.15);
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Text(OpeningText.boltsBuild, textAlign: TextAlign.center, style: head),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              key: const Key('openingPriceBolts'),
              mainAxisSize: MainAxisSize.min,
              children: [for (var i = 0; i < plan.price; i++) const OpeningBolt(size: 44)],
            ),
            const SizedBox(width: ToySizes.space8),
            Text('=', style: look.type.title.copyWith(color: look.colors.ink)),
            const SizedBox(width: ToySizes.space8),
            CustomPaint(
              size: const Size(76, 48),
              painter: _TilePainter(ink: look.colors.ink, gold: look.colors.focus),
            ),
          ],
        ),
        Text(OpeningText.boltsATile(plan.price), textAlign: TextAlign.center, style: head),
      ],
    );
  }
}

/// One road tile seen from the side the map draws it: a cream top with a gold dot and two darker edges.
class _TilePainter extends CustomPainter {
  const _TilePainter({required this.ink, required this.gold});

  final Color ink;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final face = size.height * 0.6;
    final edge = size.height * 0.28;
    Path quad(Offset a, Offset b, Offset c, Offset d) => Path()..addPolygon([a, b, c, d], true);
    final top = quad(Offset(w / 2, 0), Offset(w, face / 2), Offset(w / 2, face), Offset(0, face / 2));
    final left = quad(Offset(0, face / 2), Offset(w / 2, face), Offset(w / 2, face + edge), Offset(0, face / 2 + edge));
    final right = quad(
      Offset(w / 2, face),
      Offset(w, face / 2),
      Offset(w, face / 2 + edge),
      Offset(w / 2, face + edge),
    );
    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    for (final (path, color) in [
      (left, const Color(0xFFB9A877)),
      (right, const Color(0xFFCDBD8B)),
      (top, const Color(0xFFFFEFC9)),
    ]) {
      canvas.drawPath(path, fill..color = color);
      canvas.drawPath(path, line);
    }
    final dot = Rect.fromCenter(center: Offset(w / 2, face / 2), width: w * 0.26, height: face * 0.3);
    canvas.drawOval(dot, fill..color = gold);
    canvas.drawOval(dot, line..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_TilePainter old) => old.ink != ink || old.gold != gold;
}
