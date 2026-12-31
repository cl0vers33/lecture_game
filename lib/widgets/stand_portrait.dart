import 'package:flutter/material.dart';

import '../game/agent_defs.dart';

/// 角色立绘资源路径。
String portraitAssetFor(AgentDef def) => switch (def.id) {
  'gale' => 'assets/portraits/gale.jpg',
  'bulwark' => 'assets/portraits/bulwark.jpg',
  'echo' => 'assets/portraits/echo.jpg',
  'aoi' => 'assets/portraits/aoi.jpg',
  'ren' => 'assets/portraits/ren.jpg',
  _ => 'assets/portraits/gale.jpg',
};

/// 异能者立绘：按原始比例完整显示，避免被拉伸或裁掉身体。
class AgentPortrait extends StatelessWidget {
  final AgentDef def;
  final bool aura;

  const AgentPortrait({super.key, required this.def, this.aura = true});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 240.0;
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : maxH * 0.76;
        var height = maxH;
        var width = height * 0.76;
        if (width > maxW) {
          width = maxW;
          height = width / 0.76;
        }

        return SizedBox(
          width: width,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    portraitAssetFor(def),
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stackTrace) =>
                        ColoredBox(color: def.color.withValues(alpha: 0.22)),
                  ),
                  if (aura)
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, 0.9),
                            radius: 1.0,
                            colors: [
                              def.color.withValues(alpha: 0.14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: def.accent.withValues(alpha: 0.22),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
