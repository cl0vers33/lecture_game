import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/audio_manager.dart';
import 'core/haptic.dart';
import 'core/l10n.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'features/home/splash_page.dart';

class StandDuelApp extends ConsumerWidget {
  const StandDuelApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    ref.watch(audioManagerProvider).enabled = settings.soundOn;
    Haptics.enabled = settings.hapticsOn;

    return L10nScope(
      controller: l10nController,
      child: MaterialApp(
        onGenerateTitle: (context) => tr(context, '异能回响'),
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        // 限制系统字体缩放范围，避免系统大字体把固定比例的界面挤坏。
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.1,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const SplashPage(),
      ),
    );
  }
}
