import Foundation
import XCTest
@testable import v2s

final class AppSettingsTests: XCTestCase {
    func testLegacySingleSourceSettingsDecodeIntoMultiSourceFields() throws {
        let json = """
        {
          "selectedSourceID": "mic-1",
          "inputLanguageID": "en",
          "outputLanguageID": "ja",
          "overlayStyle": {
            "translatedFontSize": 20,
            "sourceFontSize": 16,
            "backgroundOpacity": 0.7,
            "subtitleColor": { "kind": "defaultSubtitle" },
            "textColor": { "kind": "defaultText" },
            "backgroundColor": { "kind": "defaultBackground" },
            "showsTextOutline": true,
            "textOutlineColor": { "kind": "defaultTextOutline" },
            "attachToSource": true,
            "translatedFirst": true
          },
          "subtitleMode": "balanced",
          "subtitleDisplayMode": "both",
          "glossary": {}
        }
        """

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))

        XCTAssertEqual(settings.selectedSourceID, "mic-1")
        XCTAssertEqual(settings.selectedSourceIDs, ["mic-1"])
        XCTAssertTrue(settings.sourceLanguageOverrides.isEmpty)
        XCTAssertTrue(settings.sourceOutputLanguageOverrides.isEmpty)
    }

    func testMultiSourceSettingsRoundTripPreservesOverrides() throws {
        let settings = AppSettings(
            selectedSourceID: "mic-1",
            selectedSourceIDs: ["mic-1", "app-1"],
            sourceLanguageOverrides: ["app-1": "fr"],
            sourceOutputLanguageOverrides: ["mic-1": "zh-Hans", "app-1": "de"],
            inputLanguageID: "en",
            outputLanguageID: "ja",
            interfaceLanguageID: "en",
            overlayStyle: .default,
            subtitleMode: .balanced,
            subtitleDisplayMode: .both,
            glossary: ["CEO": "Chief Executive Officer"]
        )

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)

        XCTAssertEqual(decoded.selectedSourceID, "mic-1")
        XCTAssertEqual(decoded.selectedSourceIDs, ["mic-1", "app-1"])
        XCTAssertEqual(decoded.sourceLanguageOverrides, ["app-1": "fr"])
        XCTAssertEqual(
            decoded.sourceOutputLanguageOverrides,
            ["mic-1": "zh-Hans", "app-1": "de"]
        )
        XCTAssertEqual(decoded.inputLanguageID, "en")
        XCTAssertEqual(decoded.outputLanguageID, "ja")
        XCTAssertEqual(decoded.interfaceLanguageID, "en")
        XCTAssertEqual(decoded.glossary, ["CEO": "Chief Executive Officer"])
    }

    func testSubtitleTaskDefaultsToTranslateForSettingsSavedBeforeTasksExisted() throws {
        let json = """
        { "inputLanguageID": "ja", "outputLanguageID": "zh-Hans" }
        """

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))

        XCTAssertEqual(settings.subtitleTask, .translate)
        XCTAssertTrue(settings.subtitleTaskProfiles.isEmpty)
    }

    func testSubtitleTaskProfilesRoundTrip() throws {
        let translate = SubtitleTaskProfile(
            inputLanguageID: "ja",
            outputLanguageID: "zh-Hans",
            subtitleDisplayMode: .both,
            sourceLanguageOverrides: ["app-1": "en"]
        )
        let settings = AppSettings(
            selectedSourceID: nil,
            inputLanguageID: "zh-Hans",
            outputLanguageID: "zh-Hans",
            interfaceLanguageID: nil,
            overlayStyle: .default,
            subtitleMode: .balanced,
            subtitleDisplayMode: .originalOnly,
            glossary: [:],
            subtitleTask: .transcribe,
            subtitleTaskProfiles: [.translate: translate]
        )

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        XCTAssertEqual(decoded.subtitleTask, .transcribe)
        XCTAssertEqual(decoded.subtitleTaskProfiles, [.translate: translate])
    }

    func testCaptionsOnlyProfileNeverTranslates() {
        let profile = SubtitleTaskProfile(
            inputLanguageID: "zh-Hans",
            outputLanguageID: "en",
            subtitleDisplayMode: .both,
            sourceLanguageOverrides: ["app-1": "ja"],
            sourceOutputLanguageOverrides: ["app-1": "en"]
        ).normalized(for: .transcribe)

        XCTAssertEqual(profile.outputLanguageID, "zh-Hans")
        XCTAssertEqual(profile.subtitleDisplayMode, .originalOnly)
        XCTAssertEqual(profile.sourceLanguageOverrides, ["app-1": "ja"])
        XCTAssertTrue(profile.sourceOutputLanguageOverrides.isEmpty)
    }

    func testFirstCaptionsOnlyProfileCaptionsInTheTranslationLanguage() {
        let translate = SubtitleTaskProfile(inputLanguageID: "ja", outputLanguageID: "zh-Hans", subtitleDisplayMode: .both)

        let captions = SubtitleTaskProfile.defaultTranscribe(from: translate)

        XCTAssertEqual(captions.inputLanguageID, "zh-Hans")
        XCTAssertEqual(captions.outputLanguageID, "zh-Hans")
        XCTAssertEqual(captions.subtitleDisplayMode, .originalOnly)
    }

    func testInvisibleInRecordingDefaultsToOffForSettingsSavedBeforeTheToggleExisted() throws {
        let json = """
        {
          "selectedSourceID": "mic-1",
          "inputLanguageID": "en",
          "outputLanguageID": "ja",
          "overlayStyle": {
            "translatedFontSize": 20,
            "sourceFontSize": 16,
            "backgroundOpacity": 0.7,
            "topInset": 12,
            "widthRatio": 0.82,
            "minWidth": 720,
            "maxWidth": 1440,
            "clickThrough": true,
            "translatedFirst": true
          },
          "subtitleMode": "balanced",
          "subtitleDisplayMode": "both",
          "glossary": {}
        }
        """

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))

        XCTAssertFalse(settings.overlayStyle.invisibleInRecording)
    }

    func testInvisibleInRecordingSurvivesAnEncodeDecodeRoundTrip() throws {
        var style = OverlayStyle.default
        style.invisibleInRecording = true

        let data = try JSONEncoder().encode(style)
        let decoded = try JSONDecoder().decode(OverlayStyle.self, from: data)

        XCTAssertTrue(decoded.invisibleInRecording)
    }
}
