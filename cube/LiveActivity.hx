package cube;

/**
 * Actividad en curso (descarga, partida, temporizador).
 * Windows: progreso en la barra de tareas y notificación al terminar.
 * Android: notificación de progreso; en Android 16+ pide mostrarse como Live Update.
 * iOS (Dynamic Island): pendiente de su host.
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
