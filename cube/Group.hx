package cube;

/** Conjunto de sprites de una escena que se manejan juntos. */
class Group {
    public var members(default, null):Array<Sprite> = [];
    var scene:Scene;

    public function new(scene:Scene) {
        this.scene = scene;
    }

    public function add<T:Sprite>(sprite:T):T {
        members.push(sprite);
        scene.add(sprite);
        return sprite;
    }

    public function remove(sprite:Sprite):Void {
        members.remove(sprite);
        scene.remove(sprite);
    }

    public function forEach(action:Sprite->Void):Void {
        for (sprite in members.copy()) action(sprite);
    }

    public function move(dx:Float, dy:Float):Void {
        for (sprite in members) {
            sprite.x += dx;
            sprite.y += dy;
        }
    }
}
