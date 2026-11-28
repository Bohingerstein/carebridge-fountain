import 'package:flutter/material.dart';

/// Color tokens from DESIGN.md Ek A. The only place hex values may appear.
abstract final class AppColors {
  static const primary = Color(0xFF2C5BD0);
  static const primaryText = Color(0xFF2552C4);
  static const primarySoft = Color(0xFFEAF0FD);

  static const ink = Color(0xFF16213A);
  static const inkMuted = Color(0xFF5B6579);
  static const background = Color(0xFFF2F5FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFD7D9DD);
  static const onPrimary = Color(0xFFFFFFFF);

  static const attention = Color(0xFFFFF4E2);
  static const attentionInk = Color(0xFF7A4A00);

  static const success = Color(0xFFE3F6EC);
  static const successInk = Color(0xFF1C6E48);
  static const successSolid = Color(0xFF2FA36B);

  static const danger = Color(0xFFFDEBE5);
  static const dangerInk = Color(0xFFA63D24);

  static const neutralSoft = Color(0xFFF0F3F8);
  static const neutralInk = Color(0xFF46506A);

  static const ai = Color(0xFFEEEFFF);
  static const aiInk = Color(0xFF4044B8);

  /// Header gradient. The light end starts below the subtitle so white text
  /// never sits on anything lighter than [headerTextFloor] (4.78:1, DESIGN.md #15).
  static const headerTop = Color(0xFF2C5BD0);
  static const headerTextFloor = Color(0xFF3C6DDA);
  static const headerBottom = Color(0xFF8ABAE0);

  /// Translucent white for icon buttons on the header.
  static const headerButton = Color(0x33FFFFFF);

  static const today = Color(0xFFFFD9C2);
  static const todayInk = Color(0xFF7A3A16);

  /// Care recipient avatar (mockup 1, 7).
  static const recipientAvatar = Color(0xFFFFE4D2);

  /// Fallback avatar background when a profile has no color.
  static const memberFallback = primarySoft;

  static Color fromHex(String? hex) {
    if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      return memberFallback;
    }
    return Color(int.parse('FF${hex.substring(1)}', radix: 16));
  }
}
