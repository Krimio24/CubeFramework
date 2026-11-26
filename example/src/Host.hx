import haxe.io.Path;

class Host {
    static function main() {
        var dir = Path.directory(Sys.programPath());
        new cube.Window(800, 600, "Mi App Cube").open(Path.join([dir, "index.html"]), true);
    }
}
