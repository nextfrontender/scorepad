import 'package:flutter/material.dart';

import '../club_theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    required this.progress,
    required this.status,
    this.error,
    this.onRetry,
  });

  final double progress;
  final String status;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClubColors.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/fearless_falcons_splash.jpg',
            key: const ValueKey('startup-splash-artwork'),
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                stops: [0.58, 1],
                colors: [Colors.transparent, Color(0xE600321F)],
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: progress.clamp(0, 1).toDouble(),
                        ),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                        builder: (context, animatedProgress, child) {
                          final animatedPercent =
                              (animatedProgress * 100).round();
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      error == null
                                          ? status
                                          : 'Could not start the app',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (error == null)
                                    Text(
                                      '$animatedPercent%',
                                      key: const ValueKey(
                                        'startup-progress-percent',
                                      ),
                                      style: const TextStyle(
                                        color: Color(0xFF8BE34F),
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  key: const ValueKey('startup-progress-bar'),
                                  value:
                                      error == null ? animatedProgress : null,
                                  minHeight: 8,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.22),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    Color(0xFF70D33F),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: onRetry,
                          child: const Text('Try again'),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        'Version 1.0.0  ·  Developed by AR-Rony',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
