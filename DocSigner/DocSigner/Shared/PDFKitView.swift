import SwiftUI

#if canImport(UIKit)
import PDFKit

// MARK: - PDFKitView

struct PDFKitView: UIViewRepresentable {

    let url: URL
    var onPageChange: ((Int, Int) -> Void)?

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = .clear

        if let document = PDFDocument(url: url) {
            pdfView.document = document
        }

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.pageChanged(_:)),
            name: .PDFViewPageChanged,
            object: pdfView
        )

        DispatchQueue.main.async {
            context.coordinator.notify(pdfView)
        }

        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url,
           let document = PDFDocument(url: url) {
            uiView.document = document
            DispatchQueue.main.async { context.coordinator.notify(uiView) }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onPageChange: onPageChange)
    }

    final class Coordinator: NSObject {
        let onPageChange: ((Int, Int) -> Void)?

        init(onPageChange: ((Int, Int) -> Void)?) {
            self.onPageChange = onPageChange
        }

        @objc func pageChanged(_ note: Notification) {
            guard let pdfView = note.object as? PDFView else { return }
            notify(pdfView)
        }

        func notify(_ pdfView: PDFView) {
            guard let document = pdfView.document,
                  let current = pdfView.currentPage else { return }
            onPageChange?(document.index(for: current) + 1, document.pageCount)
        }
    }
}

// MARK: - PDF thumbnail helpers

enum PDFThumbnailRenderer {

    nonisolated static func generate(from url: URL, size: CGSize) -> UIImage? {
        guard let document = PDFDocument(url: url),
              let page = document.page(at: 0) else { return nil }
        return page.thumbnail(of: size, for: .cropBox)
    }

    nonisolated static func pageCount(of url: URL) -> Int {
        PDFDocument(url: url)?.pageCount ?? 0
    }
}

#endif
