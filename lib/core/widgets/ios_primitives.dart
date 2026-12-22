import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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

/// Subtle 2-second status indicator pulse (opacity 0.55 <-> 1.0) per ui-ux-pro-max.
class PulsingDot extends StatefulWidget {
  final Color color;
  final double size;

  const PulsingDot({
    super.key,
    required this.color,
    this.size = 6.5,
  });

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1.0).animate(
          CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
        ),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Defensive network student avatar using CachedNetworkImage with tonal placeholder
/// and styled initials fallback so avatars never render blank.
class StudentAvatar extends StatelessWidget {
  final String imageUrl;
  final String name;
  final double size;
  final double fontSize;
  final Color? ringColor;
  final double ringWidth;
  final double ringPadding;
  final Color? dotColor;
  final Color? dotBorderColor;

  const StudentAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.size = 46,
    this.fontSize = 15,
    this.ringColor,
    this.ringWidth = 1.2,
    this.ringPadding = 0,
    this.dotColor,
    this.dotBorderColor,
  });

  String _initials() {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty) {
      return parts[0]
          .substring(0, parts[0].length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return 'SW';
  }

  Widget _fallback() {
    return Container(
      color: AppColors.infoBg,
      alignment: Alignment.center,
      child: Text(
        _initials(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: AppColors.brandTint,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final innerSize = (size - (ringPadding * 2)).clamp(16.0, size);
    final dotSize = size >= 70 ? 22.0 : 12.5;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          padding: ringPadding > 0 ? EdgeInsets.all(ringPadding) : null,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.infoBg,
            border: Border.all(
              color: ringColor ?? AppColors.brandTint.withOpacity(0.22),
              width: ringWidth,
            ),
          ),
          child: ClipOval(
            child: imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl,
                    width: innerSize,
                    height: innerSize,
                    fit: BoxFit.cover,
                    memCacheWidth: (innerSize * 3).round().clamp(96, 512),
                    fadeInDuration: const Duration(milliseconds: 180),
                    fadeOutDuration: const Duration(milliseconds: 120),
                    placeholder: (_, __) => _fallback(),
                    errorWidget: (_, __, ___) => _fallback(),
                  )
                : _fallback(),
          ),
        ),
        if (dotColor != null)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: dotBorderColor ?? AppColors.background,
                  width: size >= 70 ? 2.4 : 2.0,
                ),
              ),
              child: size >= 70
                  ? const Center(
                      child: Icon(
                        LucideIcons.check,
                        color: Colors.white,
                        size: 12,
                      ),
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Official Institutional School Brand Header (Translucent iOS Vibrancy Top Bar)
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
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(AppColors.isDark ? 0.78 : 0.84),
              border: showBorder
                  ? Border(
                      bottom: BorderSide(
                        color: AppColors.separator,
                        width: 0.5,
                      ),
                    )
                  : null,
            ),
            child: Row(
              children: [
                // Left: Official SMKN 1 Beringin Crest (borderless minimalist) + Name
                Expanded(
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, __, ___) => Icon(
                            LucideIcons.school,
                            size: 20,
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
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              subtitle ?? 'Portal Siswa',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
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
                const KolaborasiSumutLogo(height: 19),
              ],
            ),
          ),
        ),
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

/// Official School Emblem inside elevated Apple circular badge.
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
          LucideIcons.school,
          size: size * 0.50,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }
}

/// Refined modern mobile squircle icon container with subtle hairline ring.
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
    this.iconSize = 17,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ??
            color.withOpacity(AppColors.isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: color.withOpacity(AppColors.isDark ? 0.24 : 0.14),
          width: 0.7,
        ),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: color),
      ),
    );
  }
}

/// Semantic status badge / pill with optional pulsing indicator dot.
class IosStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color? borderColor;
  final IconData? icon;
  final bool showDot;
  final bool pulseDot;

  const IosStatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.borderColor,
    this.icon,
    this.showDot = false,
    this.pulseDot = false,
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
            if (pulseDot)
              PulsingDot(color: color, size: 6.5)
            else
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 12.5, color: color),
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

// -----------------------------------------------------------------------------
// MINIMALIST iOS 18 PRIMITIVES (Open-canvas sections, Inset Grouped Lists, Ring)
// -----------------------------------------------------------------------------

/// Clean open-canvas Apple Settings-style section heading with optional trailing action or label.
class IosSectionHeader extends StatelessWidget {
  final String title;
  final String? trailingText;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const IosSectionHeader({
    super.key,
    required this.title,
    this.trailingText,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            TactileScale(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandTint,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 13.5,
                      color: AppColors.brandTint,
                    ),
                  ],
                ),
              ),
            ),
          ] else if (trailingText != null) ...[
            const SizedBox(width: 8),
            Text(
              trailingText!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Flat Apple Inset-Grouped container separating rows cleanly via hairline dividers.
class IosInsetGroupedList extends StatelessWidget {
  final List<Widget> children;
  final double radius;
  final double dividerIndent;
  final Color? backgroundColor;

  const IosInsetGroupedList({
    super.key,
    required this.children,
    this.radius = 16,
    this.dividerIndent = 16,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppColors.cardDecoration(
        radius: radius,
        color: backgroundColor,
        elevated: false,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 0.6,
                thickness: 0.6,
                indent: dividerIndent,
                color: AppColors.separator,
              ),
          ],
        ],
      ),
    );
  }
}

/// Native Cupertino-style soft-filled search bar with zero borders or shadows.
class IosSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  const IosSearchField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.isDark
        ? const Color(0xFF1C1C1E)
        : const Color(0xFFE9EEF5);

    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: GoogleFonts.inter(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textMain,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: placeholder,
          hintStyle: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textMuted,
          ),
          prefixIcon: Icon(
            LucideIcons.search,
            size: 16.5,
            color: AppColors.textMuted,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 38),
          suffixIcon: controller.text.trim().isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    controller.clear();
                    if (onClear != null) {
                      onClear!();
                    } else {
                      onChanged('');
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Icon(
                    LucideIcons.xCircle,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
        ),
      ),
    );
  }
}

/// Authentic iOS 18 sliding capsule segmented control.
class IosSegmentedControl<T> extends StatelessWidget {
  final Map<T, String> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const IosSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = AppColors.isDark
        ? AppColors.surfaceElevated
        : const Color(0xFFE7ECF3);
    final thumbColor =
        AppColors.isDark ? const Color(0xFF3A3A3C) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: segments.entries.map((entry) {
          final isSelected = entry.key == selected;
          return Expanded(
            child: TactileScale(
              pressedScale: 0.96,
              onTap: () {
                if (!isSelected) {
                  HapticFeedback.selectionClick();
                  onChanged(entry.key);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 190),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 7.5),
                decoration: BoxDecoration(
                  color: isSelected ? thumbColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(9.5),
                  boxShadow: isSelected && !AppColors.isDark
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  entry.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.textMain
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Standardized iOS 18 bottom sheet container with top grabber, crisp header, and close glyph.
class IosSheetContainer extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double maxHeightFactor;
  final EdgeInsetsGeometry bodyPadding;

  const IosSheetContainer({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.maxHeightFactor = 0.88,
    this.bodyPadding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Container(
        constraints: BoxConstraints(maxHeight: screenH * maxHeightFactor),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const IosSheetGrabber(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  TactileScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.separator,
                          width: 0.6,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.x,
                        size: 15,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: bodyPadding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Minimalist Apple-Fitness-style circular progress ring with optional Dapodik threshold notch.
class IosCircularProgressRing extends StatelessWidget {
  final double progress;
  final double? targetMarker;
  final Color color;
  final Color? trackColor;
  final double size;
  final double strokeWidth;
  final Widget? child;

  const IosCircularProgressRing({
    super.key,
    required this.progress,
    this.targetMarker = 0.75,
    required this.color,
    this.trackColor,
    this.size = 74,
    this.strokeWidth = 7,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CircularRingPainter(
          progress: progress.clamp(0.0, 1.0),
          targetMarker: targetMarker,
          color: color,
          trackColor: trackColor ?? AppColors.surfaceMuted,
          strokeWidth: strokeWidth,
          tickColor: AppColors.textSecondary,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _CircularRingPainter extends CustomPainter {
  final double progress;
  final double? targetMarker;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final Color tickColor;

  const _CircularRingPainter({
    required this.progress,
    required this.targetMarker,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        arcPaint,
      );
    }

    if (targetMarker != null && targetMarker! > 0 && targetMarker! < 1) {
      final angle = -math.pi / 2 + (math.pi * 2 * targetMarker!);
      final inner = radius - strokeWidth * 0.62;
      final outer = radius + strokeWidth * 0.62;
      final p1 = Offset(
        center.dx + inner * math.cos(angle),
        center.dy + inner * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + outer * math.cos(angle),
        center.dy + outer * math.sin(angle),
      );
      final tickPaint = Paint()
        ..color = tickColor.withOpacity(0.55)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CircularRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.targetMarker != targetMarker;
  }
}

/// Vector WhatsApp speech-bubble + handset glyph inside rounded brand squircle.
class WhatsAppBrandIcon extends StatelessWidget {
  final double size;
  const WhatsAppBrandIcon({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.waGreen,
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _WhatsAppGlyphPainter(),
        ),
      ),
    );
  }
}

class _WhatsAppGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.52, h * 0.48);
    final radius = w * 0.42;

    final outlinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.11).clamp(1.2, 2.6)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bubblePath = Path()
      ..addArc(
        Rect.fromCircle(center: center, radius: radius),
        2.35,
        5.55,
      )
      ..lineTo(w * 0.10, h * 0.90)
      ..close();
    canvas.drawPath(bubblePath, outlinePaint);

    final phonePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.12).clamp(1.3, 2.8)
      ..strokeCap = StrokeCap.round;

    final phonePath = Path()
      ..moveTo(w * 0.38, h * 0.34)
      ..quadraticBezierTo(w * 0.36, h * 0.54, w * 0.64, h * 0.60);
    canvas.drawPath(phonePath, phonePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
