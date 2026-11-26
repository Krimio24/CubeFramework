package cube._tools;

/**
 * Subconjunto de TOML: [secciones], textos, números, booleanos,
 * arreglos de una línea y comentarios. Las claves quedan como "seccion.clave".
 */
class Toml {
    public static function parse(content:String):Map<String, Dynamic> {
        var result = new Map<String, Dynamic>();
        var section = "";
        var number = 0;

        for (raw in content.split("\n")) {
            number++;
            var line = StringTools.trim(split(raw, "#".code)[0]);
            if (number == 1 && StringTools.startsWith(line, "\uFEFF")) line = line.substr(1);
            if (line == "") continue;

            if (StringTools.startsWith(line, "[") && StringTools.endsWith(line, "]")) {
                section = StringTools.trim(line.substring(1, line.length - 1));
                continue;
            }

            var eq = line.indexOf("=");
            if (eq < 1) throw 'cube.toml línea $number: se esperaba clave = valor';
            var key = StringTools.trim(line.substr(0, eq));
            var value = StringTools.trim(line.substr(eq + 1));
            result.set(section == "" ? key : '$section.$key', parseValue(value, number));
        }
        return result;
    }

    /** Separa por un carácter, ignorando lo que esté entre comillas. */
    static function split(text:String, separator:Int):Array<String> {
        var parts = [];
        var quote = 0;
        var start = 0;
        var i = 0;
        while (i < text.length) {
            var c = StringTools.fastCodeAt(text, i);
            if (quote != 0) {
                if (c == "\\".code && quote == '"'.code) i++;
                else if (c == quote) quote = 0;
            } else if (c == '"'.code || c == "'".code) {
                quote = c;
            } else if (c == separator) {
                parts.push(text.substring(start, i));
                start = i + 1;
            }
            i++;
        }
        parts.push(text.substr(start));
        return parts;
    }

    static function parseValue(value:String, line:Int):Dynamic {
        if (value == "true") return true;
        if (value == "false") return false;
        if (value.length >= 2 && value.charAt(0) == "'" && StringTools.endsWith(value, "'"))
            return value.substring(1, value.length - 1);
        if (value.length >= 2 && value.charAt(0) == '"' && StringTools.endsWith(value, '"')) {
            var inner = value.substring(1, value.length - 1);
            return ~/\\(["\\nt])/g.map(inner, r -> switch (r.matched(1)) {
                case "n": "\n";
                case "t": "\t";
                case other: other;
            });
        }
        if (StringTools.startsWith(value, "[") && StringTools.endsWith(value, "]")) {
            var items:Array<Dynamic> = [];
            for (part in split(value.substring(1, value.length - 1), ",".code)) {
                var item = StringTools.trim(part);
                if (item != "") items.push(parseValue(item, line));
            }
            return items;
        }
        if (~/^-?[0-9]+$/.match(value)) return Std.parseInt(value);
        if (~/^-?[0-9]+\.[0-9]+$/.match(value)) return Std.parseFloat(value);
        throw 'cube.toml línea $line: valor no soportado: $value';
    }
}
