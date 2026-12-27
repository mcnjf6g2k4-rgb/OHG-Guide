import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct BrowserView: View {
    let fallbackTitle: String
    @ObservedObject var model: BrowserModel
    @EnvironmentObject private var bookmarks: BookmarkStore

    private var pageTitle: String {
        guard let title = model.title, !title.isEmpty else { return fallbackTitle }
        return Site.shortTitle(title)
    }

    private var isBookmarked: Bool {
        bookmarks.contains(model.currentURL)
    }

    var body: some View {
        WebView(webView: model.webView)
            .overlay(alignment: .top) {
                if model.isLoading {
                    ProgressView(value: model.progress)
                        .progressViewStyle(.linear)
                }
            }
            .overlay {
                if let message = model.errorMessage {
                    errorView(message)
                }
            }
            .navigationTitle(pageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        model.goBack()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!model.canGoBack)
                    .accessibilityLabel("Vorherige Seite")

                    Button {
                        if let url = model.currentURL {
                            bookmarks.toggle(title: pageTitle, url: url)
                        }
                    } label: {
                        Image(systemName: isBookmarked ? "star.fill" : "star")
                    }
                    .disabled(model.currentURL == nil)
                    .accessibilityLabel(isBookmarked ? "Lesezeichen entfernen" : "Lesezeichen setzen")
                }
            }
            .sheet(item: $model.sharedFile) { file in
                ShareSheet(url: file.url)
            }
            .onAppear { model.startIfNeeded() }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("Seite konnte nicht geladen werden")
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Erneut versuchen") { model.reload() }
                .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

/// Eine einzelne Seite, die aus der Liste „Mehr“ geöffnet wird.
struct PageScreen: View {
    let title: String
    @StateObject private var model: BrowserModel

    init(title: String, url: URL) {
        self.title = title
        _model = StateObject(wrappedValue: BrowserModel(home: url))
    }

    var body: some View {
        BrowserView(fallbackTitle: title, model: model)
    }
}
