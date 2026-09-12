import '../models/tool.dart';

/// `ask_user` 工具 — 让 LLM 暂停当前回合，向用户提出一个带选项的问题，
/// 并等待用户选择（或输入自定义答案）后再继续。
///
/// UI 以内联卡片的形式渲染在对话流中（metadata.type == 'ask_user'）。
/// Handler `_handleAskUser` 定义在 ChatNotifier 上，注册方式与 `discover` 相同。
const askUserTool = ToolDefinition(
  name: 'ask_user',
  description:
      'Ask the user a single-choice question and wait for their answer. Use this '
      'ONLY when you are genuinely blocked on a decision that only the user can '
      'make (ambiguous requirements, a fork between valid approaches, missing '
      'preferences). Provide clear, mutually-exclusive options. The user picks one '
      'option, OR types a custom free-text answer ("Other"), OR skips. Do NOT use '
      'this for questions you can answer yourself or for confirmations of routine '
      'actions.',
  tags: {'ui', 'interactive'},
  capabilities: {'ui.ask_user'},
  parameters: {
    'question': {
      'type': 'string',
      'description': 'The question to present to the user. Be specific and concise.',
      'required': true,
    },
    'options': {
      'type': 'array',
      'description':
          'List of selectable options. Each item is either a string label or an '
          'object {"label": string, "description"?: string}. Provide 2-4 distinct, '
          'mutually-exclusive options.',
      'required': true,
    },
    'header': {
      'type': 'string',
      'description': 'Optional short label (a few words) categorizing the question.',
      'required': false,
    },
  },
);
