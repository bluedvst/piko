#if DEBUG && targetEnvironment(simulator)
import UIKit

@MainActor
enum GlassProbe {
    static func start(_ root: UIView) {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        func buttons(_ node: UIView) -> [UIButton] {
            if let button = node as? UIButton, button.accessibilityIdentifier?.hasPrefix("piko.home.") == true {
                return [button]
            }
            return node.subviews.flatMap { buttons($0) }
        }
        Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak root] _ in
            guard let root else { return }
            let list = buttons(root)
            guard list.count == 3 else { return }
            let input = dir.appendingPathComponent("invoke")
            if let value = try? String(contentsOf: input, encoding: .utf8),
               let target = list.first(where: { $0.accessibilityIdentifier == "piko.home." + value }) {
                try? FileManager.default.removeItem(at: input)
                target.sendActions(for: .primaryActionTriggered)
            }
            if let active = list.first(where: { $0.accessibilityTraits.contains(.selected) }) {
                try? active.accessibilityIdentifier?.write(to: dir.appendingPathComponent("selected"), atomically: true, encoding: .utf8)
            }
        }
    }
}
#endif
