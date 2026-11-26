package cube;

import js.Browser;

/** Teclado, puntero (mouse/táctil) y control. */
class Input {
    public static var pointerX(default, null):Float = 0;
    public static var pointerY(default, null):Float = 0;
    public static var pointerDown(default, null):Bool = false;

    static var down:Map<String, Bool> = new Map();
    static var pressed:Map<String, Bool> = new Map();
    static var padNow:Array<Bool> = [];
    static var padBefore:Array<Bool> = [];
    static var pad:Dynamic = null;

    @:allow(cube.Game)
    static function init():Void {
        var win = Browser.window;
        win.addEventListener("keydown", (e:js.html.KeyboardEvent) -> {
            if (e.code == "F5") { e.preventDefault(); Browser.location.reload(); }
            if (!e.repeat) pressed.set(e.code, true);
            down.set(e.code, true);
        });
        win.addEventListener("keyup", (e:js.html.KeyboardEvent) -> down.set(e.code, false));
        win.addEventListener("blur", (_) -> { down = new Map(); pointerDown = false; });
        win.addEventListener("pointerdown", (e) -> { move(e); pointerDown = true; });
        win.addEventListener("pointermove", (e) -> move(e));
        win.addEventListener("pointerup", (_) -> pointerDown = false);
    }

    static function move(e:Dynamic):Void {
        // Compensa las franjas negras de object-fit: contain
        var rect = Game.canvas.getBoundingClientRect();
        var scale = Math.min(rect.width / Game.width, rect.height / Game.height);
        pointerX = (e.clientX - rect.left - (rect.width - Game.width * scale) / 2) / scale;
        pointerY = (e.clientY - rect.top - (rect.height - Game.height * scale) / 2) / scale;
    }

    @:allow(cube.Game)
    static function update():Void {
        pad = js.Syntax.code("(navigator.getGamepads ? Array.from(navigator.getGamepads()) : []).find(p => p) || null");
        padBefore = padNow;
        padNow = pad == null ? [] : js.Syntax.code("{0}.buttons.map(b => b.pressed)", pad);
    }

    @:allow(cube.Game)
    static function endFrame():Void {
        pressed = new Map();
    }

    /** Códigos de KeyboardEvent.code: "Space", "ArrowLeft", "KeyA"... */
    public static function key(code:String):Bool return down.get(code) == true;
    public static function keyPressed(code:String):Bool return pressed.get(code) == true;

    /** Botones estándar: 0 = A, 1 = B, 12-15 = cruceta. */
    public static function button(index:Int):Bool return padNow[index] == true;
    public static function buttonPressed(index:Int):Bool return padNow[index] == true && padBefore[index] != true;

    /** Ejes: 0/1 stick izquierdo, 2/3 stick derecho. */
    public static function axis(index:Int, deadzone:Float = 0.15):Float {
        if (pad == null) return 0;
        var v:Null<Float> = pad.axes[index];
        return v == null || Math.abs(v) < deadzone ? 0 : v;
    }
}
