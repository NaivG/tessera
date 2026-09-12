import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tessera/l10n/app_localizations.dart';
import '../../core/core.dart';
import '../../models/ask_user.dart';
import '../../providers/providers.dart';
import '../theme/tokens.dart';

/// `ask_user` 内联卡片 — 嵌入主会话消息流。
///
/// 从 [message] 的 metadata 读取 question / header / options / status。
/// pending 状态渲染可点击选项 + "其他" 自定义输入 + 跳过；
/// answered 状态渲染只读结果。作答通过 ChatNotifier.answerAskUser 回传。
class AskUserCard extends ConsumerStatefulWidget {
  final Message message;

  const AskUserCard({super.key, required this.message});

  @override
  ConsumerState<AskUserCard> createState() => _AskUserCardState();
}

class _AskUserCardState extends ConsumerState<AskUserCard> {
  final TextEditingController _otherController = TextEditingController();
  bool _otherExpanded = false;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _meta => widget.message.metadata ?? const {};

  String get _requestId => _meta['requestId'] as String? ?? widget.message.id;

  void _answer(AskUserAnswer answer) {
    ref.read(chatProvider.notifier).answerAskUser(_requestId, answer);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final question = _meta['question'] as String? ?? '';
    final header = _meta['header'] as String?;
    final options = (_meta['options'] as List<dynamic>?)
            ?.map((e) => AskUserOption.fromJson(e))
            .toList() ??
        const <AskUserOption>[];
    final answered = _meta['status'] == 'answered';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: TesseraSpace.s1),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: answered
              ? theme.colorScheme.outlineVariant
              : theme.colorScheme.primary.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TesseraSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Icon(
                  answered ? Icons.check_circle : Icons.help_outline,
                  size: 18,
                  color: answered
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: TesseraSpace.s2),
                Text(
                  header != null && header.isNotEmpty
                      ? header
                      : l10n.askUserCardTitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TesseraSpace.s2),
            // Question
            Text(
              question,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: TesseraSpace.s3),
            if (answered)
              _buildAnswered(theme, l10n)
            else
              _buildPending(theme, l10n, options),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswered(ThemeData theme, AppLocalizations l10n) {
    final cancelled = _meta['answerCancelled'] == true;
    final answer = _meta['answer'] as String? ?? '';
    return Row(
      children: [
        Icon(
          cancelled ? Icons.block : Icons.arrow_forward,
          size: 14,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: TesseraSpace.s2),
        Expanded(
          child: Text(
            cancelled
                ? l10n.askUserSkipped
                : '${l10n.askUserAnsweredPrefix}: $answer',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPending(
    ThemeData theme,
    AppLocalizations l10n,
    List<AskUserOption> options,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...options.map((o) => Padding(
              padding: const EdgeInsets.only(bottom: TesseraSpace.s2),
              child: _OptionButton(
                option: o,
                onTap: () => _answer(AskUserAnswer.option(o.label)),
              ),
            )),
        // "Other" free-text
        if (_otherExpanded) ...[
          const SizedBox(height: TesseraSpace.s1),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _otherController,
                  autofocus: true,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.askUserOtherHint,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (v) {
                    final text = v.trim();
                    if (text.isNotEmpty) _answer(AskUserAnswer.custom(text));
                  },
                ),
              ),
              const SizedBox(width: TesseraSpace.s2),
              FilledButton(
                onPressed: () {
                  final text = _otherController.text.trim();
                  if (text.isNotEmpty) _answer(AskUserAnswer.custom(text));
                },
                child: Text(l10n.askUserSubmit),
              ),
            ],
          ),
        ],
        const SizedBox(height: TesseraSpace.s1),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (!_otherExpanded)
              TextButton.icon(
                onPressed: () => setState(() => _otherExpanded = true),
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: Text(l10n.askUserOtherLabel),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TesseraSpace.s2,
                    vertical: TesseraSpace.s1,
                  ),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              )
            else
              const SizedBox.shrink(),
            TextButton(
              onPressed: () => _answer(AskUserAnswer.cancelled()),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: TesseraSpace.s2,
                  vertical: TesseraSpace.s1,
                ),
                textStyle: const TextStyle(fontSize: 12),
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
              child: Text(l10n.askUserCancel),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  final AskUserOption option;
  final VoidCallback onTap;

  const _OptionButton({required this.option, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TesseraSpace.s3,
            vertical: TesseraSpace.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                option.label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (option.description != null &&
                  option.description!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  option.description!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
