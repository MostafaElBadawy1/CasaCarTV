import Foundation
import os
@testable import CarStreamTV

/// Passwords kept in memory, so tests never touch the Keychain.
final class InMemoryCredentials: CredentialStoring {
    private let passwords = OSAllocatedUnfairLock(initialState: [UUID: String]())

    func savePassword(_ password: String, for accountID: UUID) { passwords.withLock { $0[accountID] = password } }
    func loadPassword(for accountID: UUID) -> String? { passwords.withLock { $0[accountID] } }
    func deletePassword(for accountID: UUID) { passwords.withLock { $0[accountID] = nil } }
}
