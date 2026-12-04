package cube;

import js.Browser;
import js.html.IFrameElement;

/**
 * Displays a web page or HTML content inside the scene as a Sprite.
 * Works across all targets (Windows, Linux, macOS, Android, iOS, Web).
 */
class WebView extends Sprite {
    static var active:Array<WebView> = [];

    public var element(default, null):IFrameElement;
    public var url(default, set):String;
    public var html(default, set):String;
    public var interactive(default, set):Bool = true;

    public function new(x:Float = 0, y:Float = 0, width:Float = 640, height:Float = 360, ?url:String) {
        super(x, y);
        this.width = width;
        this.height = height;

        element = Browser.document.createIFrameElement();
        element.setAttribute("style",
            "position:fixed;border:0;margin:0;padding:0;background:transparent;"
            + "transform-origin:center center;z-index:5;display:none;");
        element.addEventListener("pointerdown", (e:js.html.Event) -> e.stopPropagation());
        Browser.document.body.appendChild(element);
        active.push(this);

        if (url != null) this.url = url;
        sync();
    }

    public function load(url:String):Void {
        this.url = url;
    }

    public function loadHtml(html:String):Void {
        this.html = html;
    }

    public function reload():Void {
        if (element == null) return;
        try {
            element.contentWindow.location.reload();
        } catch (_:Dynamic) {
            if (url != null) element.src = url;
        }
    }

    public function destroy():Void {
        if (element != null) {
            element.remove();
            element = null;
        }
        active.remove(this);
    }

    override public function update(dt:Float):Void {
        sync();
    }

    override public function getWidth():Float
        return width * scale;

    override public function getHeight():Float
        return height * scale;

    function sync():Void {
        if (element == null) return;
        if (!visible || alpha <= 0 || Game.canvas == null) {
            element.style.display = "none";
            element.style.pointerEvents = "none";
            return;
        }

        var rect = Game.canvas.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0 || Game.width <= 0 || Game.height <= 0) {
            element.style.display = "none";
            return;
        }

        var viewScale = Math.min(rect.width / Game.width, rect.height / Game.height);
        var viewW = Game.width * viewScale;
        var viewH = Game.height * viewScale;
        var offsetX = rect.left + (rect.width - viewW) / 2;
        var offsetY = rect.top + (rect.height - viewH) / 2;

        var w = getWidth();
        var h = getHeight();
        var camera = Game.scene != null ? Game.scene.camera : null;
        var zoom = (scrollFactor == 0 || camera == null) ? 1.0 : camera.zoom;
        var camX = camera != null ? (camera.x + camera.offsetX) * scrollFactor : 0;
        var camY = camera != null ? (camera.y + camera.offsetY) * scrollFactor : 0;
        var cx = x + w / 2 - camX;
        var cy = y + h / 2 - camY;
        cx = (cx - Game.width / 2) * zoom + Game.width / 2;
        cy = (cy - Game.height / 2) * zoom + Game.height / 2;

        var screenW = w * zoom * viewScale;
        var screenH = h * zoom * viewScale;
        var screenLeft = offsetX + cx * viewScale - screenW / 2;
        var screenTop = offsetY + cy * viewScale - screenH / 2;

        element.style.display = "block";
        element.style.left = screenLeft + "px";
        element.style.top = screenTop + "px";
        element.style.width = screenW + "px";
        element.style.height = screenH + "px";
        element.style.opacity = Std.string(Math.max(0, Math.min(1, alpha)));
        element.style.transform = angle != 0 ? 'rotate(${angle}rad)' : "";
        element.style.pointerEvents = interactive ? "auto" : "none";
    }

    function set_url(value:String):String {
        url = value;
        html = null;
        if (element != null) {
            element.removeAttribute("srcdoc");
            element.src = value != null ? value : "";
        }
        return value;
    }

    function set_html(value:String):String {
        html = value;
        url = null;
        if (element != null) {
            element.removeAttribute("src");
            element.srcdoc = value != null ? value : "";
        }
        return value;
    }

    function set_interactive(value:Bool):Bool {
        interactive = value;
        sync();
        return value;
    }

    @:allow(cube.Game)
    static function clear():Void {
        for (view in active.copy()) view.destroy();
    }
}
