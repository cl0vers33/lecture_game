import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/repositories/record_repository.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/manga_frame.dart';
import '../../widgets/scan_lines.dart';
import '../codex/codex_page.dart';
import '../records/records_page.dart';
import '../select/select_page.dart';
import '../settings/settings_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(runRecordsProvider);
    final list = records.asData?.value ?? const <RunRecord>[];
    final bestFloor = list.isEmpty
        ? 0
        : list.map((record) => record.floor).reduce((a, b) => a > b ? a : b);
    final clears = list.where((record) => record.win).length;

    return Scaffold(
      body: Stack(
        children: [
          const DuelBackground(accent: AppColors.magenta),
          const ScanLines(),
          SafeArea(
            // 横屏手机高度有限，内容超出时可滚动，避免溢出。
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const MangaTag(
                                label: 'ECHO PROTOCOL',
                                color: AppColors.magenta,
                                textColor: AppColors.paper,
                              ),
                              const Spacer(),
                              Text(
                                tr(context, 'v1.0 · 课程作业'),
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: StrokeText(
                              tr(context, '异能回响'),
                              fontSize: 42,
                              fill: AppColors.gold,
                              strokeWidth: 7,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(context, 'URBAN ECHO　·　双摇杆弹幕肉鸽'),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.label.copyWith(fontSize: 10),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Expanded(
                                child: _HomePanel(
                                  icon: Icons.sports_esports,
                                  title: tr(context, '开始探索'),
                                  subtitle: tr(context, '随机地牢 · 永久死亡'),
                                  color: AppColors.gold,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const SelectPage(),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HomePanel(
                                  icon: Icons.auto_stories,
                                  title: tr(context, '异能图鉴'),
                                  subtitle: tr(context, '异能者 / 道具 / 敌人'),
                                  color: AppColors.sp,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const CodexPage(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _HomePanel(
                                  icon: Icons.history,
                                  title: tr(context, '探索记录'),
                                  subtitle: tr(context, '最佳层数 · 通关次数'),
                                  color: AppColors.good,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const RecordsPage(),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HomePanel(
                                  icon: Icons.settings,
                                  title: tr(context, '设置'),
                                  subtitle: tr(context, '音效 · 震动 · 说明'),
                                  color: AppColors.paper,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const SettingsPage(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          MangaFrame(
                            color: Colors.black.withValues(alpha: 0.3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shadowOffset: const Offset(3, 3),
                            borderWidth: 2,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.emoji_events,
                                  size: 16,
                                  color: AppColors.gold,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  bestFloor == 0
                                      ? tr(context, '还没有探索记录，去地牢里留下一段回响吧')
                                      : trArgs(context, '最深到达第 {n} 层', {
                                          'n': '$bestFloor',
                                        }),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textDim,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  trArgs(context, '通关 {n} 次', {'n': '$clears'}),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.gold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr(context, '本作为课程作业，纯属虚构；画面与音效均由代码生成，无版权素材。'),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 8,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomePanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _HomePanel({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: MangaFrame(
            color: AppColors.bg,
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            shadowOffset: const Offset(4, 4),
            child: SizedBox(
              height: 76,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 22, color: color),
                  const Spacer(),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5,
                      color: color.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
