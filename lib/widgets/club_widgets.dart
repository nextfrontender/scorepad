import 'package:flutter/material.dart';

import '../club_theme.dart';

class ClubMark extends StatelessWidget {
  const ClubMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ClubColors.ink,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: ClubColors.gold.withValues(alpha: 0.5)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.shield_outlined,
            color: ClubColors.gold,
            size: size * 0.76,
          ),
          Text(
            'F',
            style: TextStyle(
              color: ClubColors.surface,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class ClubTeamLogo extends StatelessWidget {
  const ClubTeamLogo({
    super.key,
    required this.name,
    this.logoUrl = '',
    this.size = 40,
  });

  final String name;
  final String logoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = logoUrl.trim();
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ClubColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: ClubColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: url.isEmpty
          ? Text(
              initials.isEmpty ? '?' : initials,
              style: TextStyle(
                color: ClubColors.ink,
                fontSize: size * 0.32,
                fontWeight: FontWeight.w900,
              ),
            )
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  initials.isEmpty ? '?' : initials,
                  style: TextStyle(
                    color: ClubColors.ink,
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
    );
  }
}

class ClubPageHeading extends StatelessWidget {
  const ClubPageHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: ClubColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

class ClubSectionHeading extends StatelessWidget {
  const ClubSectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
            ),
          ),
        ),
        if (actionLabel != null)
          if (onAction == null)
            Text(
              actionLabel!,
              style: const TextStyle(
                color: ClubColors.goldDark,
                fontSize: 9,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w800,
              ),
            )
          else
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: ClubColors.goldDark,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(actionLabel!),
            ),
      ],
    );
  }
}

class ClubSurfaceCard extends StatelessWidget {
  const ClubSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: ClubColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ClubColors.line),
        boxShadow: [
          BoxShadow(
            color: ClubColors.ink.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}

class FormChip extends StatelessWidget {
  const FormChip({super.key, required this.result});

  final String result;

  @override
  Widget build(BuildContext context) {
    final won = result == 'W';
    final color = won ? ClubColors.green : ClubColors.red;
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        result,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
