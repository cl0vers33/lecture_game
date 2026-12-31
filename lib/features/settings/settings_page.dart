import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/manga_frame.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final language = L10nScope.of(context).value;

    return Scaffold(
      body: Stack(
        children: [
          const DuelBackground(accent: AppColors.paper),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.textDim,
                          size: 20,
                        ),
                      ),
                      Text(
                        tr(context, '设置'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      const MangaTag(label: 'OPTIONS', color: AppColors.paper),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      MangaFrame(
                        color: AppColors.bg,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          children: [
                            _SwitchRow(
                              icon: Icons.volume_up,
                              title: tr(context, '音效'),
                              subtitle: tr(context, '合成音效：射击、受击、拾取'),
                              value: settings.soundOn,
                              onChanged: notifier.setSound,
                            ),
                            const Divider(height: 1, color: AppColors.textDim),
                            _SwitchRow(
                              icon: Icons.vibration,
                              title: tr(context, '震动反馈'),
                              subtitle: tr(context, '受击与爆炸时的触感'),
                              value: settings.hapticsOn,
                              onChanged: notifier.setHaptics,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      MangaFrame(
                        color: AppColors.bg,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(context, '界面语言'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                for (final option in AppLanguage.values)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _LanguageChip(
                                      label: option.label,
                                      selected: language == option,
                                      onTap: () =>
                                          l10nController.select(option),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      MangaFrame(
                        color: AppColors.bg,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(context, '玩法说明'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _InfoLine(tr(context, '左半屏拖动 → 移动')),
                            _InfoLine(tr(context, '右半屏拖动 → 瞄准并自动射击')),
                            _InfoLine(tr(context, '房间清空后，门才会打开')),
                            _InfoLine(tr(context, '击杀敌人会掉落「回响」，最多携带 2 个')),
                            _InfoLine(tr(context, '回响槽满时再吸收，会触发共鸣爆发')),
                            _InfoLine(tr(context, '击杀充能，能量满后自动进入 6 秒异能超载')),
                            _InfoLine(tr(context, '注意监控摄像头：被持续照到会引来增援')),
                            _InfoLine(tr(context, '每层起始房可在黑市与急救站之间二选一')),
                            _InfoLine(tr(context, '全流程共 5 层，越深敌人越强')),
                            _InfoLine(tr(context, '第 4 层起敌人会携带护盾、迅捷、爆裂或再生词条')),
                            _InfoLine(tr(context, 'Boss 会蓄力声波、反射子弹、制造引力场')),
                            _InfoLine(tr(context, '击败 Boss 后进入传送门，通往下一层')),
                            _InfoLine(tr(context, '死亡即结束本局，成绩会写入探索记录')),
                            _InfoLine(tr(context, 'Web 端可用 WASD 移动、方向键射击')),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      MangaFrame(
                        color: AppColors.bg,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(context, '关于《异能回响》'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tr(
                                context,
                                '一款使用 Flutter 从零实现的原创都市异能题材肉鸽游戏。随机地牢、道具构筑、双摇杆弹幕与三场 Boss 战均由代码绘制与合成，不使用任何外部美术或音频素材。',
                              ),
                              style: AppTextStyles.body.copyWith(fontSize: 11),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(
                                context,
                                '免责声明：本作仅用于课程学习与演示，剧情、角色与组织均为虚构，如有雷同纯属巧合。',
                              ),
                              style: AppTextStyles.label.copyWith(
                                fontSize: 9,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          tr(context, 'Flutter · 课程期末作业 · v1.0'),
                          style: AppTextStyles.label.copyWith(fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.gold.withValues(alpha: 0.16)
                  : Colors.transparent,
              border: Border.all(
                color: selected ? AppColors.gold : AppColors.textDim,
                width: selected ? 2 : 1.4,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                color: selected ? AppColors.gold : AppColors.textDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 9, color: AppColors.textDim),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.gold,
            activeTrackColor: AppColors.gold.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String text;

  const _InfoLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '·  ',
            style: TextStyle(fontSize: 11, color: AppColors.gold),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textDim,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
