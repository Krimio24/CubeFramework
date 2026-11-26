import cube.*;

class App {
    static function main() {
        Game.start(new MenuScene());
    }
}

class MenuScene extends Scene {
    var logo:Sprite;
    var info:Text;
    var busy:Bool = false;
    var full:Bool = false;
    var wasDown:Bool = false;

    override function create() {
        logo = add(new Sprite(576, 296, Paths.image("logo")));
        info = add(new Text(20, 20, "M: message  N: notify  P: progress  F: fullscreen  Esc: quit", 24));
        info.scrollFactor = 0;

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

        // Touch: tap the text to simulate a download; drag to move the square
        var tapped = Input.pointerDown && !wasDown;
        wasDown = Input.pointerDown;
        if (tapped && Collision.contains(info, Input.pointerX, Input.pointerY)) simulateDownload();
        else if (Input.pointerDown && !Collision.contains(info, Input.pointerX, Input.pointerY)) {
            logo.x = Input.pointerX - logo.getWidth() / 2;
            logo.y = Input.pointerY - logo.getHeight() / 2;
        }

        if (Input.keyPressed("Space") || Input.buttonPressed(0)) {
            logo.angle += Math.PI / 4;
            camera.shake();
            Haptics.controller(200);
        }

        if (Input.keyPressed("KeyM"))
            System.messageBox("Cube", "Do you like it?", "confirm").then(yes -> {
                info.text = yes ? "Great!" : "We will keep improving";
            });
        if (Input.keyPressed("KeyN")) System.notify("Cube", "Hello from your game");
        if (Input.keyPressed("KeyP")) simulateDownload();
        if (Input.keyPressed("KeyF")) {
            full = !full;
            System.fullscreen(full);
        }
        if (Input.keyPressed("Escape")) System.close();
    }

    function simulateDownload() {
        if (busy) return;
        busy = true;
        var activity = new LiveActivity("Download");
        var value = 0.0;
        // haxe.Timer keeps ticking when the game loop (requestAnimationFrame) is paused
        var timer = new haxe.Timer(500);
        timer.run = () -> {
            value += 0.025;
            activity.update(value);
            if (value >= 1) {
                timer.stop();
                activity.finish("Download complete");
                busy = false;
            }
        };
    }
}
