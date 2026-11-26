package cube;

class Ease {
    public static function linear(t:Float):Float return t;
    public static function quadIn(t:Float):Float return t * t;
    public static function quadOut(t:Float):Float return t * (2 - t);
    public static function quadInOut(t:Float):Float return t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t);
    public static function backOut(t:Float):Float {
        var u = t - 1;
        return 1 + u * u * (2.70158 * u + 1.70158);
    }
}
