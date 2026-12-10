import SwiftUI
import UIKit

/// UIKit touch surface that reports one-finger relative movement and taps.
struct TrackpadSurfaceView: UIViewRepresentable {
    var isEnabled: Bool
    var cornerRadius: CGFloat = 16
    var showsBorder: Bool = true
    var onDelta: (CGFloat, CGFloat) -> Void
    var onTap: () -> Void

    func makeUIView(context: Context) -> TrackpadUIView {
        let view = TrackpadUIView()
        view.isMultipleTouchEnabled = false
        view.onDelta = onDelta
        view.onTap = onTap
        view.isUserInteractionEnabled = isEnabled
        view.applyChrome(cornerRadius: cornerRadius, showsBorder: showsBorder)
        return view
    }

    func updateUIView(_ uiView: TrackpadUIView, context: Context) {
        uiView.onDelta = onDelta
        uiView.onTap = onTap
        uiView.isUserInteractionEnabled = isEnabled
        uiView.alpha = isEnabled ? 1 : 0.55
        uiView.applyChrome(cornerRadius: cornerRadius, showsBorder: showsBorder)
    }
}

final class TrackpadUIView: UIView {
    var onDelta: ((CGFloat, CGFloat) -> Void)?
    var onTap: (() -> Void)?

    private var lastPoint: CGPoint?
    private var startPoint: CGPoint?
    private let tapMovementThreshold: CGFloat = 10
    private let fingerView = UIView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
    private let hintLabel = UILabel()
    private var idleBackground = UIColor.secondarySystemBackground

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    func applyChrome(cornerRadius: CGFloat, showsBorder: Bool) {
        layer.cornerRadius = cornerRadius
        layer.borderWidth = showsBorder ? 1 : 0
        layer.borderColor = UIColor.separator.cgColor
        idleBackground = showsBorder ? UIColor.secondarySystemBackground : UIColor.systemBackground
        if lastPoint == nil {
            backgroundColor = idleBackground
        }
    }

    private func commonInit() {
        backgroundColor = idleBackground
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = UIColor.separator.cgColor
        clipsToBounds = true
        isMultipleTouchEnabled = false

        fingerView.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.35)
        fingerView.layer.cornerRadius = 22
        fingerView.isHidden = true
        fingerView.isUserInteractionEnabled = false
        addSubview(fingerView)

        hintLabel.text = "Touch and drag here"
        hintLabel.textColor = .secondaryLabel
        hintLabel.textAlignment = .center
        hintLabel.font = .preferredFont(forTextStyle: .title3)
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.isUserInteractionEnabled = false
        addSubview(hintLabel)
        NSLayoutConstraint.activate([
            hintLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            hintLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isUserInteractionEnabled, let touch = touches.first else { return }
        let point = touch.location(in: self)
        startPoint = point
        lastPoint = point
        showFinger(at: point)
        hintLabel.isHidden = true
        backgroundColor = UIColor.tertiarySystemFill
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isUserInteractionEnabled, let touch = touches.first, let last = lastPoint else { return }
        let point = touch.location(in: self)
        let dx = point.x - last.x
        let dy = point.y - last.y
        lastPoint = point
        showFinger(at: point)

        if abs(dx) > 0.01 || abs(dy) > 0.01 {
            onDelta?(dx, dy)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer { resetTouchState() }

        guard isUserInteractionEnabled, let touch = touches.first, let start = startPoint else { return }
        let end = touch.location(in: self)
        let travel = hypot(end.x - start.x, end.y - start.y)
        if travel < tapMovementThreshold {
            flashTap(at: end)
            onTap?()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        resetTouchState()
    }

    private func showFinger(at point: CGPoint) {
        fingerView.isHidden = false
        fingerView.center = point
    }

    private func flashTap(at point: CGPoint) {
        showFinger(at: point)
        UIView.animate(withDuration: 0.15, animations: {
            self.fingerView.transform = CGAffineTransform(scaleX: 1.4, y: 1.4)
            self.fingerView.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.55)
        }, completion: { _ in
            UIView.animate(withDuration: 0.15) {
                self.fingerView.transform = .identity
                self.fingerView.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.35)
            }
        })
    }

    private func resetTouchState() {
        lastPoint = nil
        startPoint = nil
        fingerView.isHidden = true
        fingerView.transform = .identity
        backgroundColor = idleBackground
        hintLabel.isHidden = false
    }
}
