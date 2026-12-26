import Foundation
import LumioNetwork
import Security

/// Keeps the tokens in the Keychain. An actor, because Keychain calls block and have to stay off the main thread.
actor TokenStore: TokenStorage {
    private let item: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "tokens",
    ]

    /// The Keychain keeps its items when the app is deleted, but this file goes with the app. Tokens without it are from
    /// an earlier install.
    private let installMarker = URL.applicationSupportDirectory.appending(path: "tokens-stored")

    func read() throws(TokenStorageError) -> AppTokens? {
        var result: CFTypeRef?
        let query = item.merging([kSecReturnData: true]) { $1 }
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw TokenStorageError(status: status) }
        guard FileManager.default.fileExists(atPath: installMarker.path) else {
            try clear()
            return nil
        }
        return (result as? Data).flatMap { try? JSONDecoder().decode(AppTokens.self, from: $0) }
    }

    func save(_ tokens: AppTokens) throws(TokenStorageError) {
        let hasMarker = FileManager.default.fileExists(atPath: installMarker.path)
        // Before the marker is there, or it would vouch for the tokens of an earlier install.
        if !hasMarker { try clear() }
        let data: Data
        do {
            data = try JSONEncoder().encode(tokens)
            if !hasMarker {
                try FileManager.default.createDirectory(
                    at: .applicationSupportDirectory, withIntermediateDirectories: true)
                try Data().write(to: installMarker)
            }
        } catch {
            throw TokenStorageError(status: nil)
        }
        let value: [CFString: Any] = [
            kSecValueData: data,
            // Readable while the phone is locked, for a refresh in the background. Never on another device.
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        // In one step, because iOS can stop the app between a delete and an add.
        var status = SecItemUpdate(item as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(item.merging(value) { $1 } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw TokenStorageError(status: status) }
    }

    func clear() throws(TokenStorageError) {
        let status = SecItemDelete(item as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw TokenStorageError(status: status)
        }
    }
}
