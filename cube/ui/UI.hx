package cube.ui;

import js.Browser;
import js.html.Element;

/**
 * HTML controls drawn over the game, styled after the current system.
 * These are recreations, not native widgets. Positions are screen percentages.
 */
class UI {
    /** "ios" (glass), "material" or "fluent". */
    public static var theme(default, null):String;

    static var root:Element;

    public static function setTheme(name:String):Void {
        init();
        theme = name;
        root.className = "cube-ui " + name;
    }

    public static function clear():Void {
        if (root != null) root.textContent = "";
    }

    @:allow(cube.ui)
    static function add(element:Element, ?x:Float, ?y:Float):Void {
        init();
        if (x != null) element.style.left = x + "%";
        if (y != null) element.style.top = y + "%";
        // Touching a control must not reach the game input
        element.addEventListener("pointerdown", (e:js.html.Event) -> e.stopPropagation());
        root.appendChild(element);
    }

    static function detect():String {
        var agent = Browser.navigator.userAgent;
        // Outside a Cube host this is the web build
        if (js.Syntax.code("!window.__cube")) return "material";
        if (~/iPhone|iPad|Macintosh/.match(agent)) return "ios";
        if (~/Windows/.match(agent)) return "fluent";
        return "material";
    }

    static function init():Void {
        if (root != null) return;
        var style = Browser.document.createStyleElement();
        style.textContent = CSS;
        Browser.document.head.appendChild(style);
        root = Browser.document.createDivElement();
        theme = detect();
        root.className = "cube-ui " + theme;
        Browser.document.body.appendChild(root);
    }

    static inline var CSS = "
.cube-ui { position: fixed; inset: 0; pointer-events: none; z-index: 10; color: #fff;
    font: 15px system-ui, sans-serif; user-select: none; -webkit-user-select: none; }
.cube-ui > * { position: absolute; pointer-events: auto; box-sizing: border-box; touch-action: none; }
.cube-ui button { font: inherit; color: inherit; border: 0; cursor: pointer; background: none; }
.cube-ui .btn { min-height: 44px; padding: 0 22px; }
.cube-ui .switch { display: flex; align-items: center; gap: 10px; padding: 0; min-height: 44px; }
.cube-ui .track { width: 52px; height: 32px; border-radius: 16px; background: #555; padding: 4px; box-sizing: border-box; }
.cube-ui .thumb { display: block; width: 24px; height: 24px; border-radius: 50%; background: #fff; transition: transform .2s; }
.cube-ui .on .thumb { transform: translateX(20px); }
.cube-ui .slider { display: flex; align-items: center; gap: 10px; min-height: 44px; }
.cube-ui .slider input { width: 200px; }
.cube-ui .tabs { left: 50%; bottom: max(10px, env(safe-area-inset-bottom)); transform: translateX(-50%); display: flex; gap: 4px; padding: 5px; }
.cube-ui .tabs button { min-height: 40px; padding: 0 20px; }

.cube-ui.ios .btn, .cube-ui.ios .tabs { border-radius: 999px; background: rgba(255,255,255,.14);
    -webkit-backdrop-filter: blur(18px) saturate(180%); backdrop-filter: blur(18px) saturate(180%);
    box-shadow: inset 0 1px 1px rgba(255,255,255,.45), 0 6px 20px rgba(0,0,0,.35); }
.cube-ui.ios .tabs button { border-radius: 999px; }
.cube-ui.ios .tabs .active { background: rgba(255,255,255,.22); }
.cube-ui.ios .on .track { background: #34c759; }
.cube-ui.ios input { accent-color: #0a84ff; }

.cube-ui.material .btn { border-radius: 22px; background: #d0bcff; color: #381e72; font-weight: 600;
    transition: border-radius .2s; }
.cube-ui.material .btn:active { border-radius: 10px; }
.cube-ui.material .tabs { border-radius: 32px; background: #2b2930; }
.cube-ui.material .tabs button { border-radius: 24px; }
.cube-ui.material .tabs .active { background: #4a4458; }
.cube-ui.material .on .track { background: #6750a4; }
.cube-ui.material input { accent-color: #d0bcff; }

.cube-ui.fluent { font-family: 'Segoe UI Variable', 'Segoe UI', sans-serif; font-size: 14px; }
.cube-ui.fluent .btn { min-height: 34px; border-radius: 4px; background: #373737; border: 1px solid #454545; }
.cube-ui.fluent .btn:hover { background: #3e3e3e; }
.cube-ui.fluent .tabs { border-radius: 8px; background: rgba(40,40,40,.9); }
.cube-ui.fluent .tabs button { border-radius: 4px; }
.cube-ui.fluent .tabs .active { background: #383838; box-shadow: inset 0 -3px #60cdff; }
.cube-ui.fluent .on .track { background: #60cdff; }
.cube-ui.fluent input { accent-color: #60cdff; }
";
}
