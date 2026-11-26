package cube;

import js.lib.Promise;

/** Funciones del sistema. En un navegador normal no hacen nada y devuelven false. */
class System {
    static function call(parts:Array<String>):Promise<Bool> {
        return cast js.Syntax.code("(window.__cube ? window.__cube({0}.map(encodeURIComponent).join('|')) : Promise.resolve(false))", parts);
    }

    /** type: "info", "warning", "error" o "confirm" (devuelve true si responde Sí). */
    public static function messageBox(title:String, text:String, type:String = "info"):Promise<Bool>
        return call(["message", title, text, type]);

    public static function notify(title:String, text:String):Promise<Bool>
        return call(["notify", title, text]);

    /** Barra de progreso en la barra de tareas. value: 0 a 1. state: "normal", "paused", "error", "loading" o "none". */
    public static function progress(value:Float, state:String = "normal", title:String = ""):Promise<Bool> {
        var amount = Math.round(Math.max(0, Math.min(1, value)) * 1000);
        return call(["progress", Std.string(amount), state, title]);
    }

    /** Parpadea el icono de la barra de tareas. */
    public static function flash():Promise<Bool> return call(["flash"]);
    public static function fullscreen(value:Bool):Promise<Bool> return call(["fullscreen", value ? "1" : "0"]);
    public static function close():Promise<Bool> return call(["close"]);
}
