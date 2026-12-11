import XCTest
@testable import Reader

final class LanguageTests: XCTestCase {
    let word = Passage(kind: .word, text: "bear", context: "I bear responsibility.", page: 8)
    let fields = ["word": "bear", "baseWord": "bear", "partOfSpeech": "verb", "pronunciationUS": "/bɛr/",
                  "pronunciationUK": "/beə/", "chineseMeaning": "承担", "englishDefinition": "To accept a duty.",
                  "exampleSentence": "We bear the cost.", "exampleTranslation": "我们承担费用。"]

    func envelope(_ fields: [String: String], status: String = "completed") throws -> Data {
        let bytes = try JSONEncoder().encode(fields)
        let response: [String: Any] = ["status": status,
            "output": [["type": "reasoning"], ["type": "message", "content": [["type": "output_text", "text": String(decoding: bytes, as: UTF8.self)]]]]]
        return try JSONSerialization.data(withJSONObject: response)
    }

    func testCacheIncludesSenseAndConfiguration() throws {
        func key(_ input: Passage, _ model: String = "mini", _ accent: String = "en-US") throws -> String {
            try input.cacheKey(model: model, accent: accent)
        }
        let animal = Passage(kind: .word, text: "bear", context: "A bear is sleeping.", page: 8)
        XCTAssertNotEqual(try key(word), try key(animal))
        XCTAssertNotEqual(try key(word), try key(word, "other"))
        XCTAssertNotEqual(try key(word), try key(word, "mini", "en-GB"))
        XCTAssertEqual(try key(word), try key(Passage(kind: .word, text: "Bear", context: word.context, page: 19)))
    }

    func testWordRoundTripAndExport() throws {
        let result = try LanguageAPI.decode(envelope(fields), passage: word)
        let saved = try JSONDecoder().decode(LearningResult.self, from: JSONEncoder().encode(result))
        let text = saved.export(context: word.context, book: "Notes", page: word.page)
        XCTAssertEqual(String(data: Data(text.utf8), encoding: .utf8), text)
        for expected in ["Chinese: 承担", "/bɛr/", "/beə/", "Original context: I bear responsibility.", "Page: 8", "Example translation: 我们承担费用。"] {
            XCTAssertTrue(text.contains(expected))
        }
    }

    func testIncompleteMissingAndEmptyResults() throws {
        XCTAssertThrowsError(try LanguageAPI.decode(envelope(fields, status: "incomplete"), passage: word))
        var broken = fields
        broken.removeValue(forKey: "baseWord")
        XCTAssertThrowsError(try LanguageAPI.decode(envelope(broken), passage: word))
        broken["baseWord"] = "   "
        XCTAssertThrowsError(try LanguageAPI.decode(envelope(broken), passage: word))
        XCTAssertThrowsError(try LanguageAPI.decode(Data(), passage: word))
    }

    func testTranslationRetainsExactSource() throws {
        let sentence = Passage(kind: .sentence, text: "I bear responsibility.", context: "", page: 3)
        let data = try envelope(["originalText": "I am responsible.", "chineseTranslation": "我承担责任。"])
        let result = try LanguageAPI.decode(data, passage: sentence)
        XCTAssertEqual(result.title, sentence.text)
        XCTAssertEqual(result.export(context: "", book: "Book", page: 3), "Sentence: I bear responsibility.\nTranslation: 我承担责任。\nSource: Book\nPage: 3")
    }
}

extension LanguageTests {
    func testCredentialWhitespaceAndErrorRedaction() throws {
        let fixture = "fixture-local-only"
        XCTAssertEqual(try Credential.normalized(" \n" + fixture + "\r\n"), fixture)
        XCTAssertThrowsError(try Credential.normalized("first\nsecond"))
        XCTAssertThrowsError(try Credential.normalized("first\u{200B}second"))
        let response = try JSONSerialization.data(withJSONObject: ["error": ["code": "invalid_api_key", "message": "Incorrect key: " + fixture]])
        let failure = LanguageAPI.httpFailure(status: 401, data: response, key: fixture).message
        XCTAssertTrue(failure.contains("401"))
        XCTAssertTrue(failure.contains("invalid_api_key"))
        XCTAssertFalse(failure.contains(fixture))
        XCTAssertTrue(LanguageAPI.httpFailure(status: 503, data: Data(), key: fixture).message.contains("503"))
    }

    func testKeychainCreateUpdateAndRemove() throws {
        let account = "test-" + UUID().uuidString
        defer { try? Credential.save("", account: account) }
        try Credential.save("  fixture-one\r\n", account: account)
        XCTAssertTrue(try Credential.exists(account: account))
        XCTAssertEqual(try Credential.read(account: account), "fixture-one")
        XCTAssertThrowsError(try Credential.save("fixture two", account: account))
        XCTAssertEqual(try Credential.read(account: account), "fixture-one")
        try Credential.save("fixture-two", account: account)
        XCTAssertEqual(try Credential.read(account: account), "fixture-two")
        try Credential.save("", account: account)
        XCTAssertFalse(try Credential.exists(account: account))
    }
}
