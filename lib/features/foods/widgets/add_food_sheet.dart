import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../theme/ns_tokens.dart';

class AddFoodSheet extends StatelessWidget {
  const AddFoodSheet({
    super.key,
    required this.onScan,
    required this.onManual,
    this.scanEnabled = false,
  });

  final VoidCallback onScan;
  final VoidCallback onManual;
  final bool scanEnabled;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onManual,
    VoidCallback? onScan,
    bool scanEnabled = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x661C2A22), // 0.4 alpha of moss-tinted ink
      builder: (sheetContext) => AddFoodSheet(
        onScan: onScan ?? () {},
        onManual: onManual,
        scanEnabled: scanEnabled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: ns.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: ns.isDark ? const [] : null,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ns.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Add a food',
              style: TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 22,
                fontVariations: const [
                  FontVariation('opsz', 96),
                  FontVariation('wght', 500),
                ],
                color: ns.fg1,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 14),
            _SheetRow(
              iconBg: ns.accentSoft,
              iconColor: ns.accentHover,
              icon: PhosphorIconsRegular.camera,
              title: 'Scan a label',
              subtitle: 'Point the camera at a nutrition facts panel.',
              disabled: !scanEnabled,
              onTap: scanEnabled ? onScan : null,
            ),
            const SizedBox(height: 10),
            _SheetRow(
              iconBg: ns.brandSoft,
              iconColor: ns.brand,
              icon: PhosphorIconsRegular.pencilSimple,
              title: 'Enter manually',
              subtitle: 'Type the values yourself.',
              onTap: onManual,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.iconBg,
    required this.iconColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.disabled = false,
  });

  final Color iconBg;
  final Color iconColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: ns.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ns.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 15,
                    fontVariations: const [FontVariation('wght', 600)],
                    color: ns.fg1,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 13,
                    fontVariations: const [FontVariation('wght', 400)],
                    color: ns.fg3,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            PhosphorIconsRegular.caretRight,
            size: 18,
            color: ns.fg3,
          ),
        ],
      ),
    );

    if (disabled) {
      return Opacity(opacity: 0.4, child: IgnorePointer(child: content));
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      ),
    );
  }
}
