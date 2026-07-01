// =============================================================================
// MemoryPage · Tessera v1
//
// 记忆页面 — 展示记忆系统中的所有记忆条目。
// 设计稿：docs/zh/design-system.md §4 (memory 行)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tessera/l10n/app_localizations.dart';

import '../../models/memory_entry.dart';
import '../../models/memory_type.dart';
import '../../providers/memory_provider.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/minimal_top_bar.dart';

/// 记忆页面 — 展示记忆系统中的所有记忆条目
class MemoryPage extends ConsumerStatefulWidget {
  const MemoryPage({super.key});

  @override
  ConsumerState<MemoryPage> createState() => _MemoryPageState();
}

class _MemoryPageState extends ConsumerState<MemoryPage> {
  List<MemoryEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final notifier = ref.read(memoryProvider.notifier);
    await notifier.init();
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final notifier = ref.read(memoryProvider.notifier);
      final all = await notifier.getAllMemories();
      all.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      setState(() {
        _entries = all;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(
              title: AppLocalizations.of(context)!.memoryAppBarTitle,
              showBackButton: true,
            ),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: colorScheme.primary,
                      ),
                    )
                  : _entries.isEmpty
                      ? _buildEmptyState(theme)
                      : _buildMemoryList(theme, colorScheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: TesseraSpace.s4),
          Text(
            AppLocalizations.of(context)!.memoryEmpty,
            style: TesseraTypography.titleSm(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: TesseraSpace.s2),
          Text(
            AppLocalizations.of(context)!.memoryEmptySubtitle,
            style: TesseraTypography.bodySm(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoryList(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: TesseraContainer.formMaxWidth,
        ),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s2),
          itemCount: _entries.length,
          itemBuilder: (context, index) {
            final entry = _entries[index];
            return _MemoryCard(entry: entry);
          },
        ),
      ),
    );
  }
}

/// 单条记忆卡片
class _MemoryCard extends StatelessWidget {
  final MemoryEntry entry;

  const _MemoryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final typeLabel = _typeLabel(entry.type, context);
    final typeColor = _typeColor(entry.type, colorScheme);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TesseraSpace.s3,
        vertical: TesseraSpace.s1,
      ),
      child: FlatPanel(
        padding: const EdgeInsets.all(TesseraSpace.s4 - 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TesseraSpace.s2,
                    vertical: TesseraSpace.s0 + 3,
                  ),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(TesseraRadius.sm - 2),
                  ),
                  child: Text(
                    typeLabel,
                    style: TesseraTypography.bodySm(
                      color: typeColor,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: TesseraSpace.s2),
                Expanded(
                  child: _ImportanceBar(
                    value: entry.importance,
                    color: typeColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TesseraSpace.s3 - 2),
            Text(
              entry.content,
              style: TesseraTypography.bodyMd(
                color: colorScheme.onSurface,
              ).copyWith(height: 1.5),
            ),
            const SizedBox(height: TesseraSpace.s2),
            Text(
              _formatTime(entry.updatedAt, context),
              style: TesseraTypography.bodySm(
                color: colorScheme.outline.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _typeLabel(MemoryType type, BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (type) {
      MemoryType.user => l10n.memoryTypeUser,
      MemoryType.knowledge => l10n.memoryTypeKnowledge,
      MemoryType.event => l10n.memoryTypeEvent,
      MemoryType.conversational => l10n.memoryTypeConversational,
      MemoryType.longTerm => l10n.memoryTypeLongTerm,
    };
  }

  Color _typeColor(MemoryType type, ColorScheme cs) {
    return switch (type) {
      MemoryType.user => cs.primary,
      MemoryType.knowledge => cs.tertiary,
      MemoryType.event => cs.secondary,
      MemoryType.conversational => cs.error,
      MemoryType.longTerm => cs.primary,
    };
  }

  String _formatTime(DateTime dt, BuildContext context) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    final l10n = AppLocalizations.of(context)!;
    if (diff.inMinutes < 1) return l10n.memoryFormatJustNow;
    if (diff.inMinutes < 60) return l10n.memoryFormatMinutesAgo(diff.inMinutes);
    if (diff.inHours < 24) return l10n.memoryFormatHoursAgo(diff.inHours);
    if (diff.inDays < 7) return l10n.memoryFormatDaysAgo(diff.inDays);
    return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _ImportanceBar extends StatelessWidget {
  final double value;
  final Color color;

  const _ImportanceBar({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TesseraRadius.sm / 2),
        color: color.withValues(alpha: 0.12),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TesseraRadius.sm / 2),
            color: color.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}