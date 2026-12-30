import AVKit
import SwiftUI

/// Chooses another screen or speaker.
struct AirPlayButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = UIColor(AppColors.accent)
        picker.tintColor = UIColor(resource: .Colors.textPrimary)
        picker.prioritizesVideoDevices = true
        return picker
    }

    func updateUIView(_ view: AVRoutePickerView, context: Context) {}
}
