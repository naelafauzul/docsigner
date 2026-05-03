import Foundation
import SwiftData

// MARK: - Entities (DTOs used across Interactor/Presenter — never imported by View)

struct Document: Identifiable, Hashable {
    let id: UUID
    var name: String
    var fileURL: URL
    var createdAt: Date
    var isSigned: Bool
    var placedSignatures: [PlacedSignature]

    init(
        id: UUID = UUID(),
        name: String,
        fileURL: URL,
        createdAt: Date = Date(),
        isSigned: Bool = false,
        placedSignatures: [PlacedSignature] = []
    ) {
        self.id = id
        self.name = name
        self.fileURL = fileURL
        self.createdAt = createdAt
        self.isSigned = isSigned
        self.placedSignatures = placedSignatures
    }
}

struct Signature: Identifiable, Hashable {
    let id: UUID
    var name: String
    var createdAt: Date
    var imageData: Data

    init(id: UUID = UUID(), name: String, createdAt: Date = Date(), imageData: Data) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.imageData = imageData
    }
}

struct PlacedSignature: Identifiable, Hashable {
    let id: UUID
    let signatureID: UUID
    var normalizedX: Double
    var normalizedY: Double
    var pageIndex: Int

    init(
        id: UUID = UUID(),
        signatureID: UUID,
        normalizedX: Double,
        normalizedY: Double,
        pageIndex: Int
    ) {
        self.id = id
        self.signatureID = signatureID
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.pageIndex = pageIndex
    }
}

// MARK: - SwiftData persistence models (Service layer only)

@Model
final class StoredDocument {
    @Attribute(.unique) var id: UUID
    var name: String
    var fileURLString: String
    var createdAt: Date
    var isSigned: Bool
    @Relationship(deleteRule: .cascade, inverse: \StoredPlacedSignature.document)
    var placedSignatures: [StoredPlacedSignature]

    init(
        id: UUID,
        name: String,
        fileURL: URL,
        createdAt: Date,
        isSigned: Bool,
        placedSignatures: [StoredPlacedSignature] = []
    ) {
        self.id = id
        self.name = name
        self.fileURLString = fileURL.absoluteString
        self.createdAt = createdAt
        self.isSigned = isSigned
        self.placedSignatures = placedSignatures
    }

    func toDTO() -> Document {
        Document(
            id: id,
            name: name,
            fileURL: URL(string: fileURLString) ?? URL(fileURLWithPath: fileURLString),
            createdAt: createdAt,
            isSigned: isSigned,
            placedSignatures: placedSignatures.map { $0.toDTO() }
        )
    }
}

@Model
final class StoredSignature {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    var imageData: Data

    init(id: UUID, name: String, createdAt: Date, imageData: Data) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.imageData = imageData
    }

    func toDTO() -> Signature {
        Signature(id: id, name: name, createdAt: createdAt, imageData: imageData)
    }
}

@Model
final class StoredPlacedSignature {
    @Attribute(.unique) var id: UUID
    var signatureID: UUID
    var normalizedX: Double
    var normalizedY: Double
    var pageIndex: Int
    var document: StoredDocument?

    init(
        id: UUID,
        signatureID: UUID,
        normalizedX: Double,
        normalizedY: Double,
        pageIndex: Int
    ) {
        self.id = id
        self.signatureID = signatureID
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.pageIndex = pageIndex
    }

    func toDTO() -> PlacedSignature {
        PlacedSignature(
            id: id,
            signatureID: signatureID,
            normalizedX: normalizedX,
            normalizedY: normalizedY,
            pageIndex: pageIndex
        )
    }
}

// MARK: - ViewModels (display-ready, safe to use in Views)

struct DocumentViewModel: Identifiable, Hashable {
    let id: UUID
    let displayName: String
    let dateString: String
    let isSigned: Bool
    let iconName: String

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    init(from document: Document) {
        self.id          = document.id
        self.displayName = document.name
        self.dateString  = Self.dateFormatter.string(from: document.createdAt)
        self.isSigned    = document.isSigned
        self.iconName    = "doc.richtext.fill"
    }
}

struct SignatureViewModel: Identifiable, Hashable {
    let id: UUID
    let displayName: String
    let imageData: Data

    init(from signature: Signature) {
        self.id          = signature.id
        self.displayName = signature.name
        self.imageData   = signature.imageData
    }
}

struct PlacedSignatureOverlay: Identifiable, Equatable {
    let id: UUID
    let imageData: Data
    let normX: Double
    let normY: Double
    let pageIndex: Int
}
