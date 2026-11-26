package cube;

import js.Browser;
import js.html.Image;
import js.lib.Promise;

class Assets {
    static var images:Map<String, Image> = new Map();

    /** Returns the image immediately; it is drawn once loaded. */
    public static function image(path:String):Image {
        var img = images.get(path);
        if (img == null) {
            img = new Image();
            img.onerror = cast function() Browser.console.error("Could not load: " + path);
            img.src = path;
            images.set(path, img);
        }
        return img;
    }

    /** Loads images before use. onProgress receives values from 0 to 1. */
    public static function preload(paths:Array<String>, onDone:Void->Void, ?onProgress:Float->Void):Void {
        var total = paths.length;
        var loaded = 0;
        if (total == 0) {
            onDone();
            return;
        }
        function step() {
            loaded++;
            if (onProgress != null) onProgress(loaded / total);
            if (loaded == total) onDone();
        }
        for (path in paths) {
            var img = image(path);
            if (img.complete) step();
            else {
                var finished = false;
                var once = function(_) {
                    if (!finished) {
                        finished = true;
                        step();
                    }
                };
                img.addEventListener("load", once);
                img.addEventListener("error", once);
            }
        }
    }

    public static function text(path:String):Promise<String> {
        return cast js.Syntax.code("fetch({0}).then(r => { if (!r.ok) throw new Error('Not found: ' + {0}); return r.text(); })", path);
    }
}
