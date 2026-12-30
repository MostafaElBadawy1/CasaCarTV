import UIKit

/// Shown on the car screen when nothing is playing.
final class CarPlayIdleView: UIStackView {
    /// Kept for caller compatibility; idle subtitle is intentionally hidden.
    var detail: String?

    init() {
        super.init(frame: .zero)
        axis = .horizontal
        alignment = .center
        spacing = 12
        translatesAutoresizingMaskIntoConstraints = false

        let appLogo = UIImageView(image: UIImage(named: "CarPlayAppLogo"))
        appLogo.contentMode = .scaleAspectFill
        appLogo.clipsToBounds = true
        appLogo.layer.cornerRadius = 13
        appLogo.layer.cornerCurve = .continuous
        appLogo.layer.borderWidth = 1
        appLogo.layer.borderColor = UIColor.white.withAlphaComponent(0.22).cgColor
        appLogo.translatesAutoresizingMaskIntoConstraints = false

        let title = CarPlayLabel(size: 24, weight: .bold)
        title.text = "CasaCarTV"
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.8

        let divider = UIView()
        divider.backgroundColor = UIColor(red: 1.0, green: 0.78, blue: 0.25, alpha: 0.55)
        divider.layer.cornerRadius = 0.75
        divider.translatesAutoresizingMaskIntoConstraints = false

        let crest = UIImageView(image: UIImage(named: "ClubCrest"))
        crest.contentMode = .scaleAspectFit
        crest.translatesAutoresizingMaskIntoConstraints = false

        addArrangedSubview(appLogo)
        addArrangedSubview(title)
        setCustomSpacing(16, after: title)
        addArrangedSubview(divider)
        setCustomSpacing(16, after: divider)
        addArrangedSubview(crest)

        NSLayoutConstraint.activate([
            appLogo.widthAnchor.constraint(equalToConstant: 54),
            appLogo.heightAnchor.constraint(equalToConstant: 54),
            divider.widthAnchor.constraint(equalToConstant: 1.5),
            divider.heightAnchor.constraint(equalToConstant: 50),
            crest.heightAnchor.constraint(equalToConstant: 70),
            crest.widthAnchor.constraint(equalToConstant: 53)
        ])
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Not created from a storyboard") }
}
