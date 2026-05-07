import 'package:flutter/material.dart';

import '../../../theme/ns_tokens.dart';

class FoodsEmptyState extends StatelessWidget {
  const FoodsEmptyState({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final hasTitleStyle = subtitle != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: hasTitleStyle
                ? TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 22,
                    fontVariations: const [
                      FontVariation('opsz', 96),
                      FontVariation('wght', 500),
                    ],
                    color: ns.fg2,
                    height: 1.25,
                  )
                : TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 14,
                    fontVariations: const [FontVariation('wght', 400)],
                    color: ns.fg3,
                    height: 1.4,
                  ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'InterTight',
                fontSize: 14,
                fontVariations: const [FontVariation('wght', 400)],
                color: ns.fg3,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
