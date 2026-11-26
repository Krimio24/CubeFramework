package cube;

/**
 * Ongoing activity (download, match, timer).
 * Windows: taskbar progress and a notification when done.
 * Android: progress notification; on Android 16+ it asks to be shown as a Live Update.
 * iOS 16.2+: Lock Screen and Dynamic Island. Updates only while the app is running.
 */
class LiveActivity {
    var title:String;
    var finished:Bool = false;

    public function new(title:String) {
        this.title = title;
        System.progress(0, "loading", title);
    }

    public function update(value:Float):Void {
        if (!finished) System.progress(value, "normal", title);
    }

    public function finish(?message:String):Void {
        if (finished) return;
        finished = true;
        System.progress(0, "none");
        if (message != null) {
            System.notify(title, message);
            System.flash();
        }
    }
}
