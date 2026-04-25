import 'package:flutter/painting.dart';

// Flutter BoxShadow does not support CSS `inset`. The inner hairline
// (inset 0 0 0 1px rgba(28,42,34,.06)) is implemented as a Border on the
// container instead. See NSTokens.hairline for the border color.
abstract final class NSShadows {
  static const List<BoxShadow> level1Light = [
    BoxShadow(
      color: Color(0x0A1C2A22),
      offset: Offset(0, 1),
      blurRadius: 0,
    ),
    BoxShadow(
      color: Color(0x0D1C2A22),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  static const List<BoxShadow> level2Light = [
    BoxShadow(
      color: Color(0x0A1C2A22),
      offset: Offset(0, 1),
      blurRadius: 0,
    ),
    BoxShadow(
      color: Color(0x0F1C2A22),
      offset: Offset(0, 2),
      blurRadius: 6,
    ),
  ];

  static const List<BoxShadow> level3Light = [
    BoxShadow(
      color: Color(0x1F1C2A22),
      offset: Offset(0, 6),
      blurRadius: 16,
      spreadRadius: -4,
    ),
    BoxShadow(
      color: Color(0x0A1C2A22),
      offset: Offset(0, 2),
      blurRadius: 4,
    ),
  ];

  static const List<BoxShadow> level4Light = [
    BoxShadow(
      color: Color(0x381C2A22),
      offset: Offset(0, 18),
      blurRadius: 40,
      spreadRadius: -12,
    ),
    BoxShadow(
      color: Color(0x0F1C2A22),
      offset: Offset(0, 4),
      blurRadius: 8,
    ),
  ];

  static const List<BoxShadow> fabLight = [
    BoxShadow(
      color: Color(0x73B85A1C),
      offset: Offset(0, 10),
      blurRadius: 24,
      spreadRadius: -6,
    ),
    BoxShadow(
      color: Color(0x1A1C2A22),
      offset: Offset(0, 4),
      blurRadius: 10,
    ),
  ];

  static const List<BoxShadow> level1Dark = [
    BoxShadow(
      color: Color(0x73000000),
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  static const List<BoxShadow> level2Dark = [
    BoxShadow(
      color: Color(0x73000000),
      offset: Offset(0, 2),
      blurRadius: 8,
    ),
  ];

  static const List<BoxShadow> level3Dark = [
    BoxShadow(
      color: Color(0x8C000000),
      offset: Offset(0, 8),
      blurRadius: 20,
      spreadRadius: -4,
    ),
  ];

  static const List<BoxShadow> level4Dark = [
    BoxShadow(
      color: Color(0xB3000000),
      offset: Offset(0, 24),
      blurRadius: 48,
      spreadRadius: -14,
    ),
  ];

  static const List<BoxShadow> fabDark = [
    BoxShadow(
      color: Color(0x73E89358),
      offset: Offset(0, 10),
      blurRadius: 24,
      spreadRadius: -6,
    ),
    BoxShadow(
      color: Color(0x66000000),
      offset: Offset(0, 4),
      blurRadius: 10,
    ),
  ];
}
