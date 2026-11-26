import cube._tools.Packer;
import cube._tools.Toml;
import haxe.io.Bytes;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

/** haxelib run cube <new|build|run|clean> */
class Run {
    static var config:Map<String, Dynamic>;

    /** Library folder (haxelib run starts there). */
    static var libDir:String;

    static function main() {
        libDir = Sys.getCwd();
        var args = Sys.args();
        // haxelib appends the caller's folder as the last argument
        if (Sys.getEnv("HAXELIB_RUN") == "1") Sys.setCwd(args.pop());

        try {
            switch (args[0]) {
                case "new" if (args.length == 2): create(args[1]);
                case "build" if (args[1] == "android"): buildAndroid();
                case "build" if (args[1] == "ios"): buildIos();
                case "build": build();
                case "update": update();
                case "run": Sys.exit(launch(build()));
                case "clean": clean();
                default: Sys.println("Usage: haxelib run cube new <folder> | build [windows|android|ios] | update | run | clean");
            }
        } catch (e:haxe.Exception) {
            Sys.println("Error: " + e.message);
            Sys.exit(1);
        }
    }

    static function load():Void {
        if (!FileSystem.exists("cube.toml")) throw "There is no cube.toml in this folder";
        config = Toml.parse(File.getContent("cube.toml"));
    }

    static function get<T>(key:String, fallback:T):T {
        return config.exists(key) ? cast config.get(key) : fallback;
    }

    static function mkdir(path:String):Void {
        FileSystem.createDirectory(path);
    }

    static function runHaxe(args:Array<String>):Void {
        if (Sys.command("haxe", args) != 0) throw "Compilation failed";
    }

    /** Rebuilds only the app and paks. With the app open, press F5. */
    static function update():Void {
        build(true);
    }

    /** Compiles the UI: Haxe -> JS. */
    static function compileApp(temp:String):Void {
        var main:String = get("app.main", "App");
        var source:String = get("app.source", "src");
        var dce:String = get("build.dce", "full");
        var args = ["-cp", source, "-lib", "cube", "-main", main, "-js", '$temp/app.js', "-dce", dce, "-D", "js-es=6"];
        var defines:Array<String> = get("build.defines", []);
        for (d in defines) args = args.concat(["-D", d]);
        var libraries:Array<String> = get("build.libraries", []);
        for (l in libraries) args = args.concat(["-lib", l]);
        runHaxe(args);
    }

    static function buildAndroid():Void {
        load();
        var title:String = get("window.title", get("project.name", "App"));
        var assets:String = get("assets.source", "assets");
        var output:String = get("build.output", "export");
        var appId:String = get("android.id", "com.cube.app");
        if (!~/^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$/.match(appId))
            throw 'Invalid android.id: $appId';

        var temp = '$output/.cube';
        var project = '$output/android';
        mkdir(temp);

        Sys.println("[1/3] App (Haxe -> JS)");
        compileApp(temp);

        Sys.println("[2/3] Android project");
        var escaped = StringTools.htmlEscape(title).split("\\").join("\\\\").split("'").join("\\'").split('"').join('\\"');
        if (StringTools.startsWith(escaped, "@") || StringTools.startsWith(escaped, "?")) escaped = "\\" + escaped;
        copyTemplate(Path.join([libDir, "android"]), project, [
            "@APP_ID@" => appId,
            "@VERSION_CODE@" => Std.string(get("android.version_code", 1)),
            "@VERSION@" => (get("project.version", "1.0.0") : String).split("'").join(""),
            "@ORIENTATION@" => (get("android.orientation", "sensorLandscape") : String),
            "@TITLE@" => escaped,
            "@DEBUG@" => (get("build.debug", false) ? "true" : "false")
        ]);

        mkdir('$project/app/src/main/assets');
        var shim = "<script>(()=>{let n=0;const p={};window.__cubeResolve=(i,r)=>{const f=p[i];delete p[i];if(f)f(r)};"
            + "window.__cube=s=>new Promise(r=>{p[++n]=r;CubeAndroid.call(n,s)})})();</script>\n";
        pack(temp, '$project/app/src/main/assets', title, assets, shim);

        ensureJavaHome();
        var gradle = findGradle();
        if (gradle == null) {
            Sys.println('Gradle not found. Open "$project" in Android Studio and build the APK.');
            return;
        }
        if (Sys.command(gradle, ["-p", project, "assembleDebug"]) != 0) throw "Gradle failed";
        Sys.println('Done: $project/app/build/outputs/apk/debug/app-debug.apk');
    }

    static function ensureJavaHome():Void {
        var current = Sys.getEnv("JAVA_HOME");
        if (current != null && FileSystem.exists(current)) return;
        var candidates = [
            "C:/Program Files/Android/Android Studio/jbr",
            (Sys.getEnv("LOCALAPPDATA") ?? "") + "/Programs/Android Studio/jbr"
        ];
        for (dir in candidates) {
            if (FileSystem.exists(dir)) {
                Sys.putEnv("JAVA_HOME", dir);
                return;
            }
        }
    }

    static function findGradle():Null<String> {
        if (Sys.command("gradle", ["-v"]) == 0) return "gradle";
        if (Sys.systemName() != "Windows") return null;
        var dists = (Sys.getEnv("USERPROFILE") ?? "") + "/.gradle/wrapper/dists";
        if (!FileSystem.exists(dists)) return null;
        var entries = FileSystem.readDirectory(dists);
        entries.sort((a, b) -> a == "gradle-8.13-bin" ? -1 : (b == "gradle-8.13-bin" ? 1 : Reflect.compare(b, a)));
        for (dist in entries) {
            var base = '$dists/$dist';
            if (!FileSystem.isDirectory(base)) continue;
            for (hash in FileSystem.readDirectory(base)) {
                var sub = '$base/$hash';
                if (!FileSystem.isDirectory(sub)) continue;
                for (ver in FileSystem.readDirectory(sub)) {
                    var bat = '$sub/$ver/bin/gradle.bat';
                    if (FileSystem.exists(bat)) return bat;
                }
            }
        }
        return null;
    }

    /** Generates the iOS project. Building it requires macOS (see .github/workflows/ios.yml). */
    static function buildIos():Void {
        load();
        var title:String = get("window.title", get("project.name", "App"));
        var assets:String = get("assets.source", "assets");
        var output:String = get("build.output", "export");
        var appId:String = get("ios.id", "com.cube.app");
        if (!~/^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$/.match(appId)) throw 'Invalid ios.id: $appId';

        var temp = '$output/.cube';
        var project = '$output/ios';
        mkdir(temp);

        Sys.println("[1/3] App (Haxe -> JS)");
        compileApp(temp);

        Sys.println("[2/3] iOS project");
        copyTemplate(Path.join([libDir, "ios"]), project, [
            "@APP_ID@" => appId,
            "@VERSION_CODE@" => Std.string(get("ios.version_code", 1)),
            "@VERSION@" => (get("project.version", "1.0.0") : String).split('"').join(""),
            "@TITLE@" => haxe.Json.stringify(title),
            "@DEBUG@" => (get("build.debug", false) ? "true" : "false")
        ]);

        mkdir('$project/Resources');
        // Bridge, native vibration and on-screen errors (no inspector without a Mac)
        var shim = "<script>(()=>{window.__cube=s=>window.webkit.messageHandlers.cube.postMessage(s);"
            + "navigator.vibrate=ms=>{window.__cube('vibrate|'+ms);return true};"
            + "const show=m=>{let d=document.getElementById('cube-errors');if(!d){d=document.createElement('pre');d.id='cube-errors';"
            + "d.style.cssText='position:fixed;left:0;bottom:0;right:0;margin:0;padding:8px;background:#600;color:#fff;font-size:11px;white-space:pre-wrap;z-index:9999;pointer-events:none';"
            + "(document.body||document.documentElement).appendChild(d)}d.textContent+=m+String.fromCharCode(10)};"
            + "addEventListener('error',e=>show(e.message||'Failed to load a resource'),true);"
            + "addEventListener('unhandledrejection',e=>show(String(e.reason)));"
            + "const log=console.error.bind(console);console.error=(...a)=>{log(...a);show(a.join(' '))}})();</script>\n";
        pack(temp, '$project/Resources', title, assets, shim);
        Sys.println('Project generated at $project');
    }

    static function copyTemplate(from:String, to:String, values:Map<String, String>):Void {
        mkdir(to);
        for (entry in FileSystem.readDirectory(from)) {
            var source = Path.join([from, entry]);
            var target = '$to/$entry';
            if (FileSystem.isDirectory(source)) {
                copyTemplate(source, target, values);
                continue;
            }
            var content = File.getContent(source);
            // "@string/..." and "@android:..." do not match these placeholders
            for (key => value in values) content = content.split(key).join(value);
            File.saveContent(target, content);
        }
    }

    static function build(appOnly:Bool = false):String {
        load();
        if (Sys.systemName() != "Windows") throw "This target can only be built on Windows for now";

        var name:String = get("project.name", "App");
        var assets:String = get("assets.source", "assets");
        var output:String = get("build.output", "export");
        var title:String = get("window.title", name);
        var width:Int = get("window.width", 1280);
        var height:Int = get("window.height", 720);
        var debug:Bool = get("build.debug", false);
        var console:Bool = get("window.console", false);

        var temp = '$output/.cube';
        var target = '$output/windows';
        mkdir('$temp/host');
        mkdir(target);

        Sys.println("[1/3] App (Haxe -> JS)");
        compileApp(temp);

        if (appOnly) {
            pack(temp, target, title, assets);
            Sys.println("App updated. Press F5 in the window.");
            return "";
        }

        Sys.println("[2/3] Host (Haxe -> C++)");
        var host = [
            "import haxe.io.Path;",
            "import cube._backend.window.WindowsWindowBackend;",
            "class CubeHost {",
            "    static function main() {",
            "        var dir = Path.directory(Sys.programPath());",
            '        var code = WindowsWindowBackend.open(${quote(title)}, $width, $height, dir, $debug);',
            '        if (code != 0) { WindowsWindowBackend.showError("Could not start, code " + code); Sys.exit(code); }',
            "    }",
            "}"
        ].join("\n");
        File.saveContent('$temp/host/CubeHost.hx', host);
        runHaxe(["-cp", '$temp/host', "-lib", "cube", "-main", "CubeHost", "-D", "HXCPP_M64", "-cpp", '$temp/cpp']);

        pack(temp, target, title, assets);

        var exe = '$target/$name.exe';
        File.copy('$temp/cpp/CubeHost.exe', exe);
        if (!console) hideConsole(exe);
        Sys.println('Done: $exe');
        return exe;
    }

    static function pack(temp:String, target:String, title:String, assets:String, head:String = ""):Void {
        Sys.println("[3/3] Packing");
        var html = '<!DOCTYPE html>\n<html>\n<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no"><title>${StringTools.htmlEscape(title)}</title></head>\n'
            + '<body>\n' + head + '<script src="app.js"></script>\n</body>\n</html>\n';
        Packer.write([
            {name: "index.html", data: Bytes.ofString(html)},
            {name: "app.js", data: File.getBytes('$temp/app.js')}
        ], '$target/app.pak');

        var files:Array<{name:String, data:Bytes}> = [];
        Packer.collect(assets, files);
        Packer.write(files, '$target/assets.pak');
    }

    /** Marks the executable as a GUI app (PE Subsystem field). */
    static function hideConsole(exe:String):Void {
        var data = File.getBytes(exe);
        var header = data.getInt32(0x3C);
        if (data.getInt32(header) != 0x4550) throw "The executable is not a valid PE file";
        data.setUInt16(header + 24 + 68, 2);
        File.saveBytes(exe, data);
    }

    static function quote(text:String):String {
        return '"' + StringTools.replace(StringTools.replace(text, "\\", "\\\\"), '"', '\\"') + '"';
    }

    static function launch(exe:String):Int {
        return Sys.command(Path.normalize(FileSystem.absolutePath(exe)).split("/").join("\\"), []);
    }

    static function clean():Void {
        load();
        var output:String = get("build.output", "export");
        remove('$output/.cube');
        remove('$output/windows');
        remove('$output/android');
        remove('$output/ios');
    }

    static function remove(path:String):Void {
        if (!FileSystem.exists(path)) return;
        if (!FileSystem.isDirectory(path)) {
            FileSystem.deleteFile(path);
            return;
        }
        for (entry in FileSystem.readDirectory(path)) remove('$path/$entry');
        FileSystem.deleteDirectory(path);
    }

    static function create(folder:String):Void {
        if (FileSystem.exists(folder)) throw 'The folder already exists: $folder';
        mkdir('$folder/src');
        mkdir('$folder/assets/images');
        File.saveContent('$folder/cube.toml', '[project]\nname = "App"\n\n[app]\nmain = "App"\nsource = "src"\n\n'
            + '[window]\ntitle = "My App"\nwidth = 1280\nheight = 720\n\n[build]\ndebug = true\n');
        File.saveContent('$folder/src/App.hx', 'class App {\n    static function main() {\n        cube.Game.start(new cube.Scene());\n    }\n}\n');
        Sys.println('Project created at $folder');
    }
}
