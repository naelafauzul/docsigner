import Foundation

enum CreateSignatureContracts {

    // View → Presenter
    protocol Presenter: AnyObject {
        func viewDidLoad()
        func didChangeDrawing(hasStrokes: Bool)
        func didTapClear()
        func didTapSave(name: String, imageData: Data)
        func didTapCancel()
    }

    // Presenter → Interactor
    protocol Interactor: AnyObject {
        func saveSignature(name: String, imageData: Data)
    }

    // Interactor → Presenter
    protocol InteractorOutput: AnyObject {
        func didSaveSignature()
        func didFailWithError(_ error: Error)
    }

    // Presenter → Router
    protocol Router: AnyObject {
        func dismiss()
        func notifySignatureSaved()
    }
}
