import WebKit

/// Sirve cube://app/... desde app.pak y assets.pak.
final class SchemeHandler: NSObject, WKURLSchemeHandler {
    private let appPak = Pak(name: "app")
    private let assetsPak = Pak(name: "assets")

    private let types = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8",
        "css": "text/css", "json": "application/json", "txt": "text/plain",
        "frag": "text/plain", "xml": "text/plain", "png": "image/png",
        "jpg": "image/jpeg", "jpeg": "image/jpeg", "gif": "image/gif", "webp": "image/webp",
        "svg": "image/svg+xml", "ogg": "audio/ogg", "mp3": "audio/mpeg", "wav": "audio/wav",
        "mp4": "video/mp4", "webm": "video/webm", "ttf": "font/ttf", "woff2": "font/woff2"
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        var name = String(url.path.dropFirst())
        var pak = appPak
        if name.hasPrefix("assets/") {
            pak = assetsPak
            name = String(name.dropFirst(7))
        }

        guard var body = pak?.read(name) else {
            send(task, url: url, status: 404, headers: [:], body: Data())
            return
        }

        var status = 200
        var headers = [
            "Content-Type": types[(name as NSString).pathExtension.lowercased()] ?? "application/octet-stream",
            "Accept-Ranges": "bytes",
            "Cache-Control": "no-store"
        ]

        // Peticiones por rangos para audio y video
        if let range = task.request.value(forHTTPHeaderField: "Range"), range.hasPrefix("bytes=") {
            let parts = range.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
            let total = body.count
            if parts.count == 2, let from = Int(parts[0]), from >= 0, from < total {
                let to = min(Int(parts[1]) ?? total - 1, total - 1)
                if to >= from {
                    body = body.subdata(in: from..<to + 1)
                    status = 206
                    headers["Content-Range"] = "bytes \(from)-\(to)/\(total)"
                }
            }
        }

        send(task, url: url, status: status, headers: headers, body: body)
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private func send(_ task: WKURLSchemeTask, url: URL, status: Int, headers: [String: String], body: Data) {
        var headers = headers
        headers["Content-Length"] = String(body.count)
        guard let response = HTTPURLResponse(url: url, statusCode: status,
                                             httpVersion: "HTTP/1.1", headerFields: headers) else { return }
        task.didReceive(response)
        task.didReceive(body)
        task.didFinish()
    }
}
