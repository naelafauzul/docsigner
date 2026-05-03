import SwiftUI

final class SignDocumentRouter: SignDocumentContracts.Router {

    weak var appRouter: AppRouter?

    @MainActor
    static func createModule(document: Document, appRouter: AppRouter? = nil) -> some View {
        SignDocumentModuleHost(document: document, appRouter: appRouter)
    }

    func navigateToCreateSignature() {
        appRouter?.push(.createSignature)
    }

    func dismiss() {
        appRouter?.pop()
    }

    func notifyDocumentSaved() {
        appRouter?.notifyDocumentsChanged()
    }
}

// MARK: - Module Host

private struct SignDocumentModuleHost: View {
    @State private var module: SignDocumentModule

    init(document: Document, appRouter: AppRouter?) {
        _module = State(wrappedValue: SignDocumentModule.make(document: document, appRouter: appRouter))
    }

    var body: some View {
        SignDocumentView(
            presenter: module.presenter,
            viewState: module.viewState,
            documentURL: module.documentURL
        )
    }
}

@MainActor
private struct SignDocumentModule {
    let viewState: SignDocumentViewState
    let presenter: SignDocumentPresenter
    let documentURL: URL

    static func make(document: Document, appRouter: AppRouter?) -> SignDocumentModule {
        let viewState  = SignDocumentViewState()
        let interactor = SignDocumentInteractor(document: document)
        let presenter  = SignDocumentPresenter(viewState: viewState)
        let router     = SignDocumentRouter()

        router.appRouter     = appRouter
        presenter.interactor = interactor
        presenter.router     = router
        interactor.output    = presenter

        return SignDocumentModule(
            viewState: viewState,
            presenter: presenter,
            documentURL: document.fileURL
        )
    }
}
