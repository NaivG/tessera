import 'dart:async';

/// `ask_user` 工具的数据模型。
///
/// LLM 通过 `ask_user` 提出一个带选项的问题；用户在内联卡片中选择某个选项，
/// 或在 "其他" 中输入自定义文本。Handler 持有 [AskUserRequest.completer]，
/// 卡片作答后由 ChatNotifier.answerAskUser 完成该 completer。

/// 单个可选项。支持从裸字符串或 `{label, description}` 反序列化。
class AskUserOption {
  final String label;
  final String? description;

  const AskUserOption({required this.label, this.description});

  factory AskUserOption.fromJson(dynamic json) {
    if (json is String) {
      return AskUserOption(label: json);
    }
    if (json is Map) {
      final map = Map<String, dynamic>.from(json);
      return AskUserOption(
        label: (map['label'] ?? map['value'] ?? '').toString(),
        description: map['description']?.toString(),
      );
    }
    return AskUserOption(label: json.toString());
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        if (description != null) 'description': description,
      };
}

/// 一次询问请求。[completer] 由 tool handler 持有并 await。
class AskUserRequest {
  final String id;
  final String question;
  final String? header;
  final List<AskUserOption> options;
  final Completer<AskUserAnswer> completer;

  AskUserRequest({
    required this.id,
    required this.question,
    this.header,
    required this.options,
    required this.completer,
  });
}

/// 用户的回答。
class AskUserAnswer {
  /// 选中的选项 label，或自定义文本；[cancelled] 时为空。
  final String value;

  /// 是否来自 "其他" 自定义输入。
  final bool isCustom;

  /// 用户跳过/取消（未作答）。
  final bool cancelled;

  const AskUserAnswer({
    required this.value,
    this.isCustom = false,
    this.cancelled = false,
  });

  factory AskUserAnswer.option(String label) => AskUserAnswer(value: label);

  factory AskUserAnswer.custom(String text) =>
      AskUserAnswer(value: text, isCustom: true);

  factory AskUserAnswer.cancelled() =>
      const AskUserAnswer(value: '', cancelled: true);
}
