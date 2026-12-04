package cube;

class Scene {
    public var sprites(default, null):Array<Sprite> = [];

    public var camera(default, null):Camera = new Camera();

    public function new() {}

    public function create():Void {}
    public function update(dt:Float):Void {}
    public function destroy():Void {}

    public function add<T:Sprite>(sprite:T):T {
        sprites.push(sprite);
        return sprite;
    }

    public function remove(sprite:Sprite):Void {
        sprites.remove(sprite);
        if (Std.isOfType(sprite, WebView)) cast(sprite, WebView).destroy();
    }
}
