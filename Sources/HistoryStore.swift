import CryptoKit
import Foundation
import Security

/// Text history, newest first. Memory only, unless given a key: then also saved as one AES-GCM encrypted file.
struct HistoryStore {
    static let maxItemBytes = 200_000

    private(set) var items: [String] = []
    private var limit: Int
    /// Nil when saving is off or the Keychain is unavailable: nothing is then written to disk.
    private var key: SymmetricKey?
    private let file: URL

    var isPersistent: Bool { key != nil }

    init(file: URL, key: SymmetricKey?, limit: Int = 30) {
        self.file = file
        self.key = key
        self.limit = limit
        if let key { items = Array(Self.load(file, key: key).prefix(limit)) }
    }

    mutating func setLimit(_ newLimit: Int) {
        limit = newLimit
        guard items.count > limit else { return }
        items = Array(items.prefix(limit))
        save()
    }

    private static func load(_ file: URL, key: SymmetricKey) -> [String] {
        guard let sealed = try? Data(contentsOf: file) else { return [] }
        do {
            let plain = try AES.GCM.open(AES.GCM.SealedBox(combined: sealed), using: key)
            return try JSONDecoder().decode([String].self, from: plain)
        } catch {
            // Wrong key or damaged file: start empty. The next copy replaces the file.
            NSLog("ClipPeek: saved history could not be decrypted, starting empty")
            return []
        }
    }

    /// Current items stay on top of any that were saved earlier.
    mutating func startSaving(key: SymmetricKey) {
        self.key = key
        let earlier = Self.load(file, key: key).filter { !items.contains($0) }
        items = Array((items + earlier).prefix(limit))
        save()
    }

    /// Deletes the saved copy; the current list stays in memory.
    mutating func stopSaving() {
        key = nil
        try? FileManager.default.removeItem(at: file)
    }

    mutating func add(_ text: String) {
        guard text.utf8.count <= Self.maxItemBytes,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        items.removeAll { $0 == text }
        items.insert(text, at: 0)
        items = Array(items.prefix(limit))
        save()
    }

    mutating func remove(_ text: String) {
        items.removeAll { $0 == text }
        save()
    }

    mutating func clear() {
        items = []
        try? FileManager.default.removeItem(at: file)
    }

    private func save() {
        guard let key else { return }
        do {
            guard let sealed = try AES.GCM.seal(JSONEncoder().encode(items), using: key).combined else { return }
            try sealed.write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        } catch {
            NSLog("ClipPeek: could not save history: \(error.localizedDescription)")
        }
    }
}

enum KeychainKey {
    private static let query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "local.clippeek.history",
        kSecAttrAccount: "encryption-key"
    ]

    /// Returns the existing key, or creates one. Nil if the Keychain refuses.
    static func loadOrCreate() -> SymmetricKey? {
        var lookup = query
        lookup[kSecReturnData] = true
        var result: CFTypeRef?
        switch SecItemCopyMatching(lookup as CFDictionary, &result) {
        case errSecSuccess:
            guard let data = result as? Data, data.count == 32 else { return nil }
            return SymmetricKey(data: data)
        case errSecItemNotFound:
            let key = SymmetricKey(size: .bits256)
            var item = query
            item[kSecValueData] = key.withUnsafeBytes { Data($0) }
            return SecItemAdd(item as CFDictionary, nil) == errSecSuccess ? key : nil
        default:
            return nil
        }
    }
}
