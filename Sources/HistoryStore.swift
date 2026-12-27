import CryptoKit
import Foundation
import Security

/// Text history, newest first. Saved as one AES-GCM encrypted file; the key lives in your login Keychain.
struct HistoryStore {
    static let maxItems = 30
    static let maxItemBytes = 200_000

    private(set) var items: [String] = []
    /// Nil when the Keychain is unavailable: history is then kept in memory only and never written to disk.
    private let key: SymmetricKey?
    private let file: URL

    var isPersistent: Bool { key != nil }

    init(file: URL, key: SymmetricKey?) {
        self.file = file
        self.key = key
        guard let key, let sealed = try? Data(contentsOf: file) else { return }
        do {
            let plain = try AES.GCM.open(AES.GCM.SealedBox(combined: sealed), using: key)
            items = Array(try JSONDecoder().decode([String].self, from: plain).prefix(Self.maxItems))
        } catch {
            // Wrong key or damaged file: start empty. The next copy replaces the file.
            NSLog("ClipPeek: saved history could not be decrypted, starting empty")
        }
    }

    mutating func add(_ text: String) {
        guard text.utf8.count <= Self.maxItemBytes,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        items.removeAll { $0 == text }
        items.insert(text, at: 0)
        items = Array(items.prefix(Self.maxItems))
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
