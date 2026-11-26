package cube;

class Camera {
    public var x:Float = 0;
    public var y:Float = 0;
    public var zoom:Float = 1;
    @:allow(cube.Renderer) var offsetX:Float = 0;
    @:allow(cube.Renderer) var offsetY:Float = 0;

    var target:Sprite;
    var shakeTime:Float = 0;
    var shakeForce:Float = 0;

    public function new() {}

    public function follow(sprite:Sprite):Void {
        target = sprite;
    }

    public function shake(duration:Float = 0.3, force:Float = 8):Void {
        shakeTime = duration;
        shakeForce = force;
    }

    @:allow(cube.Game)
    function update(dt:Float):Void {
        if (target != null) {
            x = target.x + target.getWidth() / 2 - Game.width / 2;
            y = target.y + target.getHeight() / 2 - Game.height / 2;
        }
        offsetX = offsetY = 0;
        if (shakeTime > 0) {
            shakeTime -= dt;
            offsetX = (Math.random() * 2 - 1) * shakeForce;
            offsetY = (Math.random() * 2 - 1) * shakeForce;
        }
    }
}
