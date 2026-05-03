import Foundation

// MARK: - Observable view state (owned by Presenter, observed by View)

@Observable
@MainActor
final class SignDocumentViewState {
    var documentName: String = "Sign Document"
    var signatures: [SignatureViewModel] = []
    var selectedSignatureID: UUID?
    var overlays: [PlacedSignatureOverlay] = []
    var showSaveBanner: Bool = false
    var errorMessage: String?
    var showErrorAlert: Bool = false
}

// MARK: - SignDocumentPresenter

final class SignDocumentPresenter: SignDocumentContracts.Presenter, SignDocumentContracts.InteractorOutput {

    let viewState: SignDocumentViewState
    var interactor: (any SignDocumentContracts.Interactor)?
    var router: (any SignDocumentContracts.Router)?

    init(viewState: SignDocumentViewState) {
        self.viewState = viewState
    }

    // MARK: SignDocumentContracts.Presenter

    func viewDidLoad() {
        interactor?.loadDocument()
    }

    func reloadSignatures() {
        interactor?.fetchSignatures()
    }

    func didSelectSignature(id: UUID) {
        Task { @MainActor in
            viewState.selectedSignatureID = id
        }
        // Default placement: horizontally centered, slightly above middle so user sees it land.
        interactor?.placeSignature(
            signatureID: id,
            normX: 0.5,
            normY: 0.4,
            pageIndex: 0
        )
    }

    func didDragSignature(placedID: UUID, normX: Double, normY: Double) {
        interactor?.updatePlacedPosition(placedID: placedID, normX: normX, normY: normY)
    }

    func didRemoveSignature(placedID: UUID) {
        interactor?.removePlacedSignature(placedID: placedID)
    }

    func didTapAddSignature() {
        router?.navigateToCreateSignature()
    }

    func didTapSave() {
        interactor?.saveDocument()
    }

    // MARK: SignDocumentContracts.InteractorOutput

    func didLoadDocument(_ viewModel: DocumentViewModel) {
        Task { @MainActor in
            viewState.documentName = viewModel.displayName
        }
    }

    func didFetchSignatures(_ signatures: [SignatureViewModel]) {
        Task { @MainActor in
            viewState.signatures = signatures
            if let selected = viewState.selectedSignatureID,
               !signatures.contains(where: { $0.id == selected }) {
                viewState.selectedSignatureID = nil
            }
        }
    }

    func didUpdateOverlays(_ overlays: [PlacedSignatureOverlay]) {
        Task { @MainActor in
            viewState.overlays = overlays
        }
    }

    func didSaveDocument() {
        router?.notifyDocumentSaved()
        Task { @MainActor in
            viewState.showSaveBanner = true
        }
    }

    func didFailWithError(_ error: Error) {
        Task { @MainActor in
            viewState.errorMessage = error.localizedDescription
            viewState.showErrorAlert = true
        }
    }
}
