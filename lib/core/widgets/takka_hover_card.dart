import 'package:flutter/material.dart';

class TakkaHoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? accentColor;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool selected;

  const TakkaHoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.accentColor,
    this.radius = 16,
    this.padding,
    this.margin,
    this.selected = false,
  });

  @override
  State<TakkaHoverCard> createState() => _TakkaHoverCardState();
}

class _TakkaHoverCardState extends State<TakkaHoverCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = _hovered || _focused || widget.selected;

    final surface = isDark ? const Color(0xFF1E293B) : Colors.white;
    final hoverSurface =
        isDark ? const Color(0xFF243247) : const Color(0xFFF8FAFC);
    final borderBase =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final borderActive = widget.accentColor?.withValues(alpha: 0.65) ??
        (isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8));
    final glowColor = widget.accentColor ?? const Color(0xFF475569);

    final content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    Widget card = MouseRegion(
      cursor:
          widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: active ? hoverSurface : surface,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(
            color: active ? borderActive : borderBase,
            width: active ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: active
                  ? glowColor.withValues(alpha: isDark ? 0.22 : 0.12)
                  : Colors.black.withValues(alpha: isDark ? 0.14 : 0.03),
              blurRadius: active ? 14 : 6,
              offset: Offset(0, active ? 6 : 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.radius),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (f) => setState(() => _focused = f),
            borderRadius: BorderRadius.circular(widget.radius),
            splashColor: glowColor.withValues(alpha: 0.10),
            highlightColor: glowColor.withValues(alpha: 0.06),
            child: content,
          ),
        ),
      ),
    );

    if (widget.margin != null) {
      card = Padding(padding: widget.margin!, child: card);
    }
    return card;
  }
}