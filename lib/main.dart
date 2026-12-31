import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/l10n.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 游戏为横屏双摇杆布局，锁定横屏避免旋转时布局与渲染异常。
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    ),
  );
  await l10nController.load();
  // 始终保留语义树：既服务无障碍，也让 Web 端的自动化测试与读屏可用。
  SemanticsBinding.instance.ensureSemantics();
  runApp(const ProviderScope(child: StandDuelApp()));
}
