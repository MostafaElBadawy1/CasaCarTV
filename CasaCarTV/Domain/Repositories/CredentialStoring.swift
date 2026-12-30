import Foundation

/// Keeps playlist passwords out of plain storage.
protocol CredentialStoring: Sendable {
    func savePassword(_ password: String, for accountID: UUID)
    func loadPassword(for accountID: UUID) -> String?
    func deletePassword(for accountID: UUID)
}
