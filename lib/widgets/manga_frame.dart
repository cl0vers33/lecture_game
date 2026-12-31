import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 粗黑描边 + 硬阴影的漫画分镜容器。
class MangaFrame extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final double angle;
  final Offset shadowOffset;

  const MangaFrame({
    super.key,
    required this.child,
    this.color = AppColors.bg,
    this.borderColor = AppColors.ink,
    this.padding = const EdgeInsets.all(12),
    this.borderWidth = 3,
    this.angle = 0,
    this.shadowOffset = const Offset(5, 5),
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: borderColor, width: borderWidth),
          borderRadius: BorderRadius.circular(3),
          boxShadow: [
            BoxShadow(color: borderColor, offset: shadowOffset, blurRadius: 0),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// 漫画风按钮，支持图标、副标题与禁用态。
class MangaButton extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final Color textColor;
  final double angle;
  final bool outlined;

  const MangaButton({
    super.key,
    required this.label,
    this.subtitle,
    this.icon,
    this.onTap,
    this.color = AppColors.gold,
    this.textColor = AppColors.ink,
    this.angle = 0,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Transform.rotate(
        angle: angle,
        child: Opacity(
          opacity: enabled ? 1 : 0.42,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: outlined ? Colors.transparent : color,
                  border: Border.all(color: AppColors.ink, width: 3),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: enabled
                      ? const [
                          BoxShadow(
                            color: AppColors.ink,
                            offset: Offset(4, 4),
                            blurRadius: 0,
                          ),
                        ]
                      : const [],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: textColor),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: textColor,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: textColor.withValues(alpha: 0.7),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 带描边的标题文字（模拟漫画拟声词）。
class StrokeText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color fill;
  final Color stroke;
  final double strokeWidth;
  final double letterSpacing;
  final TextAlign textAlign;

  const StrokeText(
    this.text, {
    super.key,
    this.fontSize = 40,
    this.fill = AppColors.text,
    this.stroke = AppColors.ink,
    this.strokeWidth = 6,
    this.letterSpacing = 2,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: letterSpacing,
      height: 1.05,
      fontFamilyFallback: const [
        'Noto Sans JP',
        'Noto Sans SC',
        'Microsoft YaHei',
      ],
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textAlign: textAlign,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = stroke,
          ),
        ),
        Text(
          text,
          textAlign: textAlign,
          style: base.copyWith(color: fill),
        ),
      ],
    );
  }
}

class MangaTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final IconData? icon;

  const MangaTag({
    super.key,
    required this.label,
    this.color = AppColors.gold,
    this.textColor = AppColors.ink,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink, width: 1.5),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: textColor),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
