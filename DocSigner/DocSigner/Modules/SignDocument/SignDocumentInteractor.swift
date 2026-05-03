import Foundation

final class SignDocumentInteractor: SignDocumentContracts.Interactor {

    weak var output: (any SignDocumentContracts.InteractorOutput)?

    private let store: any DocumentStoring
    private var document: Document
    private var signatures: [Signature] = []

    init(document: Document, store: any DocumentStoring = DocumentStore.shared) {
        self.document = document
        self.store    = store
    }

    func loadDocument() {
        output?.didLoadDocument(DocumentViewModel(from: document))
        fetchSignatures()
        publishOverlays()
    }

    func fetchSignatures() {
        do {
            signatures = try store.loadSignatures()
            output?.didFetchSignatures(signatures.map(SignatureViewModel.init(from:)))
            publishOverlays()
        } catch {
            output?.didFailWithError(error)
        }
    }

    func placeSignature(signatureID: UUID, normX: Double, normY: Double, pageIndex: Int) {
        guard signatures.contains(where: { $0.id == signatureID }) else { return }

        let placed = PlacedSignature(
            signatureID: signatureID,
            normalizedX: normX,
            normalizedY: normY,
            pageIndex: pageIndex
        )
        document.placedSignatures.append(placed)
        document.isSigned = true
        publishOverlays()
    }

    func updatePlacedPosition(placedID: UUID, normX: Double, normY: Double) {
        guard let idx = document.placedSignatures.firstIndex(where: { $0.id == placedID }) else { return }
        document.placedSignatures[idx].normalizedX = normX
        document.placedSignatures[idx].normalizedY = normY
        publishOverlays()
    }

    func removePlacedSignature(placedID: UUID) {
        document.placedSignatures.removeAll { $0.id == placedID }
        if document.placedSignatures.isEmpty {
            document.isSigned = false
        }
        publishOverlays()
    }

    func saveDocument() {
        do {
            try store.updateDocument(document)
            output?.didSaveDocument()
        } catch {
            output?.didFailWithError(error)
        }
    }

    // MARK: Private

    private func publishOverlays() {
        let overlays = document.placedSignatures.compactMap { ps -> PlacedSignatureOverlay? in
            guard let sig = signatures.first(where: { $0.id == ps.signatureID }) else { return nil }
            return PlacedSignatureOverlay(
                id: ps.id,
                imageData: sig.imageData,
                normX: ps.normalizedX,
                normY: ps.normalizedY,
                pageIndex: ps.pageIndex
            )
        }
        output?.didUpdateOverlays(overlays)
    }
}
