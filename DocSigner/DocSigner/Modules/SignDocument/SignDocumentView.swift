import SwiftUI

struct SignDocumentView: View {

    let presenter: any SignDocumentContracts.Presenter
    @Bindable var viewState: SignDocumentViewState
    let documentURL: URL

    @Environment(AppRouter.self) private var appRouter

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                pdfLayer
                signatureBar
            }
        }
        .navigationTitle(viewState.documentName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") { presenter.didTapSave() }
                    .font(.headline)
                    .foregroundStyle(Color.accentBlue)
                    .accessibilityLabel("Save signed document")
            }
        }
        .overlay(alignment: .top) {
            if viewState.showSaveBanner { saveBanner }
        }
        .alert(
            "Error",
            isPresented: $viewState.showErrorAlert,
            presenting: viewState.errorMessage
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { msg in
            Text(msg)
        }
        .onAppear { presenter.viewDidLoad() }
        .onChange(of: appRouter.signaturesVersion) { _, _ in
            presenter.reloadSignatures()
        }
    }

    // MARK: Subviews

    private var pdfLayer: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                PDFKitView(url: documentURL)

                ForEach(viewState.overlays) { overlay in
                    DraggableSignatureOverlay(
                        overlay: overlay,
                        containerSize: geo.size,
                        onMove: { newX, newY in
                            presenter.didDragSignature(placedID: overlay.id, normX: newX, normY: newY)
                        },
                        onRemove: {
                            presenter.didRemoveSignature(placedID: overlay.id)
                        }
                    )
                }
            }
        }
    }

    private var signatureBar: some View {
        VStack(spacing: 0) {
            Divider()

            if viewState.signatures.isEmpty {
                emptyHint
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: .spacing3) {
                    ForEach(viewState.signatures) { sig in
                        SignatureTile(
                            viewModel: sig,
                            isSelected: sig.id == viewState.selectedSignatureID
                        )
                        .onTapGesture {
                            presenter.didSelectSignature(id: sig.id)
                        }
                    }

                    Button {
                        presenter.didTapAddSignature()
                    } label: {
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                            .foregroundStyle(Color.accentBlue)
                            .frame(width: 72, height: 72)
                            .overlay {
                                Image(systemName: "plus")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(Color.accentBlue)
                            }
                    }
                    .accessibilityLabel("Create new signature")
                }
                .padding(.horizontal, .spacing4)
                .padding(.vertical, .spacing3)
            }
            .frame(height: 104)
            .background(Color.appSurface)
        }
    }

    private var emptyHint: some View {
        Text("Tap a signature to drop it on the document, then drag to reposition")
            .font(.caption)
            .foregroundStyle(Color.textSecondary)
            .padding(.horizontal, .spacing4)
            .padding(.top, .spacing2)
    }

    private var saveBanner: some View {
        HStack(spacing: .spacing2) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text("Document saved").font(.subheadline).fontWeight(.medium)
        }
        .padding(.horizontal, .spacing4)
        .padding(.vertical, .spacing3)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .cardShadow()
        .padding(.top, .spacing3)
        .transition(.move(edge: .top).combined(with: .opacity))
        .task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { viewState.showSaveBanner = false }
        }
    }
}

// MARK: - DraggableSignatureOverlay

private struct DraggableSignatureOverlay: View {
    let overlay: PlacedSignatureOverlay
    let containerSize: CGSize
    let onMove: (Double, Double) -> Void
    let onRemove: () -> Void

    private static let signatureSize = CGSize(width: 160, height: 64)

    @State private var dragTranslation: CGSize = .zero
    @State private var isDragging: Bool = false

    private var basePosition: CGPoint {
        CGPoint(
            x: overlay.normX * containerSize.width,
            y: overlay.normY * containerSize.height
        )
    }

    private var currentPosition: CGPoint {
        CGPoint(
            x: basePosition.x + dragTranslation.width,
            y: basePosition.y + dragTranslation.height
        )
    }

    var body: some View {
        Group {
            if let img = UIImage(data: overlay.imageData) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Self.signatureSize.width, height: Self.signatureSize.height)
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.appSurface.opacity(isDragging ? 0.85 : 0.001))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        isDragging ? Color.accentBlue : Color.clear,
                                        style: StrokeStyle(lineWidth: 1.5, dash: [4])
                                    )
                            }
                    )
            } else {
                EmptyView()
            }
        }
        .scaleEffect(isDragging ? 1.05 : 1.0)
        .shadow(color: .black.opacity(isDragging ? 0.18 : 0.0), radius: 8, y: 4)
        .position(currentPosition)
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { value in
                    if !isDragging {
                        withAnimation(.interactiveSpring(response: 0.2)) { isDragging = true }
                    }
                    dragTranslation = value.translation
                }
                .onEnded { value in
                    let proposed = CGPoint(
                        x: basePosition.x + value.translation.width,
                        y: basePosition.y + value.translation.height
                    )
                    let newNormX = clampedNorm(proposed.x / max(containerSize.width, 1))
                    let newNormY = clampedNorm(proposed.y / max(containerSize.height, 1))
                    dragTranslation = .zero
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        isDragging = false
                    }
                    onMove(newNormX, newNormY)
                }
        )
        .contextMenu {
            Button(role: .destructive, action: onRemove) {
                Label("Remove signature", systemImage: "trash")
            }
        }
        .accessibilityLabel("Placed signature")
        .accessibilityHint("Drag to reposition. Long press for options.")
    }

    private func clampedNorm(_ value: CGFloat) -> Double {
        Double(min(max(value, 0), 1))
    }
}

// MARK: - SignatureTile

private struct SignatureTile: View {
    let viewModel: SignatureViewModel
    let isSelected: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .strokeBorder(isSelected ? Color.accentBlue : Color.appBorder, lineWidth: isSelected ? 2 : 1)
            .frame(width: 72, height: 72)
            .background(Color.appSurface.clipShape(RoundedRectangle(cornerRadius: 10)))
            .overlay {
                if let img = UIImage(data: viewModel.imageData) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                }
            }
            .accessibilityLabel(viewModel.displayName)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    NavigationStack {
        SignDocumentView(
            presenter: PreviewSignDocumentPresenter(),
            viewState: SignDocumentViewState(),
            documentURL: URL(fileURLWithPath: "/dev/null")
        )
        .environment(AppRouter())
    }
}

private final class PreviewSignDocumentPresenter: SignDocumentContracts.Presenter {
    func viewDidLoad() {}
    func reloadSignatures() {}
    func didSelectSignature(id: UUID) {}
    func didDragSignature(placedID: UUID, normX: Double, normY: Double) {}
    func didRemoveSignature(placedID: UUID) {}
    func didTapAddSignature() {}
    func didTapSave() {}
}
#endif
