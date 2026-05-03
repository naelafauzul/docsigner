import SwiftUI

final class HomeRouter: HomeContracts.Router {

    weak var appRouter: AppRouter?

    @MainActor
    static func createModule(appRouter: AppRouter? = nil) -> some View {
        HomeModuleHost(appRouter: appRouter)
    }

    func navigateToSignDocument(document: Document) {
        appRouter?.push(.signDocument(document))
    }
}

// MARK: - Module Host (caches module instance via @State so presenter & view share the same viewState)

private struct HomeModuleHost: View {
    @State private var module: HomeModule

    init(appRouter: AppRouter?) {
        _module = State(wrappedValue: HomeModule.make(appRouter: appRouter))
    }

    var body: some View {
        HomeView(presenter: module.presenter, viewState: module.viewState)
    }
}

@MainActor
private struct HomeModule {
    let viewState: HomeViewState
    let presenter: HomePresenter

    static func make(appRouter: AppRouter?) -> HomeModule {
        let viewState  = HomeViewState()
        let interactor = HomeInteractor()
        let presenter  = HomePresenter(viewState: viewState)
        let router     = HomeRouter()

        router.appRouter     = appRouter
        presenter.interactor = interactor
        presenter.router     = router
        interactor.output    = presenter

        return HomeModule(viewState: viewState, presenter: presenter)
    }
}
