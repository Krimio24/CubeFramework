import ActivityKit

/// Shared by the app and the widget extension.
@available(iOS 16.1, *)
struct CubeAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var progress: Double
        var loading: Bool
    }

    var title: String
}
