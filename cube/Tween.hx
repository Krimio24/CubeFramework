package cube;

class Tween {
    static var active:Array<Tween> = [];

    var target:Dynamic;
    var goal:Dynamic;
    var start:Map<String, Float> = new Map();
    var duration:Float;
    var elapsed:Float = 0;
    var ease:Float->Float;
    var onComplete:Void->Void;

    function new(target:Dynamic, goal:Dynamic, duration:Float, ease:Float->Float, onComplete:Void->Void) {
        this.target = target;
        this.goal = goal;
        this.duration = duration;
        this.ease = ease;
        this.onComplete = onComplete;
        for (field in Reflect.fields(goal)) start.set(field, Reflect.getProperty(target, field));
    }

    /** Animates numeric fields: Tween.to(sprite, {x: 600, alpha: 0.5}, 1) */
    public static function to(target:Dynamic, goal:Dynamic, duration:Float, ?ease:Float->Float, ?onComplete:Void->Void):Tween {
        var tween = new Tween(target, goal, duration, ease == null ? Ease.linear : ease, onComplete);
        active.push(tween);
        return tween;
    }

    public function cancel():Void {
        active.remove(this);
    }

    function step(dt:Float):Void {
        elapsed += dt;
        var t = duration <= 0 ? 1.0 : Math.min(elapsed / duration, 1);
        var k = ease(t);
        for (field in start.keys()) {
            var from = start.get(field);
            var end:Float = Reflect.field(goal, field);
            Reflect.setProperty(target, field, from + (end - from) * k);
        }
        if (t >= 1) {
            active.remove(this);
            if (onComplete != null) onComplete();
        }
    }

    @:allow(cube.Game)
    static function updateAll(dt:Float):Void {
        for (tween in active.copy()) tween.step(dt);
    }

    @:allow(cube.Game)
    static function clear():Void {
        active = [];
    }
}
