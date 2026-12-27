import Combine
import UIKit
import WebKit

struct SharedFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// Steuert eine WebView: Navigation, Dialoge, Downloads und Fehler.
@MainActor
final class BrowserModel: NSObject, ObservableObject {
    let home: URL
    let webView: WKWebView

    @Published var canGoBack = false
    @Published var isLoading = false
    @Published var progress = 0.0
    @Published var title: String?
    @Published var currentURL: URL?
    @Published var errorMessage: String?
    @Published var sharedFile: SharedFile?

    private var started = false
    private var failedURL: URL?
    private var downloadTargets: [ObjectIdentifier: URL] = [:]

    init(home: URL) {
        self.home = home
        // Alle WebViews teilen sich den Standardspeicher. Abgehakte Quests
        // und Teams bleiben dadurch in jedem Tab und nach einem Neustart erhalten.
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground

        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        webView.publisher(for: \.canGoBack).receive(on: RunLoop.main).assign(to: &$canGoBack)
        webView.publisher(for: \.isLoading).receive(on: RunLoop.main).assign(to: &$isLoading)
        webView.publisher(for: \.estimatedProgress).receive(on: RunLoop.main).assign(to: &$progress)
        webView.publisher(for: \.title).receive(on: RunLoop.main).assign(to: &$title)
        webView.publisher(for: \.url).receive(on: RunLoop.main).assign(to: &$currentURL)
    }

    /// Lädt erst, wenn der Tab zum ersten Mal sichtbar wird.
    func startIfNeeded() {
        guard !started else { return }
        started = true
        webView.load(URLRequest(url: home))
    }

    func goHome() {
        errorMessage = nil
        started = true
        webView.load(URLRequest(url: home))
    }

    func goBack() {
        errorMessage = nil
        webView.goBack()
    }

    func reload() {
        errorMessage = nil
        if let failedURL {
            self.failedURL = nil
            webView.load(URLRequest(url: failedURL))
        } else if webView.url == nil {
            webView.load(URLRequest(url: home))
        } else {
            webView.reload()
        }
    }

    @objc private func pulledToRefresh() {
        reload()
    }

    private func finishRefresh() {
        webView.scrollView.refreshControl?.endRefreshing()
    }

    private func handle(_ error: Error) {
        finishRefresh()
        let nsError = error as NSError
        // Abgebrochene Ladevorgänge und Downloads sind keine echten Fehler.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 { return }
        failedURL = nsError.userInfo[NSURLErrorFailingURLErrorKey] as? URL
        errorMessage = nsError.localizedDescription
    }

    private func present(_ alert: UIAlertController) -> Bool {
        guard var top = webView.window?.rootViewController else { return false }
        while let next = top.presentedViewController { top = next }
        top.present(alert, animated: true)
        return true
    }
}

// MARK: - Navigation

extension BrowserModel: WKNavigationDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
            return
        }
        guard let url = navigationAction.request.url,
              navigationAction.targetFrame?.isMainFrame ?? true else {
            decisionHandler(.allow)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        if url.host == Site.host || ["about", "blob", "data"].contains(scheme) {
            decisionHandler(.allow)
            return
        }
        // Fremde Seiten (GitHub, Discord ...) öffnen außerhalb der App.
        decisionHandler(.cancel)
        if navigationAction.navigationType == .linkActivated,
           ["http", "https", "mailto"].contains(scheme) {
            UIApplication.shared.open(url)
        }
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        errorMessage = nil
        failedURL = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishRefresh()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - Dialoge und neue Fenster

extension BrowserModel: WKUIDelegate {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        // Links mit target="_blank" bleiben im selben Tab.
        if navigationAction.request.url?.host == Site.host {
            webView.load(navigationAction.request)
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor @Sendable () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        if !present(alert) { completionHandler() }
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        if !present(alert) { completionHandler(false) }
    }
}

// MARK: - Downloads (z. B. exportierter Spielstand)

extension BrowserModel: WKDownloadDelegate {
    func download(_ download: WKDownload,
                  decideDestinationUsing response: URLResponse,
                  suggestedFilename: String,
                  completionHandler: @escaping @MainActor @Sendable (URL?) -> Void) {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let name = (suggestedFilename as NSString).lastPathComponent
            let target = folder.appendingPathComponent(name.isEmpty ? "Download" : name)
            downloadTargets[ObjectIdentifier(download)] = target
            completionHandler(target)
        } catch {
            completionHandler(nil)
        }
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let url = downloadTargets.removeValue(forKey: ObjectIdentifier(download)) {
            sharedFile = SharedFile(url: url)
        }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloadTargets.removeValue(forKey: ObjectIdentifier(download))
        let alert = UIAlertController(title: "Download fehlgeschlagen",
                                      message: error.localizedDescription,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        _ = present(alert)
    }
}
