package cube;

/** Colisiones sin tener en cuenta la rotación. */
class Collision {
    public static function overlap(a:Sprite, b:Sprite):Bool {
        return a.x < b.x + b.getWidth() && a.x + a.getWidth() > b.x
            && a.y < b.y + b.getHeight() && a.y + a.getHeight() > b.y;
    }

    public static function contains(sprite:Sprite, x:Float, y:Float):Bool {
        return x >= sprite.x && x <= sprite.x + sprite.getWidth()
            && y >= sprite.y && y <= sprite.y + sprite.getHeight();
    }

    public static function circles(x1:Float, y1:Float, r1:Float, x2:Float, y2:Float, r2:Float):Bool {
        var dx = x2 - x1;
        var dy = y2 - y1;
        var r = r1 + r2;
        return dx * dx + dy * dy <= r * r;
    }
}
