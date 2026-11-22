import UIKit

/// An input-view-sized, pass-through overlay. Only its bottom pill is drawn, never the top
/// row occupied by the existing math chip. It has no effects on the keyboard's layout.
final class LockedTapHintView: UIView {
    private let pill = UIView()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        label.isAccessibilityElement = false // The controller announces the same text.
        label.textAlignment = .center
        label.numberOfLines = LockedTapHintLayout.maxLines
        label.lineBreakMode = .byTruncatingTail
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.8
        pill.layer.cornerRadius = LockedTapHintLayout.minHeight / 2
        pill.clipsToBounds = true
        addSubview(pill)
        pill.addSubview(label)
        updateFont()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setMessage(_ message: String) {
        let scheme = Item.Style.secondary.scheme
        pill.backgroundColor = scheme.background
        label.textColor = scheme.control
        label.text = message
        setNeedsLayout()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory {
            updateFont()
        }
    }

    private func updateFont() {
        let base = KeyMetrics.scaledFont(.systemFont(ofSize: 13, weight: .semibold))
        let cap = KeyMetrics.scaledFont(.systemFont(ofSize: 19, weight: .semibold)).pointSize
        label.font = UIFontMetrics(forTextStyle: .footnote)
            .scaledFont(for: base, maximumPointSize: cap, compatibleWith: traitCollection)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let x = LockedTapHintLayout.horizontalPadding
        let y = LockedTapHintLayout.verticalPadding
        let width = min(LockedTapHintLayout.maxWidth, bounds.width - 2 * LockedTapHintLayout.edgeInset)
        let font = label.font ?? UIFont.systemFont(ofSize: 13)
        guard width > 2 * x else { pill.isHidden = true; return }
        let textSize = label.sizeThatFits(CGSize(width: width - 2 * x, height: .greatestFiniteMagnitude))
        let boundedHeight = min(textSize.height + 2 * y, LockedTapHintLayout.maxHeight(lineHeight: font.lineHeight))
        let size = CGSize(width: ceil(textSize.width + 2 * x), height: ceil(boundedHeight))
        guard let frame = LockedTapHintLayout.pillFrame(in: bounds, desiredSize: size) else {
            pill.isHidden = true
            return
        }
        pill.frame = frame
        label.frame = pill.bounds.insetBy(dx: x, dy: y)
        pill.isHidden = false
    }
}
