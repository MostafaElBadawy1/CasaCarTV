/// What happened when the phone tried to type into the page on the car screen.
enum WebTypingResult: Equatable, Sendable {
    case typed
    case searchedSite
    case passwordField
    case noField
}
