import '../models/response_style.dart';
import 'app_localizations.dart';

/// 为 [AppLocalizations] 提供对话风格的本地化便捷方法。
///
/// 用法:
/// ```dart
/// final l10n = AppLocalizations.of(context)!;
/// final name = l10n.styleName(ResponseStyle.doubao); // "豆包" / "Doubao"
/// final desc = l10n.styleDescription(ResponseStyle.doubao);
/// ```
extension ResponseStyleLocalization on AppLocalizations {
  /// 返回 [ResponseStyle] 的本地化显示名称 / Localized display name
  String styleName(ResponseStyle s) {
    return switch (s) {
      ResponseStyle.original => styleOriginalName,
      ResponseStyle.balanced => styleBalancedName,
      ResponseStyle.mechanical => styleMechanicalName,
      ResponseStyle.professional => styleProfessionalName,
      ResponseStyle.friendly => styleFriendlyName,
      ResponseStyle.personalized => stylePersonalizedName,
      ResponseStyle.doubao => styleDoubaoName,
    };
  }

  /// 返回 [ResponseStyle] 的本地化描述（用于选择器副标题） / Localized description
  String styleDescription(ResponseStyle s) {
    return switch (s) {
      ResponseStyle.original => styleOriginalDesc,
      ResponseStyle.balanced => styleBalancedDesc,
      ResponseStyle.mechanical => styleMechanicalDesc,
      ResponseStyle.professional => styleProfessionalDesc,
      ResponseStyle.friendly => styleFriendlyDesc,
      ResponseStyle.personalized => stylePersonalizedDesc,
      ResponseStyle.doubao => styleDoubaoDesc,
    };
  }
}
