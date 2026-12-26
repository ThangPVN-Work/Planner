import 'package:material_ui/material_ui.dart';

/// Design tokens extracted directly from Figma `PLANNER — Design System & UI Kit` (node 6:2).
abstract final class AppColors {
  // Core Brand & Foundations
  static const creamBase = Color(0xFFFFEFD3); // #FFEFD3 · bg/page · Canvas
  static const creamSoft = Color(0xFFFFF0D4);
  static const canvasWarm = Color(0xFFFAF8F5); // App main background
  static const canvasCool = Color(0xFFFAFCFF); // Clean white/cool surface
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFF7FAFC);
  static const surfaceMuted = Color(0xFFF2F5FA);

  // Teal Primary (#6CB0AF)
  static const tealPrimary = Color(
    0xFF6CB0AF,
  ); // #6CB0AF · brand/primary · Action
  static const tealHover = Color(0xFF5A9E9D);
  static const tealDark = Color(0xFF2E6161);
  static const tealDeep = Color(0xFF14756E);
  static const tealMuted = Color(0xFF3D7877);
  static const tealSoft = Color(0xFFEBF7F7);
  static const tealBadgeBg = Color(0xFFE5F5F2);
  static const tealPillBg = Color(0xFFDCF0F0);

  // Coral Secondary (#F4A89B)
  static const coralSecondary = Color(
    0xFFF4A89B,
  ); // #F4A89B · brand/accent · Highlight
  static const coralDark = Color(0xFFD9614D);
  static const coralUrgentText = Color(0xFFBE5041);
  static const coralSoft = Color(0xFFFFEDE8);
  static const coralBadgeBg = Color(0xFFFFEDEB);
  static const coralUrgentBg = Color(0xFFFFE6E1);

  // Butter Yellow (#FFF2A8)
  static const butterYellow = Color(
    0xFFFFF2A8,
  ); // #FFF2A8 · brand/warning · Tag
  static const butterSoft = Color(0xFFFFFAE5);
  static const butterBannerBg = Color(0xFFFFFAD1);
  static const butterBorder = Color(0xFFFAE080);
  static const amberText = Color(0xFF8C5926);
  static const amberStrong = Color(0xFFA66114);
  static const amberBannerText = Color(0xFF91520D);

  // Typography & Ink
  static const slateCharcoal = Color(
    0xFF1E293B,
  ); // #1E293B · text/primary · Headings
  static const slateSecondary = Color(0xFF64748B);
  static const slateBody = Color(0xFF63738C);
  static const slateLabel = Color(0xFF788AA1);
  static const slateMuted = Color(0xFF94A3B8);
  static const slatePlaceholder = Color(0xFFA3B2C7);

  // Borders & Dividers
  static const warmBorder = Color(0xFFE2D9C8); // #E2D9C8 · border/default
  static const warmDivider = Color(0xFFE8E2D9);
  static const coolBorder = Color(0xFFE3E8F0);
  static const subtleBorder = Color(0xFFE5EBF2);
  static const creamBorder = Color(0xFFF5D9B2);

  // Semantic Statuses
  static const success = Color(0xFF22B04C);
  static const successDark = Color(0xFF228250);
  static const successSoft = Color(0xFFE5FAEB);
  static const completedBg = Color(0xFFDCF5E6);
  static const danger = Color(0xFFDB2626);
  static const dangerSoft = Color(0xFFFFE0E0);
  static const disabledBg = Color(0xFFF1F5F9);

  // Avatar & Topic Palette
  static const avatarPurple = Color(0xFF8B7CF6);
  static const avatarSlate = Color(0xFF475569);
  static const infoSkyBg = Color(0xFFE0F2FC);
  static const infoSkyText = Color(0xFF0369A1);
}
