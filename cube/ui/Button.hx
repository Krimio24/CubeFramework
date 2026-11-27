package cube.ui;

class Button {
    public var element(default, null):js.html.ButtonElement;

    public function new(x:Float, y:Float, text:String, onClick:Void->Void) {
        element = js.Browser.document.createButtonElement();
        element.className = "btn";
        element.textContent = text;
        element.onclick = _ -> onClick();
        UI.add(element, x, y);
    }
}
