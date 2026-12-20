// Stand-ins for the Apple-only pieces LibraryViewModel touches, so the view
// model can be exercised with plain swiftc. Each shim is compiled only where
// the real thing is missing.

import Foundation

#if !canImport(Combine)
protocol ObservableObject: AnyObject {}

@propertyWrapper
struct Published<Value> {
    var wrappedValue: Value
    init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
}
#endif

#if !canImport(Darwin)
/// In-memory iCloud key-value store. Tests reach into `storage` to play the
/// part of a second device.
final class NSUbiquitousKeyValueStore {
    static let `default` = NSUbiquitousKeyValueStore()
    static let didChangeExternallyNotification = Notification.Name("NSUbiquitousKeyValueStoreDidChangeExternally")

    var storage: [String: Any] = [:]

    func data(forKey k: String) -> Data? { storage[k] as? Data }
    func double(forKey k: String) -> Double { storage[k] as? Double ?? 0 }
    func bool(forKey k: String) -> Bool { storage[k] as? Bool ?? false }
    func longLong(forKey k: String) -> Int64 { storage[k] as? Int64 ?? 0 }
    func set(_ v: Data?, forKey k: String) { storage[k] = v }
    func set(_ v: Double, forKey k: String) { storage[k] = v }
    func set(_ v: Bool, forKey k: String) { storage[k] = v }
    func set(_ v: Int64, forKey k: String) { storage[k] = v }
    func removeObject(forKey k: String) { storage.removeValue(forKey: k) }
    @discardableResult func synchronize() -> Bool { true }
}
#endif

/// The real SettingsViewModel pulls in StoreKit and UserNotifications. The
/// library only needs these three members from it.
final class SettingsViewModel {
    var settings = AppSettings()
    var srsActive = false
    func recordCalibration(_ adjustedTimes: [Double]) {
        settings.tempoProfile.samples.append(contentsOf: adjustedTimes)
        settings.tempoProfile.sessions += 1
    }
}

// SwiftUI is never imported by the test build, so this is always needed.
extension Array {
    /// SwiftUI's `move(fromOffsets:toOffset:)`, same semantics.
    mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.sorted().map { self[$0] }
        let before = source.filter { $0 < destination }.count
        for i in source.sorted(by: >) { remove(at: i) }
        insert(contentsOf: moving, at: destination - before)
    }
}
