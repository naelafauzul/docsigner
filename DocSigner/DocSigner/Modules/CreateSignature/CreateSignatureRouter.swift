import SwiftUI

final class CreateSignatureRouter: CreateSignatureContracts.Router {

    weak var appRouter: AppRouter?

    @MainActor
    static func createModule(appRouter: AppRouter? = nil) -> some View {
        CreateSignatureModuleHost(appRouter: appRouter)
    }

    func dismiss() {
        appRouter?.pop()
    }

    func notifySignatureSaved() {
        appRouter?.notifySignaturesChanged()
    }
}

// MARK: - Module Host

private struct CreateSignatureModuleHost: View {
    @State private var module: CreateSignatureModule

    init(appRouter: AppRouter?) {
        _module = State(wrappedValue: CreateSignatureModule.make(appRouter: appRouter))
    }

    var body: some View {
        CreateSignatureView(presenter: module.presenter, viewState: module.viewState)
    }
}

@MainActor
private struct CreateSignatureModule {
    let viewState: CreateSignatureViewState
    let presenter: CreateSignaturePresenter

    static func make(appRouter: AppRouter?) -> CreateSignatureModule {
        let viewState  = CreateSignatureViewState()
        let interactor = CreateSignatureInteractor()
        let presenter  = CreateSignaturePresenter(viewState: viewState)
        let router     = CreateSignatureRouter()

        router.appRouter     = appRouter
        presenter.interactor = interactor
        presenter.router     = router
        interactor.output    = presenter

        return CreateSignatureModule(viewState: viewState, presenter: presenter)
    }
}
