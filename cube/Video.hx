package cube;

import js.Browser;
import js.html.VideoElement;

/** Muestra un video encima del juego. */
class Video {
    static var current:VideoElement;
    static var done:Void->Void;

    public static function play(path:String, ?onEnd:Void->Void):Void {
        stop();
        var video = Browser.document.createVideoElement();
        current = video;
        done = onEnd;
        video.src = path;
        video.setAttribute("playsinline", "");
        video.setAttribute("style", "position:fixed;inset:0;width:100vw;height:100vh;object-fit:contain;background:#000");
        video.addEventListener("ended", (_) -> finish());
        video.addEventListener("error", (_) -> finish());
        Browser.document.body.appendChild(video);
        js.Syntax.code("{0}.play().catch(e => console.warn(e.message))", video);
    }

    static function finish():Void {
        var callback = done;
        stop();
        if (callback != null) callback();
    }

    public static function stop():Void {
        done = null;
        if (current == null) return;
        current.pause();
        current.remove();
        current = null;
    }
}
