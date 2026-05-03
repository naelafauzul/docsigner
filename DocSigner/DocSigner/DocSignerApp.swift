import SwiftUI

@main
struct DocSignerApp: App {

    @State private var appRouter = AppRouter()

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $appRouter.path) {
                HomeRouter.createModule(appRouter: appRouter)
                    .navigationDestination(for: AppDestination.self) { destination in
                        switch destination {
                        case .signDocument(let document):
                            SignDocumentRouter.createModule(document: document, appRouter: appRouter)
                        case .createSignature:
                            CreateSignatureRouter.createModule(appRouter: appRouter)
                        }
                    }
            }
            .environment(appRouter)
            .tint(Color.accentBlue)
        }
    }
}

// MARK: - App-level navigation

@Observable
final class AppRouter {
    var path = NavigationPath()
    var signaturesVersion: Int = 0
    var documentsVersion: Int = 0

    func push(_ destination: AppDestination) {
        path.append(destination)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path.removeLast(path.count)
    }

    func notifySignaturesChanged() {
        signaturesVersion &+= 1
    }

    func notifyDocumentsChanged() {
        documentsVersion &+= 1
    }
}

enum AppDestination: Hashable {
    case signDocument(Document)
    case createSignature
}

// MARK: - Colour tokens

extension Color {
    static let appBackground = Color("Background")
    static let appSurface    = Color("Surface")
}

// MARK: - Spacing tokens

extension CGFloat {
    static let spacing2: CGFloat  = 8
    static let spacing3: CGFloat  = 12
    static let spacing4: CGFloat  = 16
    static let spacing6: CGFloat  = 24
    static let spacing8: CGFloat  = 32
    static let spacing12: CGFloat = 48
}

// MARK: - Shadow helpers

extension View {
    func cardShadow() -> some View {
        self
            .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
            .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
    }

    func fabShadow() -> some View {
        self.shadow(color: Color.accentBlue.opacity(0.35), radius: 12, x: 0, y: 4)
    }
}
