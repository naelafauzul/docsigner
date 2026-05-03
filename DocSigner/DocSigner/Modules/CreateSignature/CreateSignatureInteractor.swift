import Foundation

final class CreateSignatureInteractor: CreateSignatureContracts.Interactor {

    weak var output: (any CreateSignatureContracts.InteractorOutput)?

    private let store: any DocumentStoring

    init(store: any DocumentStoring = DocumentStore.shared) {
        self.store = store
    }

    func saveSignature(name: String, imageData: Data) {
        let resolvedName = name.trimmingCharacters(in: .whitespaces).isEmpty
            ? "Signature \(shortDate())"
            : name
        let signature = Signature(name: resolvedName, imageData: imageData)
        do {
            try store.saveSignature(signature)
            output?.didSaveSignature()
        } catch {
            output?.didFailWithError(error)
        }
    }

    private func shortDate() -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: Date())
    }
}
