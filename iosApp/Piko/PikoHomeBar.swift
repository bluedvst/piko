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

    func createBar(actions: IosHomeActions) -> UIViewController {
        HomeTabs(actions: actions)
    }

    func renderBar(view: UIViewController, selected: Int32, files: String, transfers: String,
                   profile: String, badge: String, backdrop: Int32) {
        (view as? HomeTabs)?.applySelection(Int(selected), titles: [files, transfers, profile],
                                            badge: badge, backdrop: Int(backdrop))
    }
}

/// Only UIKit owns the selection lens, pan recognizer and tab item layout.
/// The transparent child surfaces allow the single Compose scene to remain
/// visible below the bar, without duplicating Compose or its navigation stack.
@available(iOS 26.0, *)
private final class HomeTabs: UITabBarController, UITabBarControllerDelegate {
    private let actions: IosHomeActions
    private var backdropStyle = 0
    private var backdropView: UIVisualEffectView?

    init(actions: IosHomeActions) {
        self.actions = actions
        super.init(nibName: nil, bundle: nil)
        mode = .tabBar
        let symbols = ["folder", "arrow.up.arrow.down.circle", "person"]
        let pages = symbols.enumerated().map { index, symbol -> UIViewController in
            let page = UIViewController()
            page.view.backgroundColor = .clear
            page.view.isOpaque = false
            page.tabBarItem = UITabBarItem(title: nil, image: UIImage(systemName: symbol),
                                          selectedImage: UIImage(systemName: symbol + ".fill"))
            page.tabBarItem.tag = index
            page.tabBarItem.accessibilityIdentifier = "piko.home.\(index)"
            return page
        }
        setViewControllers(pages, animated: false)
        delegate = self
        view.backgroundColor = .clear
        view.isOpaque = false
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        // Also forward reselection so Piko can scroll the current page to the top.
        actions.activate(index: Int32(viewController.tabBarItem.tag))
    }

    func applySelection(_ index: Int, titles: [String], badge: String, backdrop: Int) {
        guard let pages = viewControllers, pages.indices.contains(index) else { return }
        for (page, title) in zip(pages, titles) where page.tabBarItem.title != title {
            page.tabBarItem.title = title
            page.tabBarItem.accessibilityLabel = title
        }
        let value = badge.isEmpty ? nil : badge
        if pages[1].tabBarItem.badgeValue != value { pages[1].tabBarItem.badgeValue = value }
        if selectedIndex != index { selectedIndex = index }
        guard backdropStyle != backdrop else { return }
        backdropStyle = backdrop
        backdropView?.removeFromSuperview()
        backdropView = nil
        // The public UITabBar API does not expose the lens material. Keep the
        // system bar untouched and adjust only the background below it.
        if backdrop != 0 {
            let glass = UIVisualEffectView(effect: UIGlassEffect(style: backdrop == 1 ? .clear : .regular))
            glass.isUserInteractionEnabled = false
            glass.accessibilityElementsHidden = true
            glass.cornerConfiguration = .capsule()
            view.insertSubview(glass, at: 0)
            backdropView = glass
            view.setNeedsLayout()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let backdropView else { return }
        let frame = tabBar.convert(tabBar.bounds, to: view)
        let height = min(60, frame.height)
        backdropView.frame = CGRect(x: frame.minX + 24, y: frame.minY + 3,
                                    width: max(0, frame.width - 48), height: height)
    }
}
