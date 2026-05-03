import Foundation

// MARK: - Observable view state (owned by Presenter, observed by View)

@Observable
@MainActor
final class HomeViewState {
    var documents: [DocumentViewModel] = []
    var isEmpty: Bool = false
    var showFilePicker: Bool = false
    var errorMessage: String?
    var showErrorAlert: Bool = false

    var signedCount: Int { documents.filter(\.isSigned).count }
    var draftCount: Int { documents.filter { !$0.isSigned }.count }
}

// MARK: - HomePresenter

final class HomePresenter: HomeContracts.Presenter, HomeContracts.InteractorOutput {

    let viewState: HomeViewState
    var interactor: (any HomeContracts.Interactor)?
    var router: (any HomeContracts.Router)?

    private var rawDocuments: [Document] = []

    init(viewState: HomeViewState) {
        self.viewState = viewState
    }

    // MARK: HomeContracts.Presenter

    func viewDidLoad() {
        interactor?.fetchDocuments()
    }

    func didTapAddDocument() {
        Task { @MainActor in
            viewState.showFilePicker = true
        }
    }

    func didImportFile(url: URL) {
        interactor?.importDocument(url: url)
    }

    func didSelectDocument(at index: Int) {
        guard rawDocuments.indices.contains(index) else { return }
        router?.navigateToSignDocument(document: rawDocuments[index])
    }

    func didDeleteDocument(at index: Int) {
        interactor?.deleteDocument(at: index)
    }

    // MARK: HomeContracts.InteractorOutput

    func didFetchDocuments(_ documents: [Document]) {
        rawDocuments = documents
        let viewModels = documents.map(DocumentViewModel.init(from:))
        Task { @MainActor in
            viewState.documents = viewModels
            viewState.isEmpty = viewModels.isEmpty
        }
    }

    func didImportDocument(_ document: Document) {
        rawDocuments.append(document)
        let viewModel = DocumentViewModel(from: document)
        Task { @MainActor in
            viewState.documents.append(viewModel)
            viewState.isEmpty = false
        }
        router?.navigateToSignDocument(document: document)
    }

    func didDeleteDocumentAtIndex(_ index: Int) {
        guard rawDocuments.indices.contains(index) else { return }
        rawDocuments.remove(at: index)
        Task { @MainActor in
            if viewState.documents.indices.contains(index) {
                viewState.documents.remove(at: index)
            }
            viewState.isEmpty = viewState.documents.isEmpty
        }
    }

    func didFailWithError(_ error: Error) {
        Task { @MainActor in
            viewState.errorMessage = error.localizedDescription
            viewState.showErrorAlert = true
        }
    }
}
