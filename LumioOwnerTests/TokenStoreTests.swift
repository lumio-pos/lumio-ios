import Foundation
import Security
import Testing

@testable import LumioNetwork
@testable import LumioOwner

/// One at a time, because they share the Keychain item of the app.
@Suite(.serialized)
struct TokenStoreTests {
    private let store = TokenStore()

    init() async throws {
        try await store.clear()
    }

    @Test
    func aNewInstanceReadsTheStoredTokens() async throws {
        let tokens = tokens("first")
        try await store.save(tokens)

        #expect(try await TokenStore().read() == tokens)
    }

    @Test
    func newTokensReplaceTheOldOnes() async throws {
        try await store.save(tokens("first"))
        try await store.save(tokens("second"))

        #expect(try await store.read() == tokens("second"))
        #expect(keychainItems().count == 1)
    }

    /// iOS can stop the app at any moment. What another reader sees during a save is what would be left then.
    @Test
    func aSaveNeverLeavesTheKeychainEmpty() async throws {
        try await store.save(tokens("first"))
        let saves = Task {
            for number in 1...200 { try await store.save(tokens("\(number)")) }
        }

        let reader = TokenStore()
        var reads = 0
        while try await reader.read() != tokens("200") {
            #expect(try await reader.read() != nil)
            reads += 1
            try #require(reads < 100_000)
        }
        try await saves.value
    }

    @Test
    func clearLeavesNothing() async throws {
        try await store.save(tokens("first"))

        try await store.clear()

        #expect(try await store.read() == nil)
        #expect(keychainItems().isEmpty)
    }

    @Test(arguments: ["", "{", #"{"accessToken":"first"}"#])
    func damagedDataIsSignedOut(data: String) async throws {
        try await store.save(tokens("first"))
        let query =
            [kSecClass: kSecClassGenericPassword, kSecAttrService: "tokens"] as [CFString: Any]
        let change = [kSecValueData: Data(data.utf8)]
        #expect(SecItemUpdate(query as CFDictionary, change as CFDictionary) == errSecSuccess)

        #expect(try await store.read() == nil)
    }

    @Test
    func tokensOfAnEarlierInstallAreRemoved() async throws {
        try await store.save(tokens("first"))
        // Deleting the app deletes its files, and the Keychain keeps its items.
        try FileManager.default.removeItem(at: .applicationSupportDirectory)

        #expect(try await store.read() == nil)
        #expect(keychainItems().isEmpty)
    }

    @Test
    func theTokensStayOnThisDevice() async throws {
        try await store.save(tokens("first"))

        let item = try #require(keychainItems().first)
        #expect(
            item[kSecAttrAccessible as String] as? String
                == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
        #expect(item[kSecAttrSynchronizable as String] as? Bool != true)
    }

    private func tokens(_ name: String) -> AppTokens {
        AppTokens(
            accessToken: "\(name)-access",
            accessExpiresAt: Date(timeIntervalSince1970: 1_797_671_700.25),
            refreshToken: "\(name)-refresh",
            refreshExpiresAt: Date(timeIntervalSince1970: 1_800_262_800))
    }

    /// Every generic password the app can see, the ones in the iCloud Keychain included.
    private func keychainItems() -> [[String: Any]] {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrSynchronizable: kSecAttrSynchronizableAny,
            kSecMatchLimit: kSecMatchLimitAll,
            kSecReturnAttributes: true,
        ]
        var result: CFTypeRef?
        SecItemCopyMatching(query as CFDictionary, &result)
        return result as? [[String: Any]] ?? []
    }
}
