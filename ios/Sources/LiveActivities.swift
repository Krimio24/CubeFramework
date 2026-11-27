import ActivityKit
import Foundation

/// Runs ActivityKit calls one after another so updates keep their order.
@available(iOS 16.2, *)
@MainActor
enum LiveActivities {
    private static var last: Task<Void, Never>?

    static func progress(_ value: Double, state: String, title: String) -> Bool {
        if state == "none" {
            end()
            return true
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }

        let content = ActivityContent(
            state: CubeAttributes.ContentState(progress: value, loading: state == "loading"),
            staleDate: nil)

        if let activity = Activity<CubeAttributes>.activities.first(where: { $0.activityState == .active }) {
            enqueue { await activity.update(content) }
            return true
        }

        do {
            _ = try Activity.request(attributes: CubeAttributes(title: title.isEmpty ? "Cube" : title),
                                     content: content, pushType: nil)
            return true
        } catch {
            NSLog("Cube Live Activity: %@", error.localizedDescription)
            return false
        }
    }

    static func end() {
        // Capture now so a newer activity is not ended by mistake
        let running = Activity<CubeAttributes>.activities
        enqueue {
            for activity in running {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private static func enqueue(_ work: @escaping () async -> Void) {
        let previous = last
        last = Task {
            await previous?.value
            await work()
        }
    }
}
