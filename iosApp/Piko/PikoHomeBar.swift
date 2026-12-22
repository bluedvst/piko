import UIKit
import PikoKit

@available(iOS 26.0, *)
final class PikoHomeFactory: NSObject, IosHomeFactory {
    static let shared = PikoHomeFactory()

    func install() {
        let center = NotificationCenter.default
        for name in [
            UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
            UIContentSizeCategory.didChangeNotification,
            UIApplication.didBecomeActiveNotification
        ] {
            center.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        refresh()
    }

    private var enabled: Bool?
    @objc private func refresh() {
        let available = !UIAccessibility.isReduceTransparencyEnabled &&
            !UIAccessibility.isDarkerSystemColorsEnabled &&
            !UIApplication.shared.preferredContentSizeCategory.isAccessibilityCategory
        guard enabled != available else { return }
        enabled = available
        IosHomeBridge.shared.registerFactory(factory: available ? self : nil)
    }

    func createBar(actions: IosHomeActions) -> UIView {
        PikoHomeBar(actions: actions)
    }

    func renderBar(view: UIView, selected: Int32, files: String, transfers: String,
                   profile: String, badge: String) {
        (view as? PikoHomeBar)?.render(selected: Int(selected), titles: [files, transfers, profile], badge: badge)
    }
}

@available(iOS 26.0, *)
private final class PikoHomeBar: UIView {
    private let stack = UIStackView()
    private let count = UILabel()
    private let icons = ["folder", "arrow.up.arrow.down.circle", "person"]
    private let actions: IosHomeActions

    init(actions: IosHomeActions) {
        self.actions = actions
        super.init(frame: .zero)
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        let glass = UIVisualEffectView(effect: effect)
        glass.cornerConfiguration = .capsule()
        glass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(glass)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.distribution = .fillEqually
        stack.accessibilityTraits = .tabBar
        glass.contentView.addSubview(stack)
        for index in icons.indices {
            let button = UIButton(type: .system)
            button.tag = index
            button.accessibilityIdentifier = "piko.home.\(index)"
            button.addTarget(self, action: #selector(activate(_:)), for: .primaryActionTriggered)
            stack.addArrangedSubview(button)
        }

        count.backgroundColor = .systemRed
        count.textColor = .white
        count.textAlignment = .center
        count.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold)
        count.layer.cornerRadius = 9
        count.clipsToBounds = true
        count.isHidden = true
        count.isAccessibilityElement = false
        count.isUserInteractionEnabled = false
        count.translatesAutoresizingMaskIntoConstraints = false
        let task = stack.arrangedSubviews[1]
        glass.contentView.addSubview(count)
        NSLayoutConstraint.activate([
            glass.leadingAnchor.constraint(equalTo: leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: glass.contentView.leadingAnchor, constant: 5),
            stack.trailingAnchor.constraint(equalTo: glass.contentView.trailingAnchor, constant: -5),
            stack.topAnchor.constraint(equalTo: glass.contentView.topAnchor, constant: 5),
            stack.bottomAnchor.constraint(equalTo: glass.contentView.bottomAnchor, constant: -5),
            count.leadingAnchor.constraint(equalTo: task.centerXAnchor, constant: 10),
            count.topAnchor.constraint(equalTo: task.topAnchor),
            count.heightAnchor.constraint(equalToConstant: 18),
            count.widthAnchor.constraint(greaterThanOrEqualToConstant: 20)
        ])
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    @objc private func activate(_ sender: UIButton) {
        actions.activate(index: Int32(sender.tag))
    }

    func render(selected: Int, titles: [String], badge: String) {
        count.text = " \(badge) "
        count.isHidden = badge.isEmpty
        for (i, view) in stack.arrangedSubviews.enumerated() {
            guard let button = view as? UIButton else { continue }
            let active = selected == i
            var style = UIButton.Configuration.plain()
            style.title = titles[i]
            style.image = UIImage(systemName: icons[i] + (active ? ".fill" : ""))
            style.imagePlacement = .top
            style.imagePadding = 2
            style.contentInsets = .zero
            style.cornerStyle = .capsule
            style.baseForegroundColor = active ? .systemBlue : .label
            style.background.backgroundColor = active ? .tertiarySystemFill : .clear
            style.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { original in
                var attrs = original
                attrs.font = UIFont.preferredFont(forTextStyle: .caption2)
                return attrs
            }
            button.configuration = style
            button.accessibilityLabel = titles[i]
            button.accessibilityValue = i == 1 && !badge.isEmpty ? badge : nil
            button.accessibilityTraits = active ? [.button, .selected] : .button
        }
    }
}
