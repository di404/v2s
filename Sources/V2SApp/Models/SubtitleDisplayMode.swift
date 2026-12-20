import Foundation

enum SubtitleDisplayMode: String, Codable, CaseIterable, Sendable {
    case both
    case originalOnly
    case translatedOnly

    var showsOriginalSubtitle: Bool {
        self != .translatedOnly
    }

    var showsTranslatedSubtitle: Bool {
        self != .originalOnly
    }

    func displayName(in languageID: String) -> String {
        switch self {
        case .both:
            return AppLocalization.string(.subtitleDisplayBoth, languageID: languageID)
        case .originalOnly:
            return AppLocalization.string(.subtitleDisplayOriginalOnly, languageID: languageID)
        case .translatedOnly:
            return AppLocalization.string(.subtitleDisplayTranslatedOnly, languageID: languageID)
        }
    }
}

/// What a session is for: translating speech into another language, or showing
/// live captions in the language being spoken.
enum SubtitleTask: String, Codable, CodingKeyRepresentable, CaseIterable, Sendable {
    case translate
    case transcribe

    func displayName(in languageID: String) -> String {
        switch self {
        case .translate:
            return AppLocalization.string(.subtitleTaskTranslate, languageID: languageID)
        case .transcribe:
            return AppLocalization.string(.subtitleTaskTranscribe, languageID: languageID)
        }
    }
}

/// The language settings each task remembers, so switching tasks restores the
/// pair and display that were last used for it.
struct SubtitleTaskProfile: Codable, Equatable, Sendable {
    var inputLanguageID: String
    var outputLanguageID: String
    var subtitleDisplayMode: SubtitleDisplayMode
    var sourceLanguageOverrides: [String: String]
    var sourceOutputLanguageOverrides: [String: String]

    init(
        inputLanguageID: String,
        outputLanguageID: String,
        subtitleDisplayMode: SubtitleDisplayMode,
        sourceLanguageOverrides: [String: String] = [:],
        sourceOutputLanguageOverrides: [String: String] = [:]
    ) {
        self.inputLanguageID = inputLanguageID
        self.outputLanguageID = outputLanguageID
        self.subtitleDisplayMode = subtitleDisplayMode
        self.sourceLanguageOverrides = sourceLanguageOverrides
        self.sourceOutputLanguageOverrides = sourceOutputLanguageOverrides
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        inputLanguageID = try c.decode(String.self, forKey: .inputLanguageID)
        outputLanguageID = (try? c.decodeIfPresent(String.self, forKey: .outputLanguageID)) ?? inputLanguageID
        subtitleDisplayMode = (try? c.decodeIfPresent(SubtitleDisplayMode.self, forKey: .subtitleDisplayMode)) ?? .both
        sourceLanguageOverrides = (try? c.decodeIfPresent([String: String].self, forKey: .sourceLanguageOverrides)) ?? [:]
        sourceOutputLanguageOverrides = (try? c.decodeIfPresent([String: String].self, forKey: .sourceOutputLanguageOverrides)) ?? [:]
    }

    /// Captions-only sessions recognize and display one language, never translate.
    /// Starting from a translation profile, the subtitle language is the natural
    /// caption language (someone translating into Chinese reads Chinese).
    static func defaultTranscribe(from translateProfile: SubtitleTaskProfile) -> SubtitleTaskProfile {
        SubtitleTaskProfile(
            inputLanguageID: translateProfile.outputLanguageID,
            outputLanguageID: translateProfile.outputLanguageID,
            subtitleDisplayMode: .originalOnly
        )
    }

    static func defaultTranslate(from transcribeProfile: SubtitleTaskProfile) -> SubtitleTaskProfile {
        let output = transcribeProfile.inputLanguageID
        let input = output == AppSettings.default.inputLanguageID
            ? AppSettings.default.outputLanguageID
            : AppSettings.default.inputLanguageID
        return SubtitleTaskProfile(inputLanguageID: input, outputLanguageID: output, subtitleDisplayMode: .both)
    }

    /// Captions-only keeps output equal to input everywhere and shows only the
    /// recognized line.
    func normalized(for task: SubtitleTask) -> SubtitleTaskProfile {
        guard task == .transcribe else { return self }
        return SubtitleTaskProfile(
            inputLanguageID: inputLanguageID,
            outputLanguageID: inputLanguageID,
            subtitleDisplayMode: .originalOnly,
            sourceLanguageOverrides: sourceLanguageOverrides,
            sourceOutputLanguageOverrides: [:]
        )
    }
}
