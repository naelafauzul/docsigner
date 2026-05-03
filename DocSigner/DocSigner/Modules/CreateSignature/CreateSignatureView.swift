import SwiftUI
import PencilKit

struct CreateSignatureView: View {

    let presenter: any CreateSignatureContracts.Presenter
    @Bindable var viewState: CreateSignatureViewState

    @State private var canvasView = PKCanvasView()
    @State private var signatureName = ""

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 24) {
                nameField
                canvasCard
                CanvasToolbar(
                    canvasView: canvasView,
                    onClear: { presenter.didTapClear() },
                    onSave: {
                        guard let data = canvasView.snapshotPNG() else { return }
                        presenter.didTapSave(name: signatureName, imageData: data)
                    },
                    saveDisabled: !viewState.hasStrokes
                )
                Spacer()
            }
            .padding(.top, 24)

            if viewState.showSuccess {
                successOverlay
            }
        }
        .navigationTitle("New Signature")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") { presenter.didTapCancel() }
            }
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
        .onChange(of: viewState.clearToken) { _, _ in
            canvasView.drawing = PKDrawing()
        }
    }

    // MARK: Subviews

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Label (optional)")
                .font(.subheadline)
                .foregroundStyle(.primary)

            TextField("e.g. Full Name, Initials…", text: $signatureName)
                .textFieldStyle(.roundedBorder)
        }
        .padding(.horizontal, 16)
    }

    private var canvasCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Draw your signature")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemBackground))

                if !viewState.hasStrokes {
                    Text("Sign here")
                        .font(.title3)
                        .foregroundStyle(.secondary.opacity(0.4))
                        .allowsHitTesting(false)
                }

                SignatureCanvas(canvasView: $canvasView) { strokes in
                    presenter.didChangeDrawing(hasStrokes: strokes)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(height: 220)
            .padding(.horizontal, 16)

            if let msg = viewState.validationMessage {
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 16)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewState.validationMessage)
    }

    private var successOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("Signature Saved!")
                .font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).opacity(0.92))
        .transition(.opacity)
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    NavigationStack {
        CreateSignatureView(
            presenter: PreviewCreateSignaturePresenter(),
            viewState: CreateSignatureViewState()
        )
        .environment(AppRouter())
    }
}

private final class PreviewCreateSignaturePresenter: CreateSignatureContracts.Presenter {
    func viewDidLoad() {}
    func didChangeDrawing(hasStrokes: Bool) {}
    func didTapClear() {}
    func didTapSave(name: String, imageData: Data) {}
    func didTapCancel() {}
}
#endif
