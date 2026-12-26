#if DEBUG
import UIKit

/// Debug builds only, as long as `Config/Info.plist` has no ad units: a card with a countdown in place of a real ad.
@MainActor
final class PretendAds: AdProvider {
    let isVideoReady = true
    let isBreakReady = true
    let needsPrivacyEntry = false

    func start() {}
    func askForConsent(from presenter: UIViewController) {}
    func showPrivacyOptions(from presenter: UIViewController) {}

    func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
        presenter.present(PretendAdController(seconds: 4, canLeave: true, completion: completion), animated: false)
    }

    func showBreak(from presenter: UIViewController, completion: @escaping () -> Void) {
        presenter.present(PretendAdController(seconds: 2, canLeave: false) { _ in completion() }, animated: false)
    }
}

private final class PretendAdController: UIViewController {
    private var seconds: Int
    private let canLeave: Bool
    private let completion: (Bool) -> Void
    private let label = UILabel()
    private let button = UIButton(configuration: .filled())
    private var timer: Timer?

    init(seconds: Int, canLeave: Bool, completion: @escaping (Bool) -> Void) {
        self.seconds = seconds
        self.canLeave = canLeave
        self.completion = completion
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.night
        label.textColor = Theme.cream
        label.font = .systemFont(ofSize: 26, weight: .semibold)
        button.configuration?.title = L10n.text("ad.close")
        button.configuration?.baseBackgroundColor = Theme.button
        button.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor), stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        show()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        seconds -= 1
        if seconds <= 0 { timer?.invalidate() }
        show()
    }

    private func show() {
        label.text = seconds > 0 ? "\(L10n.text("ad.test")) · \(seconds)" : L10n.text("ad.test")
        button.isEnabled = canLeave || seconds <= 0
    }

    private func close() {
        timer?.invalidate()
        button.isEnabled = false
        let isEarned = seconds <= 0
        dismiss(animated: false) { [completion] in completion(isEarned) }
    }
}
#endif
