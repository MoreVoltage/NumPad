//
//  WhatsNewPromoChipView.swift
//  Keyboard
//
//  Slim “What’s new” banner above the numpad key grid. Tap opens the container app via
//  `numpad://features-guide`; the trailing close control dismisses for this campaign.
//  Overlay-style (last subview) so it never steals keyboard height from StackView.
//

import UIKit

protocol WhatsNewPromoChipViewDelegate: AnyObject {
    func whatsNewPromoChipViewDidTapOpen(_ view: WhatsNewPromoChipView)
    func whatsNewPromoChipViewDidTapDismiss(_ view: WhatsNewPromoChipView)
}

final class WhatsNewPromoChipView: UIView {
    weak var delegate: WhatsNewPromoChipViewDelegate?
    var onUserActivity: (() -> Void)?

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = KeyMetrics.scaledFont(.systemFont(ofSize: 14, weight: .semibold))
        label.text = NSLocalizedString("What’s new in NumPad", comment: "In-keyboard What’s New promo chip title")
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.isAccessibilityElement = false
        return label
    }()

    private let chevronLabel: UILabel = {
        let label = UILabel()
        label.font = KeyMetrics.scaledFont(.systemFont(ofSize: 14, weight: .semibold))
        label.text = "›"
        label.isAccessibilityElement = false
        return label
    }()

    private let dismissButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        button.setImage(UIImage(systemName: "xmark", withConfiguration: config), for: .normal)
        button.accessibilityLabel = NSLocalizedString("Dismiss", comment: "Dismiss What’s New promo chip")
        return button
    }()

    private lazy var backgroundLayer: CALayer = {
        let layer = CALayer()
        self.layer.insertSublayer(layer, at: 0)
        self.layer.shadowColor = UIColor.black.cgColor
        self.layer.shadowOpacity = 0.22
        self.layer.shadowRadius = 4
        self.layer.shadowOffset = CGSize(width: 0, height: 2)
        return layer
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        isAccessibilityElement = false

        let openControl = UIControl()
        openControl.accessibilityTraits = .button
        openControl.accessibilityLabel = NSLocalizedString(
            "What’s new in NumPad, opens app",
            comment: "VoiceOver label for What’s New promo chip open action")
        openControl.addTarget(self, action: #selector(openTapped), for: .touchUpInside)

        addSubview(openControl)
        openControl.addSubview(titleLabel)
        openControl.addSubview(chevronLabel)
        addSubview(dismissButton)

        openControl.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        chevronLabel.translatesAutoresizingMaskIntoConstraints = false
        dismissButton.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            openControl.leadingAnchor.constraint(equalTo: leadingAnchor),
            openControl.topAnchor.constraint(equalTo: topAnchor),
            openControl.bottomAnchor.constraint(equalTo: bottomAnchor),
            openControl.trailingAnchor.constraint(equalTo: dismissButton.leadingAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: openControl.leadingAnchor, constant: 14),
            titleLabel.centerYAnchor.constraint(equalTo: openControl.centerYAnchor),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: chevronLabel.leadingAnchor, constant: -6),

            chevronLabel.trailingAnchor.constraint(equalTo: openControl.trailingAnchor, constant: -4),
            chevronLabel.centerYAnchor.constraint(equalTo: openControl.centerYAnchor),

            dismissButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            dismissButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            dismissButton.widthAnchor.constraint(equalToConstant: 32),
            dismissButton.heightAnchor.constraint(equalToConstant: 32),
        ])

        dismissButton.addTarget(self, action: #selector(dismissTapped), for: .touchUpInside)
        applyTheme()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        backgroundLayer.frame = bounds
        backgroundLayer.cornerRadius = bounds.height / 2
    }

    func applyTheme() {
        let scheme = Item.Style.secondary.scheme
        backgroundLayer.backgroundColor = scheme.background.cgColor
        titleLabel.textColor = scheme.control
        chevronLabel.textColor = scheme.control.withAlphaComponent(0.85)
        dismissButton.tintColor = scheme.control.withAlphaComponent(0.75)
    }

    @objc private func openTapped() {
        onUserActivity?()
        delegate?.whatsNewPromoChipViewDidTapOpen(self)
    }

    @objc private func dismissTapped() {
        onUserActivity?()
        delegate?.whatsNewPromoChipViewDidTapDismiss(self)
    }
}
