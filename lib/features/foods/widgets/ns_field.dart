import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../theme/ns_tokens.dart';

class NSField extends StatelessWidget {
  const NSField({
    super.key,
    this.label,
    this.placeholder,
    this.unit,
    this.icon,
    this.error,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.numeric = false,
    this.textInputAction,
    this.autofocus = false,
  });

  final String? label;
  final String? placeholder;
  final String? unit;
  final IconData? icon;
  final String? error;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final bool numeric;
  final TextInputAction? textInputAction;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final hasError = error != null && error!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!.toUpperCase(),
            style: TextStyle(
              fontFamily: 'InterTight',
              fontSize: 11,
              letterSpacing: 0.44,
              fontVariations: const [FontVariation('wght', 600)],
              color: ns.fg2,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: ns.surface,
            border: Border.all(color: hasError ? ns.err : ns.borderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              if (icon != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Icon(icon, size: 18, color: ns.fg3),
                ),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  keyboardType: numeric
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : null,
                  textInputAction: textInputAction,
                  autofocus: autofocus,
                  inputFormatters: numeric
                      ? [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.]'),
                          ),
                        ]
                      : null,
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 15,
                    fontVariations: const [FontVariation('wght', 400)],
                    color: ns.fg1,
                    height: 1.3,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: placeholder,
                    hintStyle: TextStyle(
                      fontFamily: 'InterTight',
                      fontSize: 15,
                      color: ns.fg4,
                    ),
                    contentPadding: EdgeInsets.fromLTRB(
                      icon != null ? 8 : 14,
                      12,
                      unit != null ? 4 : 14,
                      12,
                    ),
                  ),
                ),
              ),
              if (unit != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12, left: 4),
                  child: Text(
                    unit!,
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 13,
                      fontVariations: const [FontVariation('wght', 400)],
                      color: ns.fg3,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            error!,
            style: TextStyle(
              fontFamily: 'InterTight',
              fontSize: 12,
              color: ns.err,
              fontVariations: const [FontVariation('wght', 400)],
            ),
          ),
        ],
      ],
    );
  }
}

// Re-export Phosphor icon used by callers without forcing them to import.
const IconData magnifyingGlassIcon = PhosphorIconsRegular.magnifyingGlass;
