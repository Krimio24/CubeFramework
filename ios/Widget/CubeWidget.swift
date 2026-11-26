import ActivityKit
import SwiftUI
import WidgetKit

@main
struct CubeWidgets: WidgetBundle {
    var body: some Widget {
        CubeLiveActivity()
    }
}

private func label(_ state: CubeAttributes.ContentState) -> String {
    state.loading ? "..." : "\(Int(state.progress * 100))%"
}

/// Lock Screen and Dynamic Island (compact, minimal and expanded).
struct CubeLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CubeAttributes.self) { context in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(context.attributes.title).font(.headline)
                    Spacer()
                    Text(label(context.state)).monospacedDigit()
                }
                ProgressView(value: context.state.progress)
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "cube.fill")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(label(context.state)).monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading) {
                        Text(context.attributes.title).font(.headline)
                        ProgressView(value: context.state.progress)
                    }
                }
            } compactLeading: {
                Image(systemName: "cube.fill")
            } compactTrailing: {
                Text(label(context.state)).monospacedDigit()
            } minimal: {
                ProgressView(value: context.state.progress).progressViewStyle(.circular)
            }
        }
    }
}
