import Cocoa
import Darwin
import IOKit
import CoreBluetooth

struct Device { let name: String; let percent: Int? }
final class BatteryService: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    var central: CBCentralManager!
    var onChange: (() -> Void)?
    func start() { central = CBCentralManager(delegate: self, queue: .main); readSystemBatteries() }
    var peripherals: [CBPeripheral] = []
    var levels: [UUID: (Int, Date)] = [:]
    var charging: [UUID: (Bool, Date)] = [:]
    func pollBluetooth() {
        guard central.state == .poweredOn else { return }
        let connected = central.retrieveConnectedPeripherals(withServices: [CBUUID(string: "1812"), CBUUID(string: "180F")])
        let known = Set(peripherals.map { $0.identifier })
        for p in connected where !known.contains(p.identifier) {
            peripherals.append(p); p.delegate = self; central.connect(p)
        }
        for p in peripherals where p.state == .connected {
            for s in p.services ?? [] {
                for c in s.characteristics ?? [] where c.properties.contains(.read) { p.readValue(for: c) }
            }
        }
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        levels.removeValue(forKey: p.identifier)
        charging.removeValue(forKey: p.identifier)
        peripherals.removeAll { $0.identifier == p.identifier }
        onChange?()
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        peripherals.removeAll { $0.identifier == p.identifier }
        levels.removeValue(forKey: p.identifier)
        onChange?()
    }
    var systemDevices: [Device] = []
    var systemReadAt = Date.distantPast
    var readingSystem = false
    var registryDevices: [Device] = []
    var registryReadAt = Date.distantPast

    func readSystemBatteries() {
        guard !readingSystem else { return }
        readingSystem = true
        DispatchQueue.global(qos: .utility).async {
            let process = Process(); let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
            process.arguments = ["SPBluetoothDataType", "-json"]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            var devices: [Device] = []
            do {
                try process.run()
                let deadline = DispatchWorkItem { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 10, execute: deadline)
                defer { deadline.cancel() }
                var data = Data()
                while true {
                    let chunk = pipe.fileHandleForReading.availableData
                    if chunk.isEmpty { break }
                    guard data.count + chunk.count <= 8_388_608 else {
                        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
                        break
                    }
                    data.append(chunk)
                }
                process.waitUntilExit()
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any], let reports = json["SPBluetoothDataType"] as? [[String: Any]] {
                    for report in reports {
                        for group in report["device_connected"] as? [[String: [String: Any]]] ?? [] {
                            for (name, values) in group {
                                let raw = values["device_batteryLevelMain"] ?? values["device_batteryLevel"]
                                let percent: Int? = (raw as? NSNumber)?.intValue ?? (raw as? String).flatMap { Int($0.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)) }
                                devices.append(Device(name: name, percent: percent.flatMap { (0...100).contains($0) ? $0 : nil }))
                            }
                        }
                    }
                }
            } catch { }
            let result = devices
            DispatchQueue.main.async {
                self.systemDevices = result; self.systemReadAt = Date(); self.readingSystem = false; self.onChange?()
            }
        }
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn { pollBluetooth() }
        else { peripherals.removeAll(); levels.removeAll(); charging.removeAll(); onChange?() }
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([CBUUID(string: "180F")])
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] { peripheral.discoverCharacteristics([CBUUID(string: "2A19"), CBUUID(string: "2BED")], for: service) }
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for c in service.characteristics ?? [] {
            if c.properties.contains(.read) { peripheral.readValue(for: c) }
            if (c.properties.contains(.notify) || c.properties.contains(.indicate)) { peripheral.setNotifyValue(true, for: c) }
        }
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }
        if characteristic.uuid == CBUUID(string: "2A19"), let value = data.first, value <= 100 {
            levels[peripheral.identifier] = (Int(value), Date())
        } else if characteristic.uuid == CBUUID(string: "2BED"), data.count >= 3 {
            let bytes = Array(data)
            let state = (bytes[1] >> 5) & 3
            charging[peripheral.identifier] = state == 0 ? nil : (state == 1, Date())
        }
        onChange?()
    }

    func devices() -> [Device] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDDevice"), &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }
        var result: [Device] = []
        while true {
            let service = IOIteratorNext(iterator)
            if service == 0 { break }
            defer { IOObjectRelease(service) }
            func property(_ key: String) -> Any? { IORegistryEntrySearchCFProperty(service, kIOServicePlane, key as CFString, kCFAllocatorDefault, IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)) }
            guard let name = property("Product") as? String else { continue }
            let battery = property("BatteryPercent") as? NSNumber
            let value = battery?.intValue
            result.append(Device(name: name, percent: value.flatMap { (0...100).contains($0) ? $0 : nil }))
        }
        return result
    }
    func snapshot() -> [Device] {
        if Date().timeIntervalSince(registryReadAt) > 60 {
            registryDevices = devices(); registryReadAt = Date()
        }
        let ble = peripherals.filter { $0.state == .connected }.map { p in
            Device(name: p.name ?? "", percent: levels[p.identifier].flatMap { BatteryPolicy.fresh($0.1) ? $0.0 : nil })
        }
        let system = BatteryPolicy.fresh(systemReadAt) ? systemDevices : []
        return ble + system + registryDevices
    }
    func isCharging(name: String?) -> Bool {
        peripherals.contains { p in
            guard p.state == .connected, p.name == name, let value = charging[p.identifier] else { return false }
            return value.0 && BatteryPolicy.fresh(value.1)
        }
    }
}
