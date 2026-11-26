package cube;

import js.lib.Promise;

/** System features. In a regular browser they do nothing and return false. */
class System {
    static function call(parts:Array<String>):Promise<Bool> {
        return cast js.Syntax.code("(window.__cube ? window.__cube({0}.map(encodeURIComponent).join('|')) : Promise.resolve(false))", parts);
    }

    /** type: "info", "warning", "error" or "confirm" (returns true on Yes). */
    public static function messageBox(title:String, text:String, type:String = "info"):Promise<Bool>
        return call(["message", title, text, type]);

    public static function notify(title:String, text:String):Promise<Bool>
        return call(["notify", title, text]);

    /** Taskbar progress bar. value: 0 to 1. state: "normal", "paused", "error", "loading" or "none". */
    public static function progress(value:Float, state:String = "normal", title:String = ""):Promise<Bool> {
        var amount = Math.round(Math.max(0, Math.min(1, value)) * 1000);
        return call(["progress", Std.string(amount), state, title]);
    }

    /** Flashes the taskbar icon. */
    public static function flash():Promise<Bool> return call(["flash"]);
    public static function fullscreen(value:Bool):Promise<Bool> return call(["fullscreen", value ? "1" : "0"]);
    public static function close():Promise<Bool> return call(["close"]);
}
