import Foundation

// MARK: - Observable view state (owned by Presenter, observed by View)

@Observable
@MainActor
final class CreateSignatureViewState {
    var hasStrokes: Bool = false
    var showSuccess: Bool = false
    var validationMessage: String?
    var errorMessage: String?
    var showErrorAlert: Bool = false
    var clearToken: Int = 0
}

// MARK: - CreateSignaturePresenter

final class CreateSignaturePresenter: CreateSignatureContracts.Presenter, CreateSignatureContracts.InteractorOutput {

    let viewState: CreateSignatureViewState
    var interactor: (any CreateSignatureContracts.Interactor)?
    var router: (any CreateSignatureContracts.Router)?

    init(viewState: CreateSignatureViewState) {
        self.viewState = viewState
    }

    // MARK: CreateSignatureContracts.Presenter

    func viewDidLoad() {}

    func didChangeDrawing(hasStrokes: Bool) {
        Task { @MainActor in
            viewState.hasStrokes = hasStrokes
        }
    }

    func didTapClear() {
        Task { @MainActor in
            viewState.hasStrokes = false
            viewState.validationMessage = nil
            viewState.clearToken &+= 1
        }
    }

    func didTapSave(name: String, imageData: Data) {
        guard viewState.hasStrokes else {
            Task { @MainActor in
                viewState.validationMessage = "Please draw your signature first."
            }
            return
        }
        interactor?.saveSignature(name: name, imageData: imageData)
    }

    func didTapCancel() {
        router?.dismiss()
    }

    // MARK: CreateSignatureContracts.InteractorOutput

    func didSaveSignature() {
        router?.notifySignatureSaved()
        Task { @MainActor in
            viewState.showSuccess = true
            try? await Task.sleep(for: .milliseconds(600))
            router?.dismiss()
        }
    }

    func didFailWithError(_ error: Error) {
        Task { @MainActor in
            viewState.errorMessage = error.localizedDescription
            viewState.showErrorAlert = true
        }
    }
}
