import Foundation

final class HomeInteractor: HomeContracts.Interactor {

    weak var output: (any HomeContracts.InteractorOutput)?

    private let store: any DocumentStoring
    private var documents: [Document] = []

    init(store: any DocumentStoring = DocumentStore.shared) {
        self.store = store
    }

    func fetchDocuments() {
        do {
            documents = try store.loadDocuments()
            output?.didFetchDocuments(documents)
        } catch {
            output?.didFailWithError(error)
        }
    }

    func importDocument(url: URL) {
        do {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            let savedURL = try store.importPDF(from: url)
            let document = Document(
                name: url.deletingPathExtension().lastPathComponent,
                fileURL: savedURL
            )
            try store.updateDocument(document)
            documents.append(document)
            output?.didImportDocument(document)
        } catch {
            output?.didFailWithError(error)
        }
    }

    func deleteDocument(at index: Int) {
        guard documents.indices.contains(index) else { return }
        let document = documents[index]
        do {
            try store.deleteDocument(document)
            documents.remove(at: index)
            output?.didDeleteDocumentAtIndex(index)
        } catch {
            output?.didFailWithError(error)
        }
    }
}
