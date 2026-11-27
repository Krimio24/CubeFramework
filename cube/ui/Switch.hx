package cube.ui;

class Switch {
    public var value(default, null):Bool;

    public function new(x:Float, y:Float, text:String, initial:Bool, onChange:Bool->Void) {
        var doc = js.Browser.document;
        value = initial;
        var element = doc.createButtonElement();
        element.className = initial ? "switch on" : "switch";
        var track = doc.createSpanElement();
        track.className = "track";
        var thumb = doc.createSpanElement();
        thumb.className = "thumb";
        track.appendChild(thumb);
        var label = doc.createSpanElement();
        label.textContent = text;
        element.appendChild(track);
        element.appendChild(label);
        element.onclick = _ -> {
            value = !value;
            element.className = value ? "switch on" : "switch";
            onChange(value);
        };
        UI.add(element, x, y);
    }
}
