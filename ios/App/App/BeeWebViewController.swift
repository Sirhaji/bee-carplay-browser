import UIKit
import WebKit
import AVFoundation

@objc(BeeWebViewController)
public class BeeWebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private static let defaultHomeURLString = "https://www.youtube.com"
    public static var defaultHomeURL: URL {
        URL(string: defaultHomeURLString) ?? URL(string: "about:blank")!
    }

    private var webView: WKWebView?
    private let dockStack = UIStackView()
    private var isDockCollapsed = false
    private let collapseButton = UIButton(type: .system)

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureAudioSession()
        setupWebView()
        setupCarPlayDock()
        loadHome()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay, .allowBluetoothA2DP])
        try? session.setActive(true)
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        if #available(iOS 15.0, *) {
            config.preferences.isElementFullscreenEnabled = true
        }

        let userContent = WKUserContentController()
        userContent.add(self, name: "beeBridge")
        config.userContentController = userContent

        webView = WKWebView(frame: .zero, configuration: config)
        webView?.translatesAutoresizingMaskIntoConstraints = false
        webView?.navigationDelegate = self
        webView?.uiDelegate = self
        webView?.backgroundColor = .black
        webView?.isOpaque = false
        webView?.allowsBackForwardNavigationGestures = true

        if let webView = webView {
            view.addSubview(webView)
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: view.topAnchor),
                webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        }
    }

    private func setupCarPlayDock() {
        dockStack.axis = .vertical
        dockStack.spacing = 10
        dockStack.alignment = .fill
        dockStack.distribution = .fillEqually
        dockStack.translatesAutoresizingMaskIntoConstraints = false
        dockStack.backgroundColor = UIColor(white: 0.08, alpha: 0.92)
        dockStack.layer.cornerRadius = 14
        dockStack.layer.borderWidth = 1
        dockStack.layer.borderColor = UIColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 0.6).cgColor
        dockStack.layoutMargins = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        dockStack.isLayoutMarginsRelativeArrangement = true

        let homeBtn = makeDockButton(symbol: "house.fill", tint: UIColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 1.0), action: #selector(loadHome))
        let backBtn = makeDockButton(symbol: "chevron.left", tint: .white, action: #selector(goBack))
        let fwdBtn  = makeDockButton(symbol: "chevron.right", tint: .white, action: #selector(goForward))
        let relBtn  = makeDockButton(symbol: "arrow.clockwise", tint: .white, action: #selector(reloadPage))

        [homeBtn, backBtn, fwdBtn, relBtn].forEach { dockStack.addArrangedSubview($0) }

        collapseButton.translatesAutoresizingMaskIntoConstraints = false
        collapseButton.setImage(UIImage(systemName: "eye.slash.fill"), for: .normal)
        collapseButton.tintColor = UIColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 1.0)
        collapseButton.backgroundColor = UIColor(white: 0.08, alpha: 0.92)
        collapseButton.layer.cornerRadius = 22
        collapseButton.addTarget(self, action: #selector(toggleDock), for: .touchUpInside)

        view.addSubview(dockStack)
        view.addSubview(collapseButton)

        NSLayoutConstraint.activate([
            dockStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            dockStack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            dockStack.widthAnchor.constraint(equalToConstant: 56),

            collapseButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            collapseButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),
            collapseButton.widthAnchor.constraint(equalToConstant: 44),
            collapseButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private func makeDockButton(symbol: String, tint: UIColor, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setImage(UIImage(systemName: symbol), for: .normal)
        btn.tintColor = tint
        btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    @objc public func loadHome() {
        webView?.load(URLRequest(url: Self.defaultHomeURL))
    }

    @objc public func goBack() {
        if webView?.canGoBack == true { webView?.goBack() }
    }

    @objc public func goForward() {
        if webView?.canGoForward == true { webView?.goForward() }
    }

    @objc public func reloadPage() {
        webView?.reload()
    }

    @objc private func toggleDock() {
        isDockCollapsed.toggle()
        dockStack.isHidden = isDockCollapsed
        let icon = isDockCollapsed ? "eye.fill" : "eye.slash.fill"
        collapseButton.setImage(UIImage(systemName: icon), for: .normal)
    }

    // Handle target="_blank" links inside the same WebView
    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView?.load(navigationAction.request)
        }
        return nil
    }

    // Receive commands from Bee JS bridge
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let action = body["action"] as? String else { return }

        switch action {
        case "navigate":
            if let urlStr = body["url"] as? String, let url = URL(string: urlStr) {
                webView?.load(URLRequest(url: url))
            }
        case "goBack":
            goBack()
        case "goForward":
            goForward()
        case "reload":
            reloadPage()
        case "setZoom":
            if let zoom = body["zoomPercent"] as? Double {
                webView?.pageZoom = CGFloat(zoom / 100.0)
            }
        default:
            break
        }
    }
}
