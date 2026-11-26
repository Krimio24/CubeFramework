package cube;

import js.Browser;

class Text extends Sprite {
    public var text(default, set):String;
    var size:Int;
    var color:String;
    var font:String;

    public function new(x:Float, y:Float, text:String, size:Int = 32, color:String = "#ffffff", font:String = "sans-serif") {
        super(x, y);
        this.size = size;
        this.color = color;
        this.font = font;
        source = Browser.document.createCanvasElement();
        this.text = text;
    }

    function set_text(value:String):String {
        if (value == text) return value;
        text = value;

        var canvas:js.html.CanvasElement = source;
        var context = canvas.getContext2d();
        context.font = '${size}px $font';
        canvas.width = Std.int(Math.max(1, Math.ceil(context.measureText(value).width)));
        canvas.height = Math.ceil(size * 1.3);
        // Cambiar el tamaño del canvas reinicia el contexto
        context.font = '${size}px $font';
        context.textBaseline = cast "top";
        context.fillStyle = color;
        context.fillText(value, 0, 0);
        dirty = true;
        return value;
    }
}
