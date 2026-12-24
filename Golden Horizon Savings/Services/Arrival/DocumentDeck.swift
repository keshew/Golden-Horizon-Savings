import SwiftUI
@preconcurrency import WebKit

struct DocumentDeck: UIViewControllerRepresentable {
    let destination: URL
    let committed: (URL) -> Void
    let unavailable: () -> Void

    func makeUIViewController(context: Context) -> DocumentController { DocumentController() }

    func updateUIViewController(_ controller: DocumentController, context: Context) {
        controller.committed = committed
        controller.unavailable = unavailable
        controller.open(destination)
    }
}

final class DocumentController: UIViewController,
                                WKNavigationDelegate,
                                WKUIDelegate {

    private var main: WKWebView!
    private var secondaryPages: [WKWebView] = []
    private var address: URL?
    private var initial: WKNavigation?

    var committed: ((URL) -> Void)?
    var unavailable: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .white
        main = create(WKWebViewConfiguration())
        attach(main)
    }

    func open(_ destination: URL) {
        guard address != destination else { return }

        loadViewIfNeeded()
        address = destination
        initial = main.load(URLRequest(url: destination))
    }

    private func create(
        _ configuration: WKWebViewConfiguration
    ) -> WKWebView {

        configuration.preferences
            .javaScriptCanOpenWindowsAutomatically = true

        configuration.defaultWebpagePreferences
            .allowsContentJavaScript = true

        configuration.allowsInlineMediaPlayback = true

        let document = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        document.navigationDelegate = self
        document.uiDelegate = self
        document.customUserAgent = ReceiptExchange.userAgent
        document.allowsBackForwardNavigationGestures = true

        return document
    }

    private func attach(_ document: WKWebView) {
        document.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(document)

        let guide = view.safeAreaLayoutGuide

        NSLayoutConstraint.activate([
            document.leadingAnchor.constraint(
                equalTo: guide.leadingAnchor
            ),
            document.trailingAnchor.constraint(
                equalTo: guide.trailingAnchor
            ),
            document.topAnchor.constraint(
                equalTo: guide.topAnchor
            ),
            document.bottomAnchor.constraint(
                equalTo: guide.bottomAnchor
            )
        ])
    }

    func webView(
        _ document: WKWebView,
        didCommit navigation: WKNavigation!
    ) {
        if document === main,
           let initial,
           navigation === initial,
           let address {

            self.initial = nil
            committed?(address)

        } else if secondaryPages.contains(document),
                  document.url?.absoluteString != "about:blank" {

            document.isHidden = false
        }
    }

    func webView(
        _ document: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {

        if let url = action.request.url, external(url) {
            return nil
        }

        let child = create(configuration)

        child.customUserAgent = document.customUserAgent

        secondaryPages.append(child)
        attach(child)

        return child
    }

    func webViewDidClose(_ document: WKWebView) {
        guard secondaryPages.contains(document) else {
            return
        }

        secondaryPages.removeAll { $0 === document }

        document.navigationDelegate = nil
        document.uiDelegate = nil
        document.stopLoading()
        document.removeFromSuperview()
    }

    func webView(
        _ document: WKWebView,
        decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if let url = action.request.url, external(url) {
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    private func external(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              [
                "tel",
                "mailto",
                "sms",
                "tg",
                "telegram",
                "whatsapp",
                "itms-apps"
              ].contains(scheme)
        else {
            return false
        }

        UIApplication.shared.open(url)

        return true
    }

    func webView(
        _ document: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        decisionHandler(.prompt)
    }

    func webView(
        _ document: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        recover(
            document,
            navigation: navigation,
            error: error
        )
    }

    func webView(
        _ document: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        recover(
            document,
            navigation: navigation,
            error: error
        )
    }

    private func recover(
        _ document: WKWebView,
        navigation: WKNavigation?,
        error: Error
    ) {
        let failure = error as NSError

        guard !(failure.domain == NSURLErrorDomain &&
                failure.code == NSURLErrorCancelled)
        else {
            return
        }

        print("[WebView] Navigation failed: \(failure.localizedDescription)")

        if secondaryPages.contains(document) {
            webViewDidClose(document)
            return
        }

        guard document === main,
              let initial,
              let navigation,
              navigation === initial
        else {
            return
        }

        self.initial = nil
        unavailable?()
    }

    func webViewWebContentProcessDidTerminate(
        _ document: WKWebView
    ) {
        guard let url = document.url else {
            return
        }

        let navigation = document.load(
            URLRequest(url: url)
        )

        if document === main, initial != nil {
            initial = navigation
        }
    }
}
