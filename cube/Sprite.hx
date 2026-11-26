package cube;

import js.html.Image;

private typedef Anim = {frames:Array<Int>, fps:Float, loop:Bool};

class Sprite {
    public var x:Float;
    public var y:Float;
    /** 0 = frame or image size. */
    public var width:Float = 0;
    public var height:Float = 0;
    public var scale:Float = 1;
    /** In radians, around the center. */
    public var angle:Float = 0;
    public var alpha:Float = 1;
    public var visible:Bool = true;
    /** 1 = moves with the camera; 0 = fixed on screen (UI). */
    public var scrollFactor:Float = 1;
    public var shader:Shader = null;

    /** Image or canvas to draw. */
    @:allow(cube) var source:Dynamic;
    @:allow(cube) var dirty:Bool = true;

    public var frame:Int = 0;
    var frameWidth:Int = 0;
    var frameHeight:Int = 0;
    var animations:Map<String, Anim> = new Map();
    var current:Anim;
    var elapsed:Float = 0;

    public function new(x:Float, y:Float, ?path:String) {
        this.x = x;
        this.y = y;
        if (path != null) source = Assets.image(path);
    }

    public function update(dt:Float):Void {}

    /** Uses the image as a spritesheet with frames of this size. */
    public function setFrames(w:Int, h:Int):Void {
        frameWidth = w;
        frameHeight = h;
    }

    public function addAnim(name:String, frames:Array<Int>, fps:Float = 12, loop:Bool = true):Void {
        animations.set(name, {frames: frames, fps: fps, loop: loop});
    }

    public function play(name:String):Void {
        var anim = animations.get(name);
        if (anim == null || anim == current || anim.frames.length == 0) return;
        current = anim;
        elapsed = 0;
        frame = anim.frames[0];
    }

    @:allow(cube.Game)
    function advance(dt:Float):Void {
        if (current == null) return;
        elapsed += dt;
        var index = Std.int(elapsed * current.fps);
        if (current.loop) index = index % current.frames.length;
        else if (index >= current.frames.length) index = current.frames.length - 1;
        frame = current.frames[index];
    }

    function sourceWidth():Float
        return source == null ? 0 : (source.naturalWidth != null ? source.naturalWidth : source.width);

    function sourceHeight():Float
        return source == null ? 0 : (source.naturalHeight != null ? source.naturalHeight : source.height);

    public function getWidth():Float
        return (width > 0 ? width : (frameWidth > 0 ? frameWidth : sourceWidth())) * scale;

    public function getHeight():Float
        return (height > 0 ? height : (frameHeight > 0 ? frameHeight : sourceHeight())) * scale;

    /** Image region in 0..1 coordinates: x, y, width, height. */
    @:allow(cube.Renderer)
    function region():Array<Float> {
        if (frameWidth <= 0 || frameHeight <= 0) return [0, 0, 1, 1];
        var sw = sourceWidth();
        var sh = sourceHeight();
        var columns = Std.int(Math.max(1, Math.floor(sw / frameWidth)));
        return [(frame % columns) * frameWidth / sw, Std.int(frame / columns) * frameHeight / sh,
            frameWidth / sw, frameHeight / sh];
    }

    @:allow(cube.Renderer)
    function ready():Bool
        return source != null && source.complete != false && sourceWidth() > 0;
}
