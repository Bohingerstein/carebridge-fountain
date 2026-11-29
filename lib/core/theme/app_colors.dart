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
  static const border = Color(0xFFDCE2EC);
  static const onPrimary = Color(0xFFFFFFFF);

  static const attention = Color(0xFFFFF4E2);
  static const attentionInk = Color(0xFF7A4A00);

  static const success = Color(0xFFE3F6EC);
  static const successInk = Color(0xFF1C6E48);
  static const successSolid = Color(0xFF2FA36B);

  static const danger = Color(0xFFFDEBE5);
  static const dangerInk = Color(0xFFA63D24);

  /// v2: "Üstlen" button, dashed ring of an unowned task, count badge (white text 5.78:1).
  static const dangerSolid = Color(0xFFB23F25);

  /// v2: daily progress ring.
  static const ringStart = Color(0xFFC8F08F);
  static const ringEnd = Color(0xFF4FC3A1);
  static const ringTrack = Color(0xFFEDF1F7);

  /// v2: dose ring segments for "Verilmedi" and "Atlandı" (decorative, the
  /// rows carry icon + text).
  static const segmentNotGiven = Color(0xFFE9A28F);
  static const segmentSkipped = Color(0xFFA9B3C6);

  /// v2: completed timeline dot.
  static const doneStart = Color(0xFFD9F7B8);
  static const doneEnd = Color(0xFF8EDDBE);
  static const doneInk = Color(0xFF145A3A);

  /// v2: decorative lines (never carry text).
  static const line = Color(0xFFE3E8F0);
  static const outline = Color(0xFFDCE2EC);
  static const divider = Color(0xFFEEF1F6);
  static const handle = Color(0xFFCBD3E1);
  static const upcomingInk = Color(0xFF8A93A6);
  static const primaryHalo = Color(0xFFDCE6FB);
  static const segmentTrack = Color(0xFFE4E9F2);

  static const shadowSoft = Color(0x0F16213A);
  static const shadowCard = Color(0x1416213A);
  static const shadowPrimary = Color(0x472C5BD0);
  static const scrim = Color(0x6116213A);

  static const neutralSoft = Color(0xFFF0F3F8);
  static const neutralInk = Color(0xFF46506A);

  static const ai = Color(0xFFEEEFFF);
  static const aiInk = Color(0xFF4044B8);

  /// Header gradient. The light end starts below the subtitle so white text
  /// never sits on anything lighter than [headerTextFloor] (4.78:1, DESIGN.md #15).
  static const headerTop = Color(0xFF2C5BD0);
  static const headerTextFloor = Color(0xFF3C6DDA);

  /// v2: the gradient melts into the page background behind the cards.
  static const headerMid = Color(0xFF4F82E6);
  static const headerMist = Color(0xFFA9D9E0);
  static const headerSubtle = Color(0xFFEEF3FF);

  /// Translucent white for icon buttons on the header.
  static const headerButton = Color(0x2EFFFFFF);
  static const headerChip = Color(0x38FFFFFF);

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
