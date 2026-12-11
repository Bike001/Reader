import XCTest
import PDFKit
import CoreText
@testable import Reader

final class PDFTextTests: XCTestCase {
    func testPointLookupDistinguishesRepeatedWordsAndBlankPaper() throws {
        let data = NSMutableData()
        let consumer = try XCTUnwrap(CGDataConsumer(data: data))
        var bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let graphics = try XCTUnwrap(CGContext(consumer: consumer, mediaBox: &bounds, nil))
        graphics.beginPDFPage(nil)
        let text = NSAttributedString(string: "We bear the cost. A bear sleeps.", attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 18, nil)
        ])
        graphics.textPosition = CGPoint(x: 32, y: 680)
        CTLineDraw(CTLineCreateWithAttributedString(text), graphics)
        graphics.endPDFPage()
        graphics.closePDF()

        let document = try XCTUnwrap(PDFDocument(data: data as Data))
        let page = try XCTUnwrap(document.page(at: 0))
        let source = try XCTUnwrap(page.string) as NSString
        for (range, sentence) in [(source.range(of: "bear"), "We bear the cost."),
                                  (source.range(of: "bear", options: .backwards), "A bear sleeps.")] {
            XCTAssertNotEqual(range.location, NSNotFound)
            let rect = page.characterBounds(at: range.location + 1)
            let hit = try XCTUnwrap(PDFText.word(on: page, at: CGPoint(x: rect.midX, y: rect.midY)))
            XCTAssertEqual(hit.word, "bear")
            XCTAssertEqual(hit.context, sentence)
        }
        XCTAssertNil(PDFText.word(on: page, at: CGPoint(x: 200, y: 200)))
    }
}
