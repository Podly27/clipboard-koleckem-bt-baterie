import Foundation

struct ClipboardHistory {
    private(set) var entries: [String] = []
    let maximumBytes = 1_048_576
    mutating func record(_ text: String) {
        guard !text.isEmpty, text.utf8.count <= maximumBytes else { return }
        entries.removeAll { $0 == text }
        entries.insert(text, at: 0)
        if entries.count > 10 { entries.removeLast(entries.count - 10) }
    }
    mutating func clear() { entries.removeAll() }
}
