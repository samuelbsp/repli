import AppKit

@MainActor
final class SetupWindowController: NSWindowController, NSWindowDelegate {
    private let settings: AppSettings
    var onComplete: (() -> Bool)?
    var onClose: (() -> Void)?

    init(settings: AppSettings) {
        self.settings = settings
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 580),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        super.init(window: window)
        window.title = "Repli"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        buildContent()
        window.center()
    }

    required init?(coder: NSCoder) {
        fatalError("Utiliser init(settings:)")
    }

    func present() {
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func buildContent() {
        guard let window else { return }
        let root = SetupContentView()
        window.contentView = root

        let icon = NSImageView(image: BrandArtwork.appIcon(size: 64))
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 54),
            icon.heightAnchor.constraint(equalToConstant: 54)
        ])
        icon.setAccessibilityLabel("Repli")

        let name = label("REPLI", size: 10, weight: .bold, color: BrandArtwork.accent)
        let title = label("La barre de menus, allégée.", size: 25, weight: .semibold)
        let titles = vertical([name, title], spacing: 5)
        let header = NSStackView(views: [icon, titles])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 14

        let subtitle = label(
            "Tes apps restent ouvertes. Seules leurs icônes disparaissent.",
            size: 13,
            color: .secondaryLabelColor
        )
        let diagram = MenuBarGuideView()
        diagram.translatesAutoresizingMaskIntoConstraints = false
        diagram.heightAnchor.constraint(equalToConstant: 112).isActive = true

        let steps = vertical([
            instruction(
                number: "1",
                title: "Choisis les icônes à cacher",
                detail: "Maintiens ⌘ et glisse-les à gauche du séparateur │."
            ),
            instruction(
                number: "2",
                title: "Un clic pour replier. Un clic pour retrouver.",
                detail: "Clique sur le bouton de Repli. Clic droit pour les options."
            )
        ], spacing: 18)

        let launchCheckbox = NSButton(
            checkboxWithTitle: "Masquer les icônes au démarrage de Repli",
            target: self,
            action: #selector(toggleLaunch(_:))
        )
        launchCheckbox.state = settings.collapseAtLaunch ? .on : .off
        launchCheckbox.font = .systemFont(ofSize: 12)

        let note = label(
            "Le séparateur │ reste à gauche du bouton de Repli.",
            size: 11,
            color: .secondaryLabelColor
        )
        let preferences = vertical([launchCheckbox, note], spacing: 9)

        let later = NSButton(title: "Laisser affiché", target: self, action: #selector(dismiss))
        later.bezelStyle = .rounded
        later.controlSize = .large

        let ready = NSButton(
            title: "C’est prêt, masquer",
            target: self,
            action: #selector(finishSetup)
        )
        ready.bezelStyle = .rounded
        ready.controlSize = .large
        ready.keyEquivalent = "\r"
        ready.bezelColor = BrandArtwork.accent

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let buttons = NSStackView(views: [later, spacer, ready])
        buttons.orientation = .horizontal
        buttons.alignment = .centerY
        buttons.spacing = 12

        let privacy = label(
            "100 % local  ·  Sans permission d’accessibilité  ·  Aucune app fermée",
            size: 10,
            color: .tertiaryLabelColor
        )

        let stack = vertical([
            header, subtitle, diagram, steps, preferences, buttons, privacy
        ], spacing: 22)
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 26),
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -28)
        ])
        for view in [header, subtitle, diagram, steps, preferences, buttons] {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        root.layoutSubtreeIfNeeded()
        window.setContentSize(NSSize(width: 600, height: ceil(stack.fittingSize.height) + 54))
    }

    private func instruction(number: String, title: String, detail: String) -> NSView {
        let badge = StepBadgeView(number: number)
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 28),
            badge.heightAnchor.constraint(equalToConstant: 28)
        ])
        let text = vertical([
            label(title, size: 13, weight: .semibold),
            label(detail, size: 12, color: .secondaryLabelColor)
        ], spacing: 5)
        let row = NSStackView(views: [badge, text])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12
        return row
    }

    private func label(
        _ text: String,
        size: CGFloat,
        weight: NSFont.Weight = .regular,
        color: NSColor = .labelColor
    ) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.textColor = color
        field.setContentCompressionResistancePriority(.required, for: .vertical)
        return field
    }

    private func vertical(_ views: [NSView], spacing: CGFloat) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        return stack
    }

    @objc private func toggleLaunch(_ sender: NSButton) {
        settings.collapseAtLaunch = sender.state == .on
    }

    @objc private func finishSetup() {
        if onComplete?() == true {
            close()
        }
    }

    @objc private func dismiss() {
        close()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }

    func savePreview(to url: URL) throws {
        guard let view = window?.contentView else { return }
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw CocoaError(.fileWriteUnknown)
        }
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            view.cacheDisplay(in: view.bounds, to: bitmap)
        }
        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: url)
    }
}

@MainActor
private final class SetupContentView: NSView {
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }
}

@MainActor
private final class StepBadgeView: NSView {
    let number: String

    init(number: String) {
        self.number = number
        super.init(frame: .zero)
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) {
        fatalError("Utiliser init(number:)")
    }

    override func draw(_ dirtyRect: NSRect) {
        BrandArtwork.accent.withAlphaComponent(0.09).setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1)).fill()
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: BrandArtwork.accent
        ]
        let text = number as NSString
        let size = text.size(withAttributes: attributes)
        text.draw(
            at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2),
            withAttributes: attributes
        )
    }
}

@MainActor
private final class MenuBarGuideView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setAccessibilityElement(true)
        setAccessibilityLabel(
            "De gauche à droite : icônes à cacher, séparateur, bouton de Repli, icônes toujours visibles."
        )
    }

    required init?(coder: NSCoder) {
        fatalError("Utiliser init(frame:)")
    }

    override func draw(_ dirtyRect: NSRect) {
        let card = NSBezierPath(roundedRect: bounds, xRadius: 14, yRadius: 14)
        NSColor.controlBackgroundColor.setFill()
        card.fill()
        NSColor.separatorColor.withAlphaComponent(0.4).setStroke()
        card.lineWidth = 1
        NSBezierPath(
            roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
            xRadius: 14,
            yRadius: 14
        ).stroke()

        let bar = NSRect(x: 18, y: 42, width: bounds.width - 36, height: 47)
        NSColor.labelColor.withAlphaComponent(0.035).setFill()
        NSBezierPath(roundedRect: bar, xRadius: 9, yRadius: 9).fill()

        drawSymbol("cloud", x: 53, y: 55, color: .secondaryLabelColor)
        drawSymbol("headphones", x: 99, y: 55, color: .secondaryLabelColor)
        drawSymbol("bolt.fill", x: 145, y: 55, color: .secondaryLabelColor)

        let separatorX: CGFloat = 213
        let line = NSBezierPath()
        line.move(to: NSPoint(x: separatorX, y: 52))
        line.line(to: NSPoint(x: separatorX, y: 79))
        line.lineWidth = 1.5
        NSColor.tertiaryLabelColor.setStroke()
        line.stroke()

        BrandArtwork.accent.withAlphaComponent(0.12).setFill()
        NSBezierPath(
            roundedRect: NSRect(x: 242, y: 49, width: 48, height: 33),
            xRadius: 8,
            yRadius: 8
        ).fill()
        drawSymbol("chevron.right", x: 256, y: 55, color: BrandArtwork.accent)
        drawSymbol("wifi", x: 339, y: 55, color: .labelColor)
        drawSymbol("battery.100", x: 386, y: 55, color: .labelColor)

        drawText("À MASQUER", x: 56, y: 18, color: .secondaryLabelColor)
        drawText("REPLI", x: 248, y: 18, color: BrandArtwork.accent)
        drawText("TOUJOURS VISIBLES", x: 336, y: 18, color: .secondaryLabelColor)
    }

    private func drawSymbol(_ symbol: String, x: CGFloat, y: CGFloat, color: NSColor) {
        guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(
                NSImage.SymbolConfiguration(pointSize: 17, weight: .medium)
                    .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
            )
        else { return }
        let scale = min(22 / image.size.width, 22 / image.size.height)
        let size = NSSize(width: image.size.width * scale, height: image.size.height * scale)
        image.draw(in: NSRect(
            x: x + (22 - size.width) / 2,
            y: y + (22 - size.height) / 2,
            width: size.width,
            height: size.height
        ))
    }

    private func drawText(_ text: String, x: CGFloat, y: CGFloat, color: NSColor) {
        (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
            .font: NSFont.systemFont(ofSize: 9, weight: .semibold),
            .foregroundColor: color,
            .kern: 0.6
        ])
    }
}
