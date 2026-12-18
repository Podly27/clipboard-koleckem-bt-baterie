import Foundation

struct PasteSnapshot {
    let processID: Int32
    let clipboardRevision: Int
    let inputRevision: Int
    func allows(processID: Int32?, clipboardRevision: Int, inputRevision: Int, enabled: Bool) -> Bool {
        enabled && processID == self.processID &&
        clipboardRevision == self.clipboardRevision && inputRevision == self.inputRevision
    }
}
enum BatteryPolicy {
    static func fresh(_ measured: Date, now: Date = Date()) -> Bool {
        let age = now.timeIntervalSince(measured)
        return age >= 0 && age < 125
    }
}
