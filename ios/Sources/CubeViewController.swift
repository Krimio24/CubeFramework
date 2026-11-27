import UIKit
import UserNotifications
import WebKit

private let cubeDebug = @DEBUG@

final class CubeViewController: UIViewController, WKScriptMessageHandlerWithReply,
                                WKNavigationDelegate, UNUserNotificationCenterDelegate {
    private var web: WKWebView!
    private var fullscreen = true
    private let haptics = CubeHaptics()

    override var prefersStatusBarHidden: Bool { fullscreen }
    override var prefersHomeIndicatorAutoHidden: Bool { fullscreen }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(SchemeHandler(), forURLScheme: "cube")
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "cube")

        web = WKWebView(frame: view.bounds, configuration: configuration)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = self
        if #available(iOS 16.4, *) { web.isInspectable = cubeDebug }
        view.addSubview(web)

        UNUserNotificationCenter.current().delegate = self
        // Remove activities left over from a previous run
        if #available(iOS 16.2, *) { LiveActivities.end() }
        web.load(URLRequest(url: URL(string: "cube://app/index.html")!))
    }

    // The native bridge must only be available to the game's pages
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url?.scheme == "cube" ? .allow : .cancel)
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let payload = message.body as? String else {
            replyHandler(false, nil)
            return
        }
        let parts = payload.split(separator: "|", omittingEmptySubsequences: false)
            .map { String($0).removingPercentEncoding ?? "" }
        func arg(_ index: Int) -> String { index < parts.count ? parts[index] : "" }

        switch arg(0) {
        case "message":
            showMessage(arg(1), arg(2), arg(3), replyHandler)
        case "notify":
            notify(arg(1), arg(2), replyHandler)
        case "progress":
            // value arrives as 0...1000
            if #available(iOS 16.2, *) {
                replyHandler(LiveActivities.progress((Double(arg(1)) ?? 0) / 1000, state: arg(2), title: arg(3)), nil)
            } else {
                replyHandler(false, nil)
            }
        case "vibrate":
            // vibrate|intensity|milliseconds
            replyHandler(haptics.vibrate(intensity: Double(arg(1)) ?? 1, milliseconds: Double(arg(2)) ?? 50), nil)
        case "fullscreen":
            fullscreen = arg(1) == "1"
            setNeedsStatusBarAppearanceUpdate()
            setNeedsUpdateOfHomeIndicatorAutoHidden()
            replyHandler(true, nil)
        default:
            // flash and close do not exist in this host
            replyHandler(false, nil)
        }
    }

    private func showMessage(_ title: String, _ text: String, _ type: String,
                             _ reply: @escaping (Any?, String?) -> Void) {
        // iOS cannot present two alerts at once
        guard presentedViewController == nil else {
            reply(false, nil)
            return
        }
        let alert = UIAlertController(title: title, message: text, preferredStyle: .alert)
        if type == "confirm" {
            alert.addAction(UIAlertAction(title: "No", style: .cancel) { _ in reply(false, nil) })
            alert.addAction(UIAlertAction(title: "Yes", style: .default) { _ in reply(true, nil) })
        } else {
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in reply(true, nil) })
        }
        present(alert, animated: true)
    }

    private func notify(_ title: String, _ text: String, _ reply: @escaping (Any?, String?) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted {
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = text
                center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
            }
            DispatchQueue.main.async { reply(granted, nil) }
        }
    }

    // Shows the notification even while the app is open
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler handler: @escaping (UNNotificationPresentationOptions) -> Void) {
        handler([.banner, .sound])
    }
}
