package cube;

/** Título de la ventana desde la app. El tamaño inicial se define en cube.toml. */
class Window {
    public var width(default, null):Int;
    public var height(default, null):Int;
    public var name(default, null):String;

    public function new(w:Float, h:Float, name:String) {
        this.width = Std.int(w);
        this.height = Std.int(h);
        this.name = name;
        js.Browser.document.title = name;
    }
}
