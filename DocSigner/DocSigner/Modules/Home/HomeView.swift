import SwiftUI
internal import UniformTypeIdentifiers

struct HomeView: View {

    let presenter: any HomeContracts.Presenter
    @Bindable var viewState: HomeViewState

    @Environment(AppRouter.self) private var appRouter

    var body: some View {
        Group {
            if viewState.isEmpty {
                ContentUnavailableView(
                    "No Documents",
                    systemImage: "doc.richtext",
                    description: Text("Tap + to import a PDF.")
                )
            } else {
                documentList
            }
        }
        .navigationTitle("Documents")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    presenter.didTapAddDocument()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add document")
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
        .fileImporter(
            isPresented: $viewState.showFilePicker,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    presenter.didImportFile(url: url)
                }
            case .failure:
                break
            }
        }
        .onAppear { presenter.viewDidLoad() }
        .onChange(of: appRouter.documentsVersion) { _, _ in
            presenter.viewDidLoad()
        }
    }

    private var documentList: some View {
        List {
            ForEach(Array(viewState.documents.enumerated()), id: \.element.id) { index, doc in
                Button {
                    presenter.didSelectDocument(at: index)
                } label: {
                    DocumentRow(viewModel: doc)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        presenter.didDeleteDocument(at: index)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - DocumentRow (native Label-style)

private struct DocumentRow: View {
    let viewModel: DocumentViewModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: viewModel.isSigned ? "checkmark.seal.fill" : "doc.text")
                .font(.title2)
                .foregroundStyle(viewModel.isSigned ? .green : .blue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.displayName)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(viewModel.dateString)
                    Text("•")
                    Text(viewModel.isSigned ? "Signed" : "Draft")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(viewModel.displayName), \(viewModel.dateString), \(viewModel.isSigned ? "signed" : "draft")")
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    NavigationStack {
        HomeView(presenter: PreviewHomePresenter(), viewState: HomeViewState())
            .environment(AppRouter())
    }
}

private final class PreviewHomePresenter: HomeContracts.Presenter {
    func viewDidLoad() {}
    func didTapAddDocument() {}
    func didSelectDocument(at index: Int) {}
    func didDeleteDocument(at index: Int) {}
    func didImportFile(url: URL) {}
}
#endif
