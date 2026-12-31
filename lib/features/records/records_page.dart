import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/repositories/record_repository.dart';
import '../../game/difficulty.dart';
import '../../widgets/duel_background.dart';
import '../../widgets/manga_frame.dart';
import '../select/select_page.dart';

class RecordsPage extends ConsumerWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(runRecordsProvider);
    return Scaffold(
      body: Stack(
        children: [
          const DuelBackground(accent: AppColors.good),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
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
                        tr(context, '探索记录'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      if ((records.asData?.value ?? const []).isNotEmpty)
                        IconButton(
                          tooltip: tr(context, '清空记录'),
                          onPressed: () => _clear(context, ref),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.textDim,
                            size: 20,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: records.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(
                      child: Text(
                        trArgs(context, '加载失败：{error}', {'error': '$error'}),
                        style: AppTextStyles.body,
                      ),
                    ),
                    data: (list) => _RecordsBody(records: list),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bg,
        title: Text(
          tr(context, '清空全部记录？'),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        content: Text(
          tr(context, '此操作不可撤销。'),
          style: const TextStyle(fontSize: 12, color: AppColors.textDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              tr(context, '取消'),
              style: const TextStyle(color: AppColors.textDim),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              tr(context, '清空'),
              style: const TextStyle(color: AppColors.magenta),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(runRecordRepositoryProvider).clear();
      ref.invalidate(runRecordsProvider);
    }
  }
}

class _RecordsBody extends StatelessWidget {
  final List<RunRecord> records;

  const _RecordsBody({required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.radar, size: 48, color: AppColors.textDim),
              const SizedBox(height: 12),
              Text(
                tr(context, '还没有探索记录'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(context, '进入地牢，留下你的第一段回响。'),
                style: const TextStyle(fontSize: 11, color: AppColors.textDim),
              ),
              const SizedBox(height: 16),
              MangaButton(
                label: tr(context, '去探索'),
                icon: Icons.sports_esports,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SelectPage())),
              ),
            ],
          ),
        ),
      );
    }

    final clears = records.where((record) => record.win).length;
    final bestFloor = records
        .map((record) => record.floor)
        .reduce((a, b) => a > b ? a : b);
    final kills = records.fold<int>(0, (sum, record) => sum + record.kills);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            _SummaryBox(label: tr(context, '总场次'), value: '${records.length}'),
            const SizedBox(width: 8),
            _SummaryBox(label: tr(context, '通关'), value: '$clears'),
            const SizedBox(width: 8),
            _SummaryBox(
              label: tr(context, '最佳层'),
              value: trArgs(context, '第 {n} 层', {'n': '$bestFloor'}),
            ),
            const SizedBox(width: 8),
            _SummaryBox(label: tr(context, '总击杀'), value: '$kills'),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(tr(context, '最近记录'), style: AppTextStyles.label),
            const Spacer(),
            Text(
              tr(context, '最多保留 30 条'),
              style: AppTextStyles.label.copyWith(fontSize: 8),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final record in records) _RecordCard(record: record),
      ],
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.bg,
          border: Border.all(color: AppColors.ink, width: 2),
          boxShadow: const [
            BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 8.5, color: AppColors.textDim),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final RunRecord record;

  const _RecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final accent = record.win ? AppColors.gold : AppColors.magenta;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MangaFrame(
        color: AppColors.bg,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        shadowOffset: const Offset(3, 3),
        borderWidth: 2,
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  record.agentName.isEmpty
                      ? tr(context, '未知异能者')
                      : record.agentName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 6),
                MangaTag(
                  label: record.win
                      ? tr(context, '通关')
                      : trArgs(context, '止步第 {n} 层', {'n': '${record.floor}'}),
                  color: accent,
                  textColor: record.win ? AppColors.ink : AppColors.paper,
                ),
                const SizedBox(width: 4),
                MangaTag(
                  label: tr(context, record.difficulty.label),
                  color: record.difficulty.color,
                  textColor: record.difficulty == Difficulty.nightmare
                      ? AppColors.paper
                      : AppColors.ink,
                ),
                const Spacer(),
                Text(
                  _dateLabel(record.time),
                  style: const TextStyle(
                    fontSize: 8.5,
                    color: AppColors.textDim,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _MiniStat(label: tr(context, '层'), value: '${record.floor}'),
                _MiniStat(label: tr(context, '房间'), value: '${record.rooms}'),
                _MiniStat(label: tr(context, '击杀'), value: '${record.kills}'),
                _MiniStat(label: tr(context, '用时'), value: record.timeLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime time) {
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.text,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 8, color: AppColors.textDim),
          ),
        ],
      ),
    );
  }
}
