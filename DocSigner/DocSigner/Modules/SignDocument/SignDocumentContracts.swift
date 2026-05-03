import Foundation

enum SignDocumentContracts {

    // View → Presenter
    protocol Presenter: AnyObject {
        func viewDidLoad()
        func reloadSignatures()
        func didSelectSignature(id: UUID)
        func didDragSignature(placedID: UUID, normX: Double, normY: Double)
        func didRemoveSignature(placedID: UUID)
        func didTapAddSignature()
        func didTapSave()
    }

    // Presenter → Interactor
    protocol Interactor: AnyObject {
        func loadDocument()
        func fetchSignatures()
        func placeSignature(signatureID: UUID, normX: Double, normY: Double, pageIndex: Int)
        func updatePlacedPosition(placedID: UUID, normX: Double, normY: Double)
        func removePlacedSignature(placedID: UUID)
        func saveDocument()
    }

    // Interactor → Presenter
    protocol InteractorOutput: AnyObject {
        func didLoadDocument(_ viewModel: DocumentViewModel)
        func didFetchSignatures(_ signatures: [SignatureViewModel])
        func didUpdateOverlays(_ overlays: [PlacedSignatureOverlay])
        func didSaveDocument()
        func didFailWithError(_ error: Error)
    }

    // Presenter → Router
    protocol Router: AnyObject {
        func navigateToCreateSignature()
        func dismiss()
        func notifyDocumentSaved()
    }
}
