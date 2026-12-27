import Foundation

/// How the history is split into folders and written as menu titles.
enum MenuLayout {
    static func folders(count: Int, size: Int) -> [Range<Int>] {
        let size = max(size, 1)
        return stride(from: 0, to: count, by: size).map { $0..<min($0 + size, count) }
    }

    static func folderTitle(_ range: Range<Int>) -> String {
        range.count == 1 ? "\(range.upperBound)" : "\(range.lowerBound + 1) - \(range.upperBound)"
    }

    static func itemTitle(_ text: String, number: Int?, maxLength: Int) -> String {
        // Only the start is examined, so a very long copy does not slow the menu down.
        let line = text.prefix(maxLength * 4 + 200).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let title = line.count > maxLength ? line.prefix(maxLength) + "…" : line
        return number.map { "\($0). \(title)" } ?? title
    }

    static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
