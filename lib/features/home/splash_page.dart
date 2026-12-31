import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/manga_frame.dart';
import '../../widgets/scan_lines.dart';
import 'home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), _enter);
  }

  void _enter() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, _) =>
            FadeTransition(opacity: animation, child: const HomePage()),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _enter,
        child: Stack(
          children: [
            const DuelBackground(accent: AppColors.magenta, showDots: true),
            const ScanLines(opacity: 0.06),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StrokeText(
                    tr(context, '异能回响'),
                    fontSize: 46,
                    fill: AppColors.gold,
                    strokeWidth: 8,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'URBAN ECHO',
                    style: AppTextStyles.label.copyWith(
                      fontSize: 12,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  MangaTag(
                    label: tr(context, '双摇杆 · 弹幕 · 肉鸽'),
                    color: AppColors.magenta,
                    textColor: AppColors.paper,
                  ),
                  const SizedBox(height: 40),
                  const SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: AppColors.ink,
                      valueColor: AlwaysStoppedAnimation(AppColors.gold),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr(context, '点击任意位置进入'),
                    style: AppTextStyles.label.copyWith(fontSize: 9),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
