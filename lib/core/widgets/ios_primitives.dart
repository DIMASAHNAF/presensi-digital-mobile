import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/school_branding.dart';
import '../theme/app_theme.dart';

//  SHARED APPLE iOS 18 PRIMITIVES — 60 FPS TACTILE MOTION & SCHOOL CO-BRANDING

/// Smooth 60 FPS Apple tactile press wrapper (scale down to 0.965 on press, spring back).
class TactileScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;

  const TactileScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.965,
    this.enableHaptic = true,
  });

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.enableHaptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap!();
            },
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 180),
        curve: _pressed ? Curves.easeOut : Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Official Institutional School Brand Header (Figcraft 07, 09, 10, 11)
/// Left: Real SMKN 1 Beringin crest + School Name & Portal Siswa
/// Right: Real Kolaborasi Sumut Berkah partner logo (adaptive Light & Dark OLED)
class SchoolBrandHeader extends StatelessWidget {
  final String? subtitle;
  final bool showBorder;

  const SchoolBrandHeader({
    super.key,
    this.subtitle,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final schoolTitle = SchoolBranding.name.toUpperCase();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: showBorder
            ? Border(
                bottom: BorderSide(
                  color: AppColors.separator,
                  width: 0.8,
                ),
              )
            : null,
      ),
      child: Row(
        children: [
          // Left: Official SMKN 1 Beringin Crest + Name
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.infoBg,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppColors.brandTint.withOpacity(0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      CupertinoIcons.building_2_fill,
                      size: 18,
                      color: AppColors.brandTint,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        schoolTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                          letterSpacing: -0.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle ?? 'Portal Siswa',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandTint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Right: Official Kolaborasi Sumut Berkah Logo
          const KolaborasiSumutLogo(height: 22),
        ],
      ),
    );
  }
}

/// Real Kolaborasi Sumut Berkah asset with crisp Light/Dark OLED adaptation.
class KolaborasiSumutLogo extends StatelessWidget {
  final double height;
  final bool forceLight;

  const KolaborasiSumutLogo({
    super.key,
    this.height = 22,
    this.forceLight = false,
  });

  @override
  Widget build(BuildContext context) {
    final useWhiteTint = forceLight || AppColors.isDark;
    final img = Image.asset(
      'assets/images/logo-kolaborasi.webp',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'KOLABORASI',
            style: GoogleFonts.inter(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          Text(
            'SUMUT BERKAH',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMain,
            ),
          ),
        ],
      ),
    );

    if (!useWhiteTint) return img;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        Colors.white.withOpacity(0.92),
        BlendMode.srcIn,
      ),
      child: img,
    );
  }
}

/// Official School Emblem inside elevated Apple circular/squircle badge.
class SchoolCrestBadge extends StatelessWidget {
  final double size;
  final double padding;

  const SchoolCrestBadge({
    super.key,
    this.size = 84,
    this.padding = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.isDark
              ? AppColors.borderLight
              : AppColors.brandTint.withOpacity(0.16),
          width: 1.2,
        ),
        boxShadow: AppColors.isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryBlue.withOpacity(0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => Icon(
          CupertinoIcons.checkmark_seal_fill,
          size: size * 0.52,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }
}

/// Compact modern mobile squircle icon container.
class IosIconSquircle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;
  final double radius;

  const IosIconSquircle({
    super.key,
    required this.icon,
    required this.color,
    this.backgroundColor,
    this.size = 36,
    this.iconSize = 18,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withOpacity(AppColors.isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: color),
      ),
    );
  }
}

/// Figcraft semantic status badge / pill.
class IosStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color? borderColor;
  final IconData? icon;
  final bool showDot;

  const IosStatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.borderColor,
    this.icon,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 0.8)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standardized iOS 18 bottom sheet top drag grabber.
class IosSheetGrabber extends StatelessWidget {
  final Color? color;
  const IosSheetGrabber({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 8),
        width: 38,
        height: 4.5,
        decoration: BoxDecoration(
          color: color ?? AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

/// Standardized iOS 18 primary full-width tactile button.
class IosPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? backgroundColor;
  final double height;

  const IosPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.primaryBlue;
    final disabled = onPressed == null || isLoading;
    return TactileScale(
      onTap: disabled ? null : onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: height,
        decoration: BoxDecoration(
          color: disabled ? bg.withOpacity(0.55) : bg,
          borderRadius: BorderRadius.circular(AppColors.radiusControl + 2),
          boxShadow: AppColors.isDark || disabled
              ? null
              : [
                  BoxShadow(
                    color: bg.withOpacity(0.24),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? const CupertinoActivityIndicator(
                  color: Colors.white,
                  radius: 10,
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.15,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      Icon(trailingIcon, size: 17, color: Colors.white),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
