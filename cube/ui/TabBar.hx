package cube.ui;

/** Bar anchored to the bottom of the screen. */
class TabBar {
    public var selected(default, null):Int = 0;

    public function new(names:Array<String>, onSelect:Int->Void) {
        var doc = js.Browser.document;
        var element = doc.createDivElement();
        element.className = "tabs";
        var buttons:Array<js.html.ButtonElement> = [];
        for (index in 0...names.length) {
            var button = doc.createButtonElement();
            button.textContent = names[index];
            if (index == 0) button.className = "active";
            button.onclick = _ -> {
                buttons[selected].className = "";
                selected = index;
                button.className = "active";
                onSelect(index);
            };
            buttons.push(button);
            element.appendChild(button);
        }
        UI.add(element);
    }
}
