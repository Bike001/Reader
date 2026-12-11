import PDFKit
import NaturalLanguage

enum PDFText {
    struct Hit {
        let word: String
        let context: String
        let selection: PDFSelection
    }

    static func word(on page: PDFPage, at point: CGPoint) -> Hit? {
        if let annotation = page.annotation(at: point),
           annotation.action != nil || ["Widget", "Link"].contains(annotation.type ?? "") { return nil }
        let index = page.characterIndex(at: point)
        guard index >= 0, index < page.numberOfCharacters,
              page.characterBounds(at: index).insetBy(dx: -0.5, dy: -0.5).contains(point),
              let selection = page.selectionForWord(at: point), selection.bounds(for: page).contains(point),
              let original = selection.string, let text = page.string else { return nil }
        let word = original.trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
        guard word.range(of: #"^\p{Latin}[\p{Latin}\p{M}]*(?:['’‐-]\p{Latin}[\p{Latin}\p{M}]*)*$"#, options: .regularExpression) != nil else { return nil }
        return Hit(word: word, context: context(in: text, at: index), selection: selection)
    }

    static func context(in text: String, at offset: Int) -> String {
        let source = text as NSString
        guard offset < source.length else { return "" }
        let start = max(0, offset - 450), end = min(source.length, offset + 450)
        let nearby = source.substring(with: NSRange(location: start, length: end - start))
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = nearby
        let index = String.Index(utf16Offset: offset - start, in: nearby)
        let range = tokenizer.tokenRange(at: index)
        return String(nearby[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
