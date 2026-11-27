import cube.*;
import cube.ui.*;

class App {
    static function main() {
        Game.start(new MenuScene());
    }
}

/** Every action works by tapping/clicking its button or with the keyboard. */
class MenuScene extends Scene {
    var logo:Sprite;
    var status:Text;
    var progressText:Text;
    var buttons:Array<{label:Text, key:String, action:Void->Void}> = [];
    var busy:Bool = false;
    var full:Bool = false;
    var wasDown:Bool = false;
    var dragging:Bool = false;
    var hapticsOn:Bool = true;
    var intensity:Float = 1;

    override function create() {
        logo = add(new Sprite(576, 296, Paths.image("logo")));

        var x = 40.0;
        function button(name:String, key:String, action:Void->Void) {
            var label = add(new Text(x, 40, name, 36));
            label.scrollFactor = 0;
            buttons.push({label: label, key: key, action: action});
            x += label.getWidth() + 44;
        }
        button("Message", "KeyM", showMessage);
        button("Notify", "KeyN", sendNotification);
        button("Progress", "KeyP", simulateDownload);
        button("Fullscreen", "KeyF", toggleFullscreen);
        button("Vibrate", "KeyV", longVibration);
        button("Quit", "Escape", quit);

        progressText = add(new Text(40, 120, " ", 32, "#7fd4ff"));
        status = add(new Text(40, 560, "Tap a button. Drag to move the square.", 28, "#aaaaaa"));
        progressText.scrollFactor = 0;
        status.scrollFactor = 0;

        // System-styled controls
        new Switch(3, 30, "Haptics", true, on -> hapticsOn = on);
        new Slider(3, 40, "Intensity", 1, value -> intensity = value);
        new Button(3, 52, "Test vibration", longVibration);
        new TabBar(["Home", "Settings"], index -> status.text = 'Tab $index');

        Assets.text(Paths.shader("pulse")).then(source -> {
            logo.shader = new Shader(source);
        });

        logo.scale = 0.1;
        Tween.to(logo, {scale: 1}, 0.8, Ease.backOut);
    }

    override function update(dt:Float) {
        var speed = 400 * dt;
        if (Input.key("ArrowLeft")) logo.x -= speed;
        if (Input.key("ArrowRight")) logo.x += speed;
        if (Input.key("ArrowUp")) logo.y -= speed;
        if (Input.key("ArrowDown")) logo.y += speed;
        logo.x += Input.axis(0) * speed;
        logo.y += Input.axis(1) * speed;

        updatePointer();

        for (button in buttons)
            if (Input.keyPressed(button.key)) button.action();

        if (Input.keyPressed("Space") || Input.buttonPressed(0)) {
            logo.angle += Math.PI / 4;
            camera.shake();
            vibrate(intensity, 200);
        }
    }

    function updatePointer() {
        var started = Input.pointerDown && !wasDown;
        wasDown = Input.pointerDown;
        if (!Input.pointerDown) dragging = false;

        if (started) {
            // A touch that starts on a button never drags the square
            dragging = true;
            for (button in buttons) {
                if (touches(button.label)) {
                    dragging = false;
                    vibrate(0.5, 30);
                    button.action();
                    break;
                }
            }
        }

        if (dragging) {
            logo.x = Input.pointerX - logo.getWidth() / 2;
            logo.y = Input.pointerY - logo.getHeight() / 2;
        }
    }

    /** Hit area with extra padding for fingers. */
    function touches(label:Text):Bool {
        var pad = 20;
        return Input.pointerX >= label.x - pad && Input.pointerX <= label.x + label.getWidth() + pad
            && Input.pointerY >= label.y - pad && Input.pointerY <= label.y + label.getHeight() + pad;
    }

    function sendNotification():Void {
        System.notify("Cube", "Hello from your game");
    }

    function vibrate(strength:Float, ms:Int):Void {
        if (hapticsOn) Haptics.vibrate(strength, ms);
    }

    function longVibration():Void {
        vibrate(intensity, 800);
        status.text = 'Vibrating: ${Math.round(intensity * 100)}%, 800 ms';
    }

    function quit():Void {
        System.close();
    }

    function showMessage():Void {
        System.messageBox("Cube", "Do you like it?", "confirm").then(yes -> {
            status.text = yes ? "Great!" : "We will keep improving";
        });
    }

    function toggleFullscreen():Void {
        full = !full;
        System.fullscreen(full);
    }

    function showProgress(value:Float) {
        var filled = Math.round(value * 20);
        var bar = "";
        for (i in 0...20) bar += i < filled ? "█" : "░";
        progressText.text = 'Download $bar ${Math.round(value * 100)}%';
    }

    function simulateDownload():Void {
        if (busy) return;
        busy = true;
        var activity = new LiveActivity("Download");
        var value = 0.0;
        showProgress(value);
        // haxe.Timer keeps ticking when the game loop (requestAnimationFrame) is paused
        var timer = new haxe.Timer(500);
        timer.run = () -> {
            value = Math.min(value + 0.025, 1);
            activity.update(value);
            showProgress(value);
            if (value >= 1) {
                timer.stop();
                activity.finish("Download complete");
                status.text = "Download complete";
                busy = false;
            }
        };
    }
}
