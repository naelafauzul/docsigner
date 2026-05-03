import Foundation

enum HomeContracts {

    // View → Presenter
    protocol Presenter: AnyObject {
        func viewDidLoad()
        func didTapAddDocument()
        func didSelectDocument(at index: Int)
        func didDeleteDocument(at index: Int)
        func didImportFile(url: URL)
    }

    // Presenter → Interactor
    protocol Interactor: AnyObject {
        func fetchDocuments()
        func importDocument(url: URL)
        func deleteDocument(at index: Int)
    }

    // Interactor → Presenter
    protocol InteractorOutput: AnyObject {
        func didFetchDocuments(_ documents: [Document])
        func didImportDocument(_ document: Document)
        func didDeleteDocumentAtIndex(_ index: Int)
        func didFailWithError(_ error: Error)
    }

    // Presenter → Router
    protocol Router: AnyObject {
        func navigateToSignDocument(document: Document)
    }
}
