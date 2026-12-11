import Foundation
import Combine

enum AppLanguage: String, CaseIterable {
    case traditionalChinese = "zh-Hant"
    case simplifiedChinese = "zh-Hans"
    case english = "en"
    case japanese = "ja"
    case korean = "ko"

    var titleKey: String {
        switch self {
        case .traditionalChinese: "language.traditionalChinese"
        case .simplifiedChinese: "language.simplifiedChinese"
        case .english: "language.english"
        case .japanese: "language.japanese"
        case .korean: "language.korean"
        }
    }
}

enum AppLocalization {
    private static let preferenceKey = "preferredLanguage"

    static var identifier: String {
        if let saved = UserDefaults.standard.string(forKey: preferenceKey),
           AppLanguage(rawValue: saved) != nil { return saved }
        return preferredLanguage()
    }

    static var locale: Locale { Locale(identifier: identifier) }

    static func select(_ identifier: String) {
        guard AppLanguage(rawValue: identifier) != nil else { return }
        UserDefaults.standard.set(identifier, forKey: preferenceKey)
    }

    static func text(_ key: String) -> String {
        let languageBundle = Bundle.main.path(forResource: identifier, ofType: "lproj")
            .flatMap(Bundle.init(path:)) ?? .main
        return languageBundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: arguments)
    }

    private static func preferredLanguage() -> String {
        guard let preferred = Locale.preferredLanguages.first else { return AppLanguage.traditionalChinese.rawValue }
        let locale = Locale(identifier: preferred)
        switch locale.language.languageCode?.identifier.lowercased() {
        case "zh":
            let region = locale.region?.identifier.uppercased()
            let script = locale.language.script?.identifier.lowercased()
            return region == "TW" || region == "HK" || region == "MO" || script == "hant"
                ? AppLanguage.traditionalChinese.rawValue : AppLanguage.simplifiedChinese.rawValue
        case "ja": return AppLanguage.japanese.rawValue
        case "ko": return AppLanguage.korean.rawValue
        case "en": return AppLanguage.english.rawValue
        default: return AppLanguage.traditionalChinese.rawValue
        }
    }
}

@MainActor
final class LanguageSelection: ObservableObject {
    @Published private(set) var identifier = AppLocalization.identifier

    var locale: Locale { Locale(identifier: identifier) }

    func select(_ language: AppLanguage) {
        AppLocalization.select(language.rawValue)
        identifier = language.rawValue
    }
}
