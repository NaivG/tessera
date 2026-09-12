import '../models/response_approach.dart';
import 'app_localizations.dart';

/// 为 [AppLocalizations] 提供执行思路的本地化便捷方法。
///
/// 用法:
/// ```dart
/// final l10n = AppLocalizations.of(context)!;
/// final name = l10n.approachName(ResponseApproach.creative); // "创造" / "Creative"
/// final desc = l10n.approachDescription(ResponseApproach.creative);
/// ```
extension ResponseApproachLocalization on AppLocalizations {
  /// 返回 [ResponseApproach] 的本地化显示名称 / Localized display name
  String approachName(ResponseApproach a) {
    return switch (a) {
      ResponseApproach.original => approachOriginalName,
      ResponseApproach.conservative => approachConservativeName,
      ResponseApproach.balanced => approachBalancedName,
      ResponseApproach.creative => approachCreativeName,
      ResponseApproach.exploratory => approachExploratoryName,
    };
  }

  /// 返回 [ResponseApproach] 的本地化描述（用于选择器副标题） / Localized description
  String approachDescription(ResponseApproach a) {
    return switch (a) {
      ResponseApproach.original => approachOriginalDesc,
      ResponseApproach.conservative => approachConservativeDesc,
      ResponseApproach.balanced => approachBalancedDesc,
      ResponseApproach.creative => approachCreativeDesc,
      ResponseApproach.exploratory => approachExploratoryDesc,
    };
  }
}
