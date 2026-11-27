package cube;

/** Vibrates the phone and any connected gamepad. Does nothing where unsupported. */
class Haptics {
    /** intensity: 0 to 1. ms: duration in milliseconds. */
    public static function vibrate(intensity:Float, ms:Int):Void {
        var strength = Math.max(0, Math.min(1, intensity));
        if (strength == 0 || ms <= 0) return;

        // Phone: native host on iOS/Android, otherwise the web API (no intensity control)
        js.Syntax.code("if (window.__cubeHaptics) window.__cubeHaptics({0}, {1});
            else if (navigator.vibrate) navigator.vibrate({1});", strength, ms);

        // Gamepads
        js.Syntax.code("for (const p of (navigator.getGamepads ? navigator.getGamepads() : [])) {
            if (p && p.vibrationActuator && p.vibrationActuator.playEffect)
                p.vibrationActuator.playEffect('dual-rumble', {duration: {1}, strongMagnitude: {0}, weakMagnitude: {0}}).catch(() => {});
        }", strength, ms);
    }
}
