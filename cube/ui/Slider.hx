package cube.ui;

/** Value from 0 to 1. */
class Slider {
    public var value(default, null):Float;

    public function new(x:Float, y:Float, text:String, initial:Float, onChange:Float->Void) {
        var doc = js.Browser.document;
        value = initial;
        var element = doc.createLabelElement();
        element.className = "slider";
        var label = doc.createSpanElement();
        label.textContent = text;
        var input = doc.createInputElement();
        input.type = "range";
        input.min = "0";
        input.max = "100";
        input.value = Std.string(Math.round(initial * 100));
        input.oninput = _ -> {
            value = Std.parseFloat(input.value) / 100;
            onChange(value);
        };
        element.appendChild(label);
        element.appendChild(input);
        UI.add(element, x, y);
    }
}
