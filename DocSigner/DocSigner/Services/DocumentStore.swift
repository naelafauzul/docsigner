import Foundation
import SwiftData

// MARK: - DocumentStoring protocol (injected into Interactors)

protocol DocumentStoring {
    func loadDocuments() throws -> [Document]
    func importPDF(from sourceURL: URL) throws -> URL
    func updateDocument(_ document: Document) throws
    func deleteDocument(_ document: Document) throws
    func loadSignatures() throws -> [Signature]
    func saveSignature(_ signature: Signature) throws
    func deleteSignature(id: UUID) throws
}

// MARK: - DocumentStore (SwiftData-backed)

final class DocumentStore: DocumentStoring, @unchecked Sendable {

    static let shared = DocumentStore()

    private let container: ModelContainer
    private let fileManager = FileManager.default

    private lazy var baseURL: URL = {
        fileManager
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DocSigner", isDirectory: true)
    }()

    private lazy var pdfsDirectory = baseURL.appendingPathComponent("PDFs", isDirectory: true)

    private init() {
        let schema = Schema([
            StoredDocument.self,
            StoredSignature.self,
            StoredPlacedSignature.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            self.container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create SwiftData ModelContainer: \(error)")
        }
        createDirectoriesIfNeeded()
    }

    // MARK: Documents

    func loadDocuments() throws -> [Document] {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<StoredDocument>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let stored = try context.fetch(descriptor)
        return stored.map { $0.toDTO() }
    }

    func importPDF(from sourceURL: URL) throws -> URL {
        let destination = pdfsDirectory.appendingPathComponent(
            sourceURL.lastPathComponent.sanitisedFilename()
        )
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }
        try fileManager.copyItem(at: sourceURL, to: destination)
        return destination
    }

    func updateDocument(_ document: Document) throws {
        let context = ModelContext(container)
        let id = document.id
        let descriptor = FetchDescriptor<StoredDocument>(
            predicate: #Predicate { $0.id == id }
        )

        if let existing = try context.fetch(descriptor).first {
            existing.name = document.name
            existing.fileURLString = document.fileURL.absoluteString
            existing.isSigned = document.isSigned

            for old in existing.placedSignatures {
                context.delete(old)
            }
            existing.placedSignatures = document.placedSignatures.map { ps in
                StoredPlacedSignature(
                    id: ps.id,
                    signatureID: ps.signatureID,
                    normalizedX: ps.normalizedX,
                    normalizedY: ps.normalizedY,
                    pageIndex: ps.pageIndex
                )
            }
        } else {
            let stored = StoredDocument(
                id: document.id,
                name: document.name,
                fileURL: document.fileURL,
                createdAt: document.createdAt,
                isSigned: document.isSigned,
                placedSignatures: document.placedSignatures.map { ps in
                    StoredPlacedSignature(
                        id: ps.id,
                        signatureID: ps.signatureID,
                        normalizedX: ps.normalizedX,
                        normalizedY: ps.normalizedY,
                        pageIndex: ps.pageIndex
                    )
                }
            )
            context.insert(stored)
        }
        try context.save()
    }

    func deleteDocument(_ document: Document) throws {
        let context = ModelContext(container)
        let id = document.id
        let descriptor = FetchDescriptor<StoredDocument>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
        }
        if fileManager.fileExists(atPath: document.fileURL.path) {
            try fileManager.removeItem(at: document.fileURL)
        }
    }

    // MARK: Signatures

    func loadSignatures() throws -> [Signature] {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<StoredSignature>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let stored = try context.fetch(descriptor)
        return stored.map { $0.toDTO() }
    }

    func saveSignature(_ signature: Signature) throws {
        let context = ModelContext(container)
        let stored = StoredSignature(
            id: signature.id,
            name: signature.name,
            createdAt: signature.createdAt,
            imageData: signature.imageData
        )
        context.insert(stored)
        try context.save()
    }

    func deleteSignature(id: UUID) throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<StoredSignature>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
        }
    }

    // MARK: Private

    private func createDirectoriesIfNeeded() {
        [baseURL, pdfsDirectory].forEach { url in
            guard !fileManager.fileExists(atPath: url.path) else { return }
            try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }
}

// MARK: - String helper

private extension String {
    func sanitisedFilename() -> String {
        let allowed = CharacterSet.alphanumerics.union(.init(charactersIn: "-_."))
        return components(separatedBy: allowed.inverted).joined(separator: "_")
    }
}
