/// An audio or subtitle track the user can choose.
struct MediaTrackOption: Identifiable, Hashable {
    let id: String
    let displayName: String
    let isSelected: Bool
    let isOffOption: Bool
}
