import SwiftUI
import PDFKit

final class ReadingPDFView: PDFView {
    var selectedAction: ((Bool) -> Void)?

    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard currentSelection?.string?.isEmpty == false else { return }
        let translate = UIAction(title: "Translate in Reader") { [weak self] _ in self?.selectedAction?(false) }
        let save = UIAction(title: "Save sentence") { [weak self] _ in self?.selectedAction?(true) }
        builder.insertChild(UIMenu(options: .displayInline, children: [translate, save]), atStartOfMenu: .root)
    }
}

struct PDFCanvas: UIViewRepresentable {
    let view: ReadingPDFView
    let book: Book
    let startPage: Int?
    var lookup: (Passage, Bool) -> Void
    var dismissSelection: () -> Void
    var changedPage: (Int, Bool) -> Void
    var selectionChanged: (Bool) -> Void
    var failed: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> ReadingPDFView {
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.autoScales = true
        guard let doc = PDFDocument(url: book.url) else {
            DispatchQueue.main.async { failed("The local PDF could not be opened.") }
            return view
        }
        view.document = doc
        let coordinator = context.coordinator
        let tap = UITapGestureRecognizer(target: coordinator, action: #selector(Coordinator.tap(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = coordinator
        view.addGestureRecognizer(tap)
        view.selectedAction = { [weak coordinator] save in coordinator?.translate(save) }
        NotificationCenter.default.addObserver(coordinator, selector: #selector(Coordinator.pageChanged), name: .PDFViewPageChanged, object: view)
        NotificationCenter.default.addObserver(coordinator, selector: #selector(Coordinator.selectionChanged), name: .PDFViewSelectionChanged, object: view)
        let initial = startPage ?? book.page
        let x = book.positionX, y = book.positionY
        DispatchQueue.main.async {
            if let page = doc.page(at: initial) {
                if startPage == nil, let x, let y {
                    view.go(to: PDFDestination(page: page, at: CGPoint(x: x, y: y)))
                } else { view.go(to: page) }
            }
            coordinator.pageChanged()
        }
        return view
    }
    func updateUIView(_ uiView: ReadingPDFView, context: Context) { context.coordinator.owner = self }
    static func dismantleUIView(_ uiView: ReadingPDFView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
        uiView.selectedAction = nil
    }

    @MainActor final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var owner: PDFCanvas
        init(_ owner: PDFCanvas) { self.owner = owner }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool {
            if let tap = other as? UITapGestureRecognizer { return tap.numberOfTapsRequired > 1 }
            return other is UILongPressGestureRecognizer
        }

        @objc func pageChanged() {
            let view = owner.view
            guard let page = view.currentPage, let doc = view.document else { return }
            owner.changedPage(doc.index(for: page), page.numberOfCharacters == 0)
        }
        @objc func selectionChanged() { owner.selectionChanged(owner.view.currentSelection?.string?.isEmpty == false) }

        func translate(_ save: Bool) {
            let pdf = owner.view
            guard let selection = pdf.currentSelection, let text = selection.string?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty, let page = selection.pages.first, let doc = pdf.document else { return }
            pdf.highlightedSelections = []
            owner.lookup(Passage(kind: .sentence, text: text, context: "", page: doc.index(for: page) + 1), save)
        }

        @objc func tap(_ gesture: UITapGestureRecognizer) {
            let pdf = owner.view, location = gesture.location(in: owner.view)
            guard let doc = pdf.document, let page = pdf.page(for: location, nearest: false) else {
                owner.dismissSelection()
                return
            }
            let point = pdf.convert(location, to: page)
            guard let hit = PDFText.word(on: page, at: point) else {
                owner.dismissSelection()
                return
            }
            pdf.clearSelection()
            owner.selectionChanged(false)
            hit.selection.color = UIColor(red: 0.96, green: 0.85, blue: 0.54, alpha: 0.65)
            pdf.highlightedSelections = [hit.selection]
            owner.lookup(Passage(kind: .word, text: hit.word, context: hit.context, page: doc.index(for: page) + 1), false)
        }
    }
}
