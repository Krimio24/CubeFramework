package cube;

/** Do nothing if the device or WebView does not support them. */
class Haptics {
    public static function phone(milliseconds:Int):Void {
        js.Syntax.code("if (navigator.vibrate) navigator.vibrate({0})", milliseconds);
    }

    public static function controller(milliseconds:Int, strong:Float = 1, weak:Float = 1):Void {
        js.Syntax.code("for (const p of (navigator.getGamepads ? navigator.getGamepads() : [])) {
            if (p && p.vibrationActuator && p.vibrationActuator.playEffect)
                p.vibrationActuator.playEffect('dual-rumble', {duration: {0}, strongMagnitude: {1}, weakMagnitude: {2}}).catch(() => {});
        }", milliseconds, strong, weak);
    }
}
