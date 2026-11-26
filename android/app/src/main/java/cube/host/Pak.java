package cube.host;

import android.content.res.AssetManager;

import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

/** Lee el formato CPAK (enteros little endian) desde los assets del APK. */
final class Pak {
    static final class Entry {
        final long offset;
        final int size;

        Entry(long offset, int size) {
            this.offset = offset;
            this.size = size;
        }
    }

    private final AssetManager assets;
    private final String file;
    private final Map<String, Entry> entries = new HashMap<>();
    private long dataStart;

    Pak(AssetManager assets, String file) throws IOException {
        this.assets = assets;
        this.file = file;

        try (DataInputStream in = new DataInputStream(assets.open(file))) {
            byte[] magic = new byte[5];
            in.readFully(magic);
            if (!new String(magic, 0, 4, StandardCharsets.US_ASCII).equals("CPAK") || magic[4] != 1)
                throw new IOException("Pak no válido: " + file);

            int count = Integer.reverseBytes(in.readInt());
            long position = 9;
            for (int i = 0; i < count; i++) {
                int length = Short.reverseBytes(in.readShort()) & 0xFFFF;
                byte[] name = new byte[length];
                in.readFully(name);
                int offset = Integer.reverseBytes(in.readInt());
                int size = Integer.reverseBytes(in.readInt());
                entries.put(new String(name, StandardCharsets.UTF_8), new Entry(offset, size));
                position += 10 + length;
            }
            dataStart = position;
        }
    }

    Entry find(String name) {
        return entries.get(name);
    }

    byte[] read(Entry entry, int from, int length) throws IOException {
        try (InputStream in = assets.open(file)) {
            long left = dataStart + entry.offset + from;
            while (left > 0) {
                long skipped = in.skip(left);
                if (skipped <= 0) throw new IOException("Pak incompleto: " + file);
                left -= skipped;
            }
            byte[] data = new byte[length];
            new DataInputStream(in).readFully(data);
            return data;
        }
    }
}
