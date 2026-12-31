import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../game/agent_defs.dart';
import '../../game/enemy_defs.dart';
import '../../game/item_defs.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/glyphs.dart';
import '../../widgets/manga_frame.dart';
import '../../widgets/stand_portrait.dart';

class CodexPage extends StatefulWidget {
  const CodexPage({super.key});

  @override
  State<CodexPage> createState() => _CodexPageState();
}

class _CodexPageState extends State<CodexPage> {
  int _tab = 0;

  static const _tabs = ['异能者', '道具', '敌人'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const DuelBackground(accent: AppColors.sp),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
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
                        tr(context, '异能图鉴'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      const MangaTag(label: 'CODEX', color: AppColors.gold),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < _tabs.length; i++) ...[
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: tr(context, _tabs[i]),
                            selected: _tab == i,
                            child: GestureDetector(
                              onTap: () => setState(() => _tab = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _tab == i
                                      ? AppColors.gold
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: _tab == i
                                        ? AppColors.ink
                                        : AppColors.textDim.withValues(
                                            alpha: 0.4,
                                          ),
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(
                                  tr(context, _tabs[i]),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: _tab == i
                                        ? AppColors.ink
                                        : AppColors.textDim,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (i != _tabs.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: switch (_tab) {
                    0 => const _AgentTab(),
                    1 => const _ItemTab(),
                    _ => const _EnemyTab(),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;
  final String count;
  final Color color;

  const _SectionTitle({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
      child: Row(
        children: [
          Container(width: 3, height: 12, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 6),
          Text(
            count,
            style: TextStyle(fontSize: 9, color: color.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }
}

class _AgentTab extends StatelessWidget {
  const _AgentTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _SectionTitle(
          label: tr(context, '可操作异能者'),
          count: '×${kAgents.length}',
          color: AppColors.sp,
        ),
        for (final agent in kAgents) _AgentCodexCard(agent: agent),
      ],
    );
  }
}

class _AgentCodexCard extends StatelessWidget {
  final AgentDef agent;

  const _AgentCodexCard({required this.agent});

  @override
  Widget build(BuildContext context) {
    final item = itemById(agent.startingItem);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.all(8),
        shadowOffset: const Offset(4, 4),
        child: Row(
          children: [
            SizedBox(height: 118, child: AgentPortrait(def: agent)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        agent.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 6),
                      MangaTag(label: agent.title, color: agent.color),
                    ],
                  ),
                  Text(
                    agent.tagline,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: agent.accent,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trArgs(context, '被动 · {name}', {'name': agent.passiveName}),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    agent.passiveDesc,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ItemGlyph(item: item, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          trArgs(context, '初始 · {name}', {'name': item.name}),
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textDim,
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
    );
  }
}

class _ItemTab extends StatelessWidget {
  const _ItemTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _SectionTitle(
          label: tr(context, '可获得道具'),
          count: trArgs(context, '共 {n} 件', {'n': '${kItems.length}'}),
          color: AppColors.gold,
        ),
        for (final item in kItems) _ItemCodexCard(item: item),
      ],
    );
  }
}

class _ItemCodexCard extends StatelessWidget {
  final ItemDef item;

  const _ItemCodexCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shadowOffset: const Offset(3, 3),
        borderWidth: 2,
        child: Row(
          children: [
            ItemGlyph(item: item, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 6),
                      MangaTag(
                        label: tr(context, item.isRare ? '稀有' : '普通'),
                        color: item.isRare
                            ? AppColors.magenta
                            : AppColors.textDim,
                        textColor: AppColors.paper,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.desc,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                const Icon(Icons.circle, size: 10, color: AppColors.gold),
                const SizedBox(height: 2),
                Text(
                  '${item.cost}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.gold,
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

class _EnemyTab extends StatelessWidget {
  const _EnemyTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _SectionTitle(
          label: tr(context, '普通敌人'),
          count: '×${kEnemySpecs.length}',
          color: AppColors.magenta,
        ),
        for (final spec in kEnemySpecs.values) _EnemyCodexCard(spec: spec),
        _SectionTitle(
          label: 'Boss',
          count: '×${kBosses.length}',
          color: AppColors.gold,
        ),
        for (final boss in kBosses) _BossCodexCard(boss: boss),
      ],
    );
  }
}

class _EnemyCodexCard extends StatelessWidget {
  final EnemySpec spec;

  const _EnemyCodexCard({required this.spec});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shadowOffset: const Offset(3, 3),
        borderWidth: 2,
        child: Row(
          children: [
            EnemyGlyph(kind: spec.kind, color: spec.color, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spec.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    spec.desc,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'HP ${spec.hp.toInt()}',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: spec.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BossCodexCard extends StatelessWidget {
  final BossSpec boss;

  const _BossCodexCard({required this.boss});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shadowOffset: const Offset(4, 4),
        child: Row(
          children: [
            BossGlyph(spec: boss, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        boss.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 6),
                      MangaTag(label: boss.title, color: boss.color),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    boss.desc,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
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
