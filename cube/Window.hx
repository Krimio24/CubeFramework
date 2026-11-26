package cube;

/** Window title from the app. The initial size is set in cube.toml. */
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
