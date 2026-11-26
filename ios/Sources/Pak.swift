import Foundation

/// Reads the CPAK format (little-endian integers).
struct Pak {
    private let data: Data
    private var entries: [String: Range<Int>] = [:]

    init?(name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "pak"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count >= 9, data.prefix(4) == Data("CPAK".utf8), data[4] == 1
        else { return nil }
        self.data = data

        var position = 5
        func number(_ bytes: Int) -> Int? {
            guard position + bytes <= data.count else { return nil }
            var value = 0
            for i in 0..<bytes { value |= Int(data[position + i]) << (8 * i) }
            position += bytes
            return value
        }

        guard let count = number(4) else { return nil }
        var index: [(String, Int, Int)] = []
        for _ in 0..<count {
            guard let length = number(2), position + length <= data.count else { return nil }
            let file = String(decoding: data[position..<position + length], as: UTF8.self)
            position += length
            guard let offset = number(4), let size = number(4) else { return nil }
            index.append((file, offset, size))
        }
        for (file, offset, size) in index {
            let start = position + offset
            guard start + size <= data.count else { return nil }
            entries[file] = start..<start + size
        }
    }

    func read(_ name: String) -> Data? {
        guard let range = entries[name] else { return nil }
        return data.subdata(in: range)
    }
}
