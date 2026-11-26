package cube;

/** Construye rutas de assets. No escribas URLs a mano en el juego. */
class Paths {
    public static function file(path:String):String
        return "assets/" + path.split("/").map(p -> StringTools.urlEncode(p)).join("/");

    public static function image(name:String, ext:String = "png"):String return file('images/$name.$ext');
    public static function sound(name:String, ext:String = "ogg"):String return file('sounds/$name.$ext');
    public static function music(name:String, ext:String = "ogg"):String return file('music/$name.$ext');
    public static function video(name:String, ext:String = "mp4"):String return file('videos/$name.$ext');
    public static function shader(name:String):String return file('shaders/$name.frag');
    public static function data(name:String):String return file('data/$name');
}
