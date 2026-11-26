package cube._tools;

import haxe.io.Bytes;
import sys.FileSystem;
import sys.io.File;

/** Formato: "CPAK", versión, cantidad, índice (nombre, posición, tamaño) y datos. */
class Packer {
    public static function collect(root:String, files:Array<{name:String, data:Bytes}>, rel:String = ""):Void {
        var dir = rel == "" ? root : '$root/$rel';
        if (!FileSystem.exists(dir)) return;
        var entries = FileSystem.readDirectory(dir);
        entries.sort(Reflect.compare);

        for (entry in entries) {
            var path = rel == "" ? entry : '$rel/$entry';
            if (FileSystem.isDirectory('$root/$path')) collect(root, files, path);
            else files.push({name: path, data: File.getBytes('$root/$path')});
        }
    }

    public static function write(files:Array<{name:String, data:Bytes}>, output:String):Void {
        var out = File.write(output, true);
        out.writeString("CPAK");
        out.writeByte(1);
        out.writeInt32(files.length);

        var offset = 0;
        for (f in files) {
            var name = Bytes.ofString(f.name);
            out.writeUInt16(name.length);
            out.write(name);
            out.writeInt32(offset);
            out.writeInt32(f.data.length);
            offset += f.data.length;
        }
        for (f in files) out.write(f.data);
        out.close();
    }
}
