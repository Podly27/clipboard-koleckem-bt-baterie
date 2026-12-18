import Cocoa
import Darwin
import IOKit
import CoreBluetooth

final class Delegate: NSObject, NSApplicationDelegate {
    let middlePaste = MiddlePaste()
    let stayAvailable = StayAvailable()
    let keyboardSwitch = KeyboardSwitch()
    let battery = BatteryService()
    let updates = UpdateChecker()
    var permissionTimer: Timer?
    var items: [NSStatusItem] = []
    var timer: Timer?
    func applicationDidFinishLaunching(_ notification: Notification) {
        for _ in 0..<2 { items.append(NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)) }
        battery.onChange = { [weak self] in self?.refresh() }
        battery.start()
        updates.start()
        middlePaste.start()
        keyboardSwitch.start()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.middlePaste.start(); self?.keyboardSwitch.start() }
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.battery.readSystemBatteries(); self?.battery.pollBluetooth(); self?.refresh() }
    }
    @objc func refreshNow() { battery.readSystemBatteries(); battery.pollBluetooth(); refresh() }
    @objc func refresh() {
        let found = battery.snapshot()
        for index in 0..<2 {
            let matches = found.filter { device in
                let n = device.name.lowercased()
                return index == 0 ? n == "eternico mv400" : n.replacingOccurrences(of: "-", with: "") == "etk200fbt1"
            }
            let device = matches.first(where: { $0.percent != nil }) ?? matches.first
            let percent = device?.percent
            let isCharging = battery.isCharging(name: device?.name)
            let color: NSColor = percent.map { $0 <= 20 ? .systemRed : ($0 <= 30 ? .systemOrange : .systemGreen) } ?? .secondaryLabelColor
            let symbol = index == 0 ? "computermouse.fill" : "keyboard.fill"
            if let original = NSImage(systemSymbolName: symbol, accessibilityDescription: index == 0 ? tr("Myš", "Mouse") : tr("Klávesnice", "Keyboard")) {
                let image = NSImage(size: NSSize(width: 23, height: 18), flipped: false) { rect in
                    original.draw(in: rect)
                    color.setFill()
                    rect.fill(using: .sourceAtop)
                    return true
                }
                image.isTemplate = false
                items[index].button?.image = image
            }
            items[index].button?.title = (isCharging ? " ⚡" : "") + (percent.map { " \($0)%" } ?? " ?")
            items[index].button?.toolTip = device?.name ?? (index == 0 ? "Eternico MV400" : "ETK200FBT1")
            let menu = NSMenu()
            menu.addItem(withTitle: device?.name ?? tr("Zařízení nenalezeno", "Device not found"), action: nil, keyEquivalent: "")
            menu.addItem(withTitle: percent.map { tr("Baterie", "Battery") + ": \($0) %" } ?? tr("macOS neposkytuje stav baterie", "Battery level unavailable"), action: nil, keyEquivalent: "")
            menu.addItem(withTitle: tr("Baterie BT 1.7", "BT Battery 1.7"), action: nil, keyEquivalent: "")
            menu.addItem(.separator())
            let refresh = menu.addItem(withTitle: tr("Obnovit (automaticky každou minutu)", "Refresh (automatic every minute)"), action: #selector(refreshNow), keyEquivalent: "r")
            refresh.target = self
            menu.addItem(withTitle: middlePaste.status, action: nil, keyEquivalent: "")
            let pasteItem = menu.addItem(withTitle: tr("Vkládání označeného textu kolečkem", "Middle-click to paste selected text"), action: #selector(togglePaste), keyEquivalent: "")
            pasteItem.target = self
            pasteItem.state = middlePaste.enabled ? .on : .off
            let shortcut = menu.addItem(withTitle: tr("CZ/EN: Option nebo Win + levý Shift", "CZ/EN: Option or Win + Left Shift"), action: #selector(toggleLayout), keyEquivalent: "")
            shortcut.target = self
            shortcut.state = keyboardSwitch.enabled ? .on : .off
            let available = menu.addItem(withTitle: tr("Stále dostupný", "Stay available"), action: #selector(toggleAvailable), keyEquivalent: "")
            available.target = self
            available.state = stayAvailable.enabled ? .on : .off
            let clear = menu.addItem(withTitle: tr("Vymazat historii", "Clear clipboard history"), action: #selector(clearHistory), keyEquivalent: "")
            clear.target = self
            let update = menu.addItem(withTitle: tr("Zkontrolovat aktualizace…", "Check for updates…"), action: #selector(checkUpdates), keyEquivalent: "")
            update.target = self
            let access = menu.addItem(withTitle: tr("Povolit Zpřístupnění…", "Enable Accessibility…"), action: #selector(accessibility), keyEquivalent: "")
            access.target = self
            let settings = menu.addItem(withTitle: tr("Nastavení Bluetooth…", "Bluetooth Settings…"), action: #selector(bluetooth), keyEquivalent: "")
            settings.target = self
            menu.addItem(withTitle: tr("Ukončit", "Quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            items[index].menu = menu
        }
    }
    @objc func checkUpdates() { updates.check(manual: true) }
    @objc func clearHistory() { middlePaste.clearHistory(); refresh() }
    @objc func toggleAvailable() { stayAvailable.toggle(); refresh() }
    @objc func toggleLayout() { keyboardSwitch.toggle(); refresh() }
    @objc func togglePaste() { middlePaste.toggle(); refresh() }
    @objc func accessibility() { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!) }
    @objc func bluetooth() { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings")!) }
}
// Prevent the project copy and installed copy handling the same shortcut.
let lockPath = FileManager.default.temporaryDirectory.appendingPathComponent("cz.local.bateriebt.lock").path
let instanceLock = open(lockPath, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, S_IRUSR | S_IWUSR)
if instanceLock < 0 || flock(instanceLock, LOCK_EX | LOCK_NB) != 0 { exit(0) }
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
