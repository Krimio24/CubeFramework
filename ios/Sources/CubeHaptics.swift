import CoreHaptics

/// Continuous vibration with custom intensity and duration (Core Haptics).
final class CubeHaptics {
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?

    func vibrate(intensity: Double, milliseconds: Double) -> Bool {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return false }
        do {
            if engine == nil { engine = try CHHapticEngine() }
            try engine?.start()
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(min(max(intensity, 0), 1))),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0,
                duration: min(max(milliseconds / 1000, 0.01), 5))
            try? player?.stop(atTime: CHHapticTimeImmediate)
            player = try engine?.makePlayer(with: CHHapticPattern(events: [event], parameters: []))
            try player?.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            // The engine can stop (for example in the background); recreate it next time
            engine = nil
            player = nil
            return false
        }
    }
}
