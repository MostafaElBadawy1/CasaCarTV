import AVFoundation

/// Reads and switches the audio and subtitle tracks of a stream.
@MainActor
enum MediaTracks {
    private static let offID = "off"

    static func options(for characteristic: AVMediaCharacteristic, in item: AVPlayerItem) async -> [MediaTrackOption] {
        guard let group = try? await item.asset.loadMediaSelectionGroup(for: characteristic), !group.options.isEmpty else { return [] }
        let selected = item.currentMediaSelection.selectedMediaOption(in: group)
        let tracks = group.options.enumerated().map { index, option in
            MediaTrackOption(id: id(index, option), displayName: option.displayName, isSelected: option == selected, isOffOption: false)
        }
        guard characteristic == .legible else { return tracks }
        return [MediaTrackOption(id: offID, displayName: "Off", isSelected: selected == nil, isOffOption: true)] + tracks
    }

    static func select(id trackID: String, for characteristic: AVMediaCharacteristic, in item: AVPlayerItem) async {
        guard let group = try? await item.asset.loadMediaSelectionGroup(for: characteristic) else { return }
        if trackID == offID {
            item.select(nil, in: group)
        } else if let option = group.options.enumerated().first(where: { id($0.offset, $0.element) == trackID })?.element {
            item.select(option, in: group)
        }
    }

    private static func id(_ index: Int, _ option: AVMediaSelectionOption) -> String {
        "\(index)_\(option.displayName)"
    }
}
