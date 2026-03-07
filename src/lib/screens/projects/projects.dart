import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class Projects extends StatelessWidget {
  Projects({super.key, required this.isMobile});

  final bool isMobile;
  final Uri webSiteRepoURL =
      Uri.parse("https://github.com/minoaxl/minoaxl.github.io");

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 15.0),
            child: Text(
              "Projects",
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(color: Colors.black),
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          RichText(
              text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium,
                  children: [
                const TextSpan(
                    text:
                        "For starters this website, that I coded from scratch using Flutter"
                        ". Source code, can be found "),
                TextSpan(
                    text: "here",
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(decoration: TextDecoration.underline),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _launchUrl(webSiteRepoURL)),
                const TextSpan(
                    text:
                        ".\nHope you like the Moroccan Zellige design in the background."
                        " It can be disabled by toggling the button in the top right corner.\n")
              ])),
          const SizedBox(height: 20),
          TumbleweedAnimation(isMobile: isMobile),
          const SizedBox(
            height: 40,
          )
        ],
      ),
    );
  }

  Future<void> _launchUrl(Uri url) async {
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }
}

class TumbleweedAnimation extends StatefulWidget {
  final bool isMobile;
  final double defaultDurationSeconds;
  final double fastDurationSeconds;

  const TumbleweedAnimation({
    super.key,
    required this.isMobile,
    this.defaultDurationSeconds = 5.0,
    this.fastDurationSeconds = 3.0,
  });

  @override
  State<TumbleweedAnimation> createState() => _TumbleweedAnimationState();
}

class _TumbleweedAnimationState extends State<TumbleweedAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _bounceAnimation;
  Timer? _timer;

  late double _durationSeconds;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _durationSeconds = widget.defaultDurationSeconds;
    _controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: (_durationSeconds * 1000).toInt()));

    _setupAnimations();
    _startAnimation();

    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _startAnimation();
      }
    });
  }

  void _setupAnimations() {
    _positionAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    // Fade in over 0.5s (12.5% of 4.0s default), hold for 2.7s (67.5%), fade out over 0.8s (20%)
    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 12.5),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 67.5),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20.0),
    ]).animate(_controller);
    _rotationAnimation =
        Tween<double>(begin: 0.0, end: 4 * math.pi).animate(_controller);

    // 4 bounces -> 8 halves of a bounce
    List<TweenSequenceItem<double>> bounceSequence = [];
    for (int i = 0; i < 4; i++) {
      bounceSequence.add(TweenSequenceItem(
          tween: Tween<double>(begin: 0.0, end: 15.0)
              .chain(CurveTween(curve: Curves.easeOutQuad)),
          weight: 12.5));
      bounceSequence.add(TweenSequenceItem(
          tween: Tween<double>(begin: 15.0, end: 0.0)
              .chain(CurveTween(curve: Curves.easeInQuad)),
          weight: 12.5));
    }
    _bounceAnimation =
        TweenSequence<double>(bounceSequence).animate(_controller);
  }

  void _startAnimation() {
    if (!mounted) return;
    _durationSeconds = widget.defaultDurationSeconds;
    _controller.duration =
        Duration(milliseconds: (_durationSeconds * 1000).toInt());
    _controller.forward(from: 0.0);
    _isHovered = false;
  }

  void _speedUp() {
    if (!_isHovered && mounted) {
      _isHovered = true;
      double currentProgress = _controller.value;
      _durationSeconds = widget.fastDurationSeconds;
      _controller.duration =
          Duration(milliseconds: (_durationSeconds * 1000).toInt());
      _controller.forward(from: currentProgress);
    }
  }

  void _slowDown() {
    if (_isHovered && mounted) {
      _isHovered = false;
      double currentProgress = _controller.value;
      _durationSeconds = widget.defaultDurationSeconds;
      _controller.duration =
          Duration(milliseconds: (_durationSeconds * 1000).toInt());
      _controller.forward(from: currentProgress);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;

        return SizedBox(
          height: 80,
          width: maxWidth,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              if (!_controller.isAnimating && _controller.isCompleted) {
                return const SizedBox.shrink();
              }
              final currentLeft = _positionAnimation.value *
                  (maxWidth - 70.0).clamp(0.0, double.infinity);
              return Stack(
                children: [
                  Positioned(
                    left: currentLeft,
                    top: -_bounceAnimation.value + 15.0,
                    child: Opacity(
                      opacity: _opacityAnimation.value,
                      child: widget.isMobile
                          ? Listener(
                              onPointerDown: (_) => _speedUp(),
                              onPointerUp: (_) => _slowDown(),
                              onPointerCancel: (_) => _slowDown(),
                              child: Container(
                                color: Colors.transparent,
                                padding: const EdgeInsets.all(20),
                                child: Transform.rotate(
                                  angle: _rotationAnimation.value,
                                  child: Image.asset(
                                    'assets/tumbleweed_128x128.png',
                                    width: 40,
                                    height: 40,
                                  ),
                                ),
                              ),
                            )
                          : MouseRegion(
                              onEnter: (_) => _speedUp(),
                              onExit: (_) => _slowDown(),
                              child: GestureDetector(
                                onTapDown: (_) => _speedUp(),
                                onTapUp: (_) => _slowDown(),
                                onTapCancel: () => _slowDown(),
                                child: Container(
                                  color: Colors.transparent,
                                  padding: const EdgeInsets.all(20),
                                  child: Transform.rotate(
                                    angle: _rotationAnimation.value,
                                    child: Image.asset(
                                      'assets/tumbleweed_128x128.png',
                                      width: 40,
                                      height: 40,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
