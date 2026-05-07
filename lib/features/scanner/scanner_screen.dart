import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models/food.dart';
import '../../theme/ns_tokens.dart';
import '../foods/food_form_screen.dart';
import 'review_form_screen.dart';
import 'scanner_controller.dart';
import 'widgets/detection_frame.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key, this.onFoodCreated});

  /// Optional callback fired synchronously after the post-scan save (or the
  /// manual fallback save) and before the screen pops. The meal builder
  /// uses this to append a new component referencing the new Food.
  final void Function(Food created)? onFoodCreated;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialized) {
        _initialized = true;
        ref.read(scannerControllerProvider.notifier).initialize();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ScanState>(scannerControllerProvider, (prev, next) {
      if (next.transientMessage != null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(next.transientMessage!)),
        );
        ref
            .read(scannerControllerProvider.notifier)
            .clearTransientMessage();
      }
      if (next.stage is Captured && prev?.stage is! Captured) {
        final captured = next.stage as Captured;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ReviewFormScreen(
              parseResult: captured.result,
              onFoodCreated: widget.onFoodCreated,
            ),
          ),
        );
      }
    });

    final state = ref.watch(scannerControllerProvider);
    final stage = state.stage;
    final isLocked = stage is Locked;
    final controller = ref.read(scannerControllerProvider.notifier);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F0D),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground(context, controller, stage)),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final left = w * 0.18;
              final right = w * 0.18;
              final top = h * 0.22;
              final bottom = h * 0.28;
              return Padding(
                padding: EdgeInsets.fromLTRB(left, top, right, bottom),
                child: stage is CameraDenied || stage is CameraUnavailable
                    ? const SizedBox.shrink()
                    : DetectionFrame(locked: isLocked),
              );
            },
          ),
          // Top instruction
          Positioned(
            top: 68,
            left: 24,
            right: 24,
            child: _InstructionText(stage: stage),
          ),
          // Close button
          Positioned(
            top: 58,
            right: 20,
            child: _CloseButton(onTap: () => Navigator.of(context).pop()),
          ),
          // Bottom controls
          Positioned(
            left: 0,
            right: 0,
            bottom: 40,
            child: _BottomControls(
              stage: stage,
              onShutter: controller.shutterPressed,
              onManual: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => FoodFormScreen.create(
                      onFoodCreated: widget.onFoodCreated,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(
    BuildContext context,
    ScannerController controller,
    ScanStage stage,
  ) {
    if (stage is Initializing || stage is CameraDenied || stage is CameraUnavailable) {
      // Dark gradient fallback that matches Scanner.jsx's placeholder feed.
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 1.2,
            colors: [Color(0xFF243029), Color(0xFF0B0F0D)],
            stops: [0.0, 0.8],
          ),
        ),
      );
    }
    return controller.buildPreview();
  }
}

class _InstructionText extends StatelessWidget {
  const _InstructionText({required this.stage});
  final ScanStage stage;

  @override
  Widget build(BuildContext context) {
    final text = switch (stage) {
      Locked() => 'Hold steady…',
      CameraDenied() =>
        'Camera access is off. Open Settings to enable it.',
      final CameraUnavailable u => u.reason,
      _ => 'Point at a nutrition facts label',
    };
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'InterTight',
          fontSize: 13,
          letterSpacing: 0.5,
          color: Color(0xCCFFFFFF),
          fontVariations: [FontVariation('wght', 400)],
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Color(0x66000000),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          PhosphorIconsRegular.x,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.stage,
    required this.onShutter,
    required this.onManual,
  });
  final ScanStage stage;
  final VoidCallback onShutter;
  final VoidCallback onManual;

  bool get _shutterAvailable =>
      stage is Aiming || stage is Locked;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Left spacer keeps the shutter centered.
        const SizedBox(width: 44, height: 44),
        const SizedBox(width: 24),
        if (_shutterAvailable)
          _ShutterButton(onTap: onShutter, fabShadow: ns.fabShadow)
        else
          const SizedBox(width: 72, height: 72),
        const SizedBox(width: 24),
        _ManualButton(onTap: onManual),
      ],
    );
  }
}

class _ShutterButton extends StatefulWidget {
  const _ShutterButton({required this.onTap, required this.fabShadow});
  final VoidCallback onTap;
  final List<BoxShadow> fabShadow;

  @override
  State<_ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<_ShutterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.96 : 1.0,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: ns.accent,
            shape: BoxShape.circle,
            border: Border.all(width: 4, color: Colors.white),
            boxShadow: widget.fabShadow,
          ),
          child: const Icon(
            PhosphorIconsRegular.camera,
            size: 28,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ManualButton extends StatelessWidget {
  const _ManualButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Color(0x26FFFFFF),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          PhosphorIconsRegular.pencilSimple,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }
}
