package cube;

import js.Browser;

class Game {
    public static var width(default, null):Int;
    public static var height(default, null):Int;
    public static var scene(default, null):Scene;
    public static var canvas(default, null):js.html.CanvasElement;

    static var next:Scene;
    static var renderer:Renderer;
    static var last:Float = -1;
    static var time:Float = 0;

    public static function start(first:Scene, width:Int = 1280, height:Int = 720):Void {
        Game.width = width;
        Game.height = height;

        var doc = Browser.document;
        doc.body.setAttribute("style", "margin:0;background:#000;overflow:hidden");
        canvas = doc.createCanvasElement();
        canvas.width = width;
        canvas.height = height;
        canvas.setAttribute("style", "width:100vw;height:100vh;object-fit:contain;display:block;touch-action:none");
        doc.body.appendChild(canvas);

        renderer = new Renderer(canvas, width, height);
        Input.init();
        switchScene(first);
        Browser.window.requestAnimationFrame(loop);
    }

    /** The switch happens at the start of the next frame. */
    public static function switchScene(target:Scene):Void {
        next = target;
    }

    static function loop(now:Float):Void {
        var dt = last < 0 ? 0 : Math.min((now - last) / 1000, 0.1);
        last = now;
        time += dt;

        if (next != null) {
            if (scene != null) scene.destroy();
            Tween.clear();
            Timer.clear();
            cube.ui.UI.clear();
            WebView.clear();
            scene = next;
            next = null;
            scene.create();
        }

        Input.update();
        scene.update(dt);
        Timer.updateAll(dt);
        Tween.updateAll(dt);
        for (sprite in scene.sprites.copy()) {
            sprite.update(dt);
            sprite.advance(dt);
        }
        scene.camera.update(dt);
        renderer.draw(scene.sprites, scene.camera, time);
        Input.endFrame();

        Browser.window.requestAnimationFrame(loop);
    }
}
