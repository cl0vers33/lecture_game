import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../game/difficulty.dart';
import '../../game/item_defs.dart';
import '../../game/run_result.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/glyphs.dart';
import '../../widgets/manga_frame.dart';
import '../../widgets/scan_lines.dart';
import '../../widgets/stand_portrait.dart';
import '../game/game_page.dart';

class ResultPage extends StatelessWidget {
  final RunResult result;

  const ResultPage({super.key, required this.result});

  Color get _accent => switch (result.rating) {
    'S' => AppColors.gold,
    'A' => AppColors.good,
    'B' => AppColors.sp,
    _ => AppColors.magenta,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          DuelBackground(accent: _accent),
          const ScanLines(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      MangaTag(
                        label: result.win ? 'RUN COMPLETE' : 'SIGNAL LOST',
                        color: result.win ? AppColors.gold : AppColors.magenta,
                        textColor: result.win ? AppColors.ink : AppColors.paper,
                      ),
                      const Spacer(),
                      MangaTag(
                        label: result.timeLabel,
                        color: AppColors.ink,
                        textColor: AppColors.textDim,
                        icon: Icons.timer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StrokeText(
                    tr(context, result.win ? '任务完成' : '信号中断'),
                    fontSize: 34,
                    fill: result.win ? AppColors.gold : AppColors.magenta,
                    strokeWidth: 6,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, result.win ? '你活着走出了归零塔顶。' : '回响归零，下一次会更好。'),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(fontSize: 10),
                  ),
                  const SizedBox(height: 14),
                  MangaFrame(
                    color: AppColors.bg,
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 128,
                          child: AgentPortrait(def: result.agent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                result.agent.name,
                                style: AppTextStyles.heading.copyWith(
                                  fontSize: 19,
                                ),
                              ),
                              Text(
                                '${result.agent.title} · ${result.agent.tagline}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: result.agent.accent,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.45, end: 1),
                                    duration: const Duration(milliseconds: 720),
                                    curve: Curves.easeOutBack,
                                    builder: (context, scale, child) =>
                                        Transform.scale(
                                          scale: scale,
                                          child: child,
                                        ),
                                    child: StrokeText(
                                      result.rating,
                                      fontSize: 44,
                                      fill: _accent,
                                      strokeWidth: 7,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        tr(context, result.ratingLabel),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: _accent,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  MangaFrame(
                    color: Colors.black.withValues(alpha: 0.32),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shadowOffset: const Offset(3, 3),
                    borderWidth: 2,
                    child: Column(
                      children: [
                        _StatRow(
                          label: tr(context, '难度'),
                          value: tr(context, result.difficulty.def.name),
                        ),
                        _StatRow(
                          label: tr(context, '到达层数'),
                          value: trArgs(context, '第 {n} 层', {
                            'n': '${result.floorReached}',
                          }),
                        ),
                        _CountRow(
                          label: tr(context, '清空房间'),
                          value: result.roomsCleared,
                        ),
                        _CountRow(
                          label: tr(context, '击杀总数'),
                          value: result.kills,
                        ),
                        _CountRow(
                          label: tr(context, '拾取金币'),
                          value: result.coins,
                        ),
                        _CountRow(
                          label: tr(context, '受到攻击'),
                          value: result.hitsTaken,
                          suffix: ' ${tr(context, '次')}',
                        ),
                        _StatRow(
                          label: tr(context, '存活时间'),
                          value: result.timeLabel,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(tr(context, '本局道具'), style: AppTextStyles.label),
                      const SizedBox(width: 6),
                      MangaTag(
                        label: '${result.items.length}',
                        color: AppColors.paper,
                        textColor: AppColors.ink,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (result.items.isEmpty)
                    Text(
                      tr(context, '这一局没有拾取任何道具。'),
                      style: AppTextStyles.body.copyWith(fontSize: 12),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in result.items) _ItemChip(item: item),
                      ],
                    ),
                  const SizedBox(height: 20),
                  MangaButton(
                    label: tr(context, '再来一局'),
                    subtitle: tr(context, '重新进入随机地牢'),
                    icon: Icons.replay,
                    onTap: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => GamePage(
                          agent: result.agent,
                          difficulty: result.difficulty,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  MangaButton(
                    label: tr(context, '返回首页'),
                    icon: Icons.home,
                    color: AppColors.paper,
                    onTap: () =>
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textDim),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  final String label;
  final int value;
  final String suffix;

  const _CountRow({required this.label, required this.value, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, current, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textDim),
            ),
            const Spacer(),
            Text(
              '${current.round()}$suffix',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemChip extends StatelessWidget {
  final ItemDef item;

  const _ItemChip({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: item.color.withValues(alpha: 0.14),
        border: Border.all(
          color: item.color.withValues(alpha: 0.7),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ItemGlyph(item: item, size: 16),
          const SizedBox(width: 4),
          Text(
            item.name,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
