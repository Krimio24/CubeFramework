package cube;

import js.Browser;
import js.html.AudioElement;

class Audio {
    static var music:AudioElement;

    static function make(path:String, volume:Float):AudioElement {
        var audio = Browser.document.createAudioElement();
        audio.src = path;
        audio.volume = volume;
        return audio;
    }

    static function start(audio:AudioElement):Void {
        // Algunos WebViews bloquean el audio hasta el primer clic o tecla
        js.Syntax.code("{0}.play().catch(e => console.warn(e.message))", audio);
    }

    public static function play(path:String, volume:Float = 1):Void {
        start(make(path, volume));
    }

    public static function playMusic(path:String, volume:Float = 1, loop:Bool = true):Void {
        stopMusic();
        music = make(path, volume);
        music.loop = loop;
        start(music);
    }

    public static function stopMusic():Void {
        if (music != null) music.pause();
        music = null;
    }
}
