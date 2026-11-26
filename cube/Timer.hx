package cube;

/** Temporizadores ligados al bucle del juego. Se borran al cambiar de escena. */
class Timer {
    static var active:Array<Timer> = [];

    var delay:Float;
    var left:Float;
    var repeat:Bool;
    var callback:Void->Void;

    function new(delay:Float, repeat:Bool, callback:Void->Void) {
        this.delay = delay;
        this.left = delay;
        this.repeat = repeat;
        this.callback = callback;
        active.push(this);
    }

    public static function after(seconds:Float, callback:Void->Void):Timer return new Timer(seconds, false, callback);
    public static function every(seconds:Float, callback:Void->Void):Timer return new Timer(seconds, true, callback);

    public function cancel():Void {
        active.remove(this);
    }

    @:allow(cube.Game)
    static function updateAll(dt:Float):Void {
        for (timer in active.copy()) {
            timer.left -= dt;
            if (timer.left > 0) continue;
            if (timer.repeat) timer.left += timer.delay;
            else active.remove(timer);
            timer.callback();
        }
    }

    @:allow(cube.Game)
    static function clear():Void {
        active = [];
    }
}
