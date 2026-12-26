import 'package:material_ui/material_ui.dart';

/// Tekst u jednom retku. Kad je predug, uz [sliding] polako klizi do kraja i
/// natrag, tako da se pročita cijeli.
class SlidingText extends StatelessWidget {
  const SlidingText(
    this.text, {
    super.key,
    required this.sliding,
    this.style,
    this.textAlign,
  });

  final String text;
  final bool sliding;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final size = painter.size;
      painter.dispose();

      final hidden = size.width - constraints.maxWidth;
      if (hidden <= 0 || !sliding || MediaQuery.disableAnimationsOf(context)) {
        return Text(
          text,
          style: style,
          textAlign: textAlign,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
      return SizedBox(
        width: constraints.maxWidth,
        height: size.height,
        child: _Slide(
          key: ValueKey((text, hidden)),
          distance: hidden,
          child: Text(text, style: style, maxLines: 1, softWrap: false),
        ),
      );
    },
  );
}

class _Slide extends StatefulWidget {
  const _Slide({super.key, required this.distance, required this.child});

  final double distance;
  final Widget child;

  @override
  State<_Slide> createState() => _SlideState();
}

class _SlideState extends State<_Slide> with SingleTickerProviderStateMixin {
  static const _pixelsPerSecond = 30;
  static const _pauseMs = 2000.0;

  late final double _slideMs =
      widget.distance / _pixelsPerSecond * Duration.millisecondsPerSecond;
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (2 * (_slideMs + _pauseMs)).round()),
  )..repeat();
  late final Animation<double> _offset = TweenSequence([
    TweenSequenceItem(tween: ConstantTween<double>(0), weight: _pauseMs),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0, end: -widget.distance),
      weight: _slideMs,
    ),
    TweenSequenceItem(
      tween: ConstantTween<double>(-widget.distance),
      weight: _pauseMs,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: -widget.distance, end: 0),
      weight: _slideMs,
    ),
  ]).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedBuilder(
      animation: _offset,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_offset.value, 0), child: child),
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        maxWidth: double.infinity,
        child: widget.child,
      ),
    ),
  );
}
