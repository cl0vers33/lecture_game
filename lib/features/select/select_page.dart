import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../game/agent_defs.dart';
import '../../game/difficulty.dart';
import '../../game/item_defs.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/glyphs.dart';
import '../../widgets/manga_frame.dart';
import '../../widgets/scan_lines.dart';
import '../../widgets/stand_portrait.dart';
import '../game/game_page.dart';

class SelectPage extends StatefulWidget {
  const SelectPage({super.key});

  @override
  State<SelectPage> createState() => _SelectPageState();
}

class _SelectPageState extends State<SelectPage> {
  final PageController _controller = PageController(viewportFraction: 0.93);
  int _index = 0;
  Difficulty _difficulty = Difficulty.hard;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= kAgents.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = kAgents[_index];
    final accent = agent.color;
    return Scaffold(
      body: Stack(
        children: [
          DuelBackground(accent: accent),
          const ScanLines(),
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
                        tr(context, '选择异能者'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      MangaTag(
                        label: '${_index + 1} / ${kAgents.length}',
                        color: accent,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: kAgents.length,
                    onPageChanged: (value) {
                      setState(() => _index = value);
                    },
                    itemBuilder: (context, index) =>
                        _AgentCard(agent: kAgents[index]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _PageArrow(
                            icon: Icons.chevron_left,
                            label: tr(context, '上一个角色'),
                            enabled: _index > 0,
                            color: accent,
                            onTap: () => _goTo(_index - 1),
                          ),
                          const SizedBox(width: 14),
                          for (var i = 0; i < kAgents.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 22 : 8,
                              height: 4,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? accent
                                    : AppColors.textDim.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          const SizedBox(width: 14),
                          _PageArrow(
                            icon: Icons.chevron_right,
                            label: tr(context, '下一个角色'),
                            enabled: _index < kAgents.length - 1,
                            color: accent,
                            onTap: () => _goTo(_index + 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (var i = 0; i < kDifficulties.length; i++) ...[
                            Expanded(
                              child: _DifficultyChip(
                                def: kDifficulties[i],
                                selected: _difficulty == kDifficulties[i].level,
                                onTap: () => setState(
                                  () => _difficulty = kDifficulties[i].level,
                                ),
                              ),
                            ),
                            if (i != kDifficulties.length - 1)
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: MangaButton(
                          label: tr(context, '进入地牢'),
                          subtitle:
                              '${tr(context, _difficulty.def.tagline)} · ${tr(context, '随机房间 · 永久死亡')}',
                          icon: Icons.sports_esports,
                          color: accent,
                          textColor: accent.computeLuminance() > 0.6
                              ? AppColors.ink
                              : AppColors.paper,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => GamePage(
                                agent: agent,
                                difficulty: _difficulty,
                              ),
                            ),
                          ),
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

class _AgentCard extends StatelessWidget {
  final AgentDef agent;

  const _AgentCard({required this.agent});

  @override
  Widget build(BuildContext context) {
    final accent = agent.accent;
    final startingItem = itemById(agent.startingItem);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              // 手机屏幕较矮时同步缩小立绘区域，避免卡片内容被挤压。
              height: (MediaQuery.sizeOf(context).height * 0.34).clamp(
                200.0,
                284.0,
              ),
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            agent.color.withValues(alpha: 0.45),
                            AppColors.bgDeep,
                          ],
                        ),
                      ),
                    ),
                    Center(child: AgentPortrait(def: agent)),
                    Positioned(
                      left: 8,
                      top: 6,
                      child: MangaTag(label: agent.title, color: agent.color),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  agent.name,
                  style: AppTextStyles.heading.copyWith(fontSize: 21),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    agent.title,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              agent.tagline,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textDim,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            _StatBar(
              label: tr(context, '生命'),
              ratio: agent.maxHp / 12,
              value: '${(agent.maxHp / 2).toStringAsFixed(1)} ♥',
              color: AppColors.hp,
            ),
            _StatBar(
              label: tr(context, '伤害'),
              ratio: agent.damage / 4,
              value: agent.damage.toStringAsFixed(1),
              color: AppColors.gold,
            ),
            _StatBar(
              label: tr(context, '射速'),
              ratio: (1 / agent.fireInterval) / (1 / 0.17),
              value: agent.bullets > 1
                  ? trArgs(context, '×{n} 弹', {'n': '${agent.bullets}'})
                  : tr(context, '单发'),
              color: AppColors.sp,
            ),
            _StatBar(
              label: tr(context, '移速'),
              ratio: agent.speed / 220,
              value: agent.speed.toStringAsFixed(0),
              color: AppColors.good,
            ),
            const SizedBox(height: 10),
            MangaFrame(
              color: Colors.black.withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shadowOffset: const Offset(3, 3),
              borderWidth: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 13, color: accent),
                      const SizedBox(width: 5),
                      Text(
                        trArgs(context, '被动 · {name}', {
                          'name': agent.passiveName,
                        }),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    agent.passiveDesc,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textDim,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ItemGlyph(item: startingItem, size: 24),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    trArgs(context, '初始道具 · {name}', {
                      'name': startingItem.name,
                    }),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  final DifficultyDef def;
  final bool selected;
  final VoidCallback onTap;

  const _DifficultyChip({
    required this.def,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? def.color : Colors.black.withValues(alpha: 0.32),
          border: Border.all(
            color: selected ? AppColors.ink : def.color.withValues(alpha: 0.5),
            width: 2,
          ),
          boxShadow: selected
              ? const [BoxShadow(color: AppColors.ink, offset: Offset(2, 2))]
              : null,
        ),
        child: Column(
          children: [
            Text(
              tr(context, def.name),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: selected ? AppColors.ink : def.color,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              tr(context, def.tagline),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8,
                color: selected
                    ? AppColors.ink.withValues(alpha: 0.72)
                    : AppColors.textDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageArrow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _PageArrow({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 46,
          height: 32,
          decoration: BoxDecoration(
            color: enabled ? color : AppColors.ink.withValues(alpha: 0.45),
            border: Border.all(color: AppColors.ink, width: 2),
            boxShadow: enabled
                ? const [BoxShadow(color: AppColors.ink, offset: Offset(2, 2))]
                : null,
          ),
          child: Icon(
            icon,
            size: 22,
            color: enabled
                ? AppColors.ink
                : AppColors.textDim.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final String label;
  final double ratio;
  final String value;
  final Color color;

  const _StatBar({
    required this.label,
    required this.ratio,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.textDim),
            ),
          ),
          Expanded(
            child: Container(
              height: 7,
              decoration: BoxDecoration(
                color: AppColors.ink,
                border: Border.all(color: AppColors.ink, width: 1),
              ),
              child: FractionallySizedBox(
                widthFactor: ratio.clamp(0.05, 1.0),
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: color),
                  child: const SizedBox(height: 7),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
