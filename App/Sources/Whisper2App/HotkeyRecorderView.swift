import AppKit
import WhisperpasteCore

final class HotkeyRecorderView: NSView {
    private let recordButton = NSButton(title: "Record", target: nil, action: nil)
    private let displayField = NSTextField(labelWithString: "")
    private var isRecording = false

    var hotkeyString: String = "" { didSet { updateDisplay() } }
    var onChange: ((String) -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    override var acceptsFirstResponder: Bool { true }

    private func setup() {
        translatesAutoresizingMaskIntoConstraints = false
        recordButton.target = self
        recordButton.action = #selector(toggleRecording)
        let stack = NSStackView(views: [displayField, recordButton])
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        displayField.stringValue = "Not set"
        displayField.lineBreakMode = .byTruncatingTail
    }

    private func updateDisplay() {
        displayField.stringValue = hotkeyString.isEmpty ? "Not set" : hotkeyString
    }

    @objc func toggleRecording() {
        isRecording.toggle()
        updateDisplay()
        recordButton.title = isRecording ? "Listening…" : "Record"
        if isRecording { window?.makeFirstResponder(self) }
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else { super.keyDown(with: event); return }
        guard let key = HotkeyManager.recordedKey(for: event) else {
            displayField.stringValue = "Use A–Z, the number row, or Space"
            return
        }
        let flags = event.modifierFlags
        let combo = Hotkey(cmd: flags.contains(.command), ctrl: flags.contains(.control),
                           alt: flags.contains(.option), shift: flags.contains(.shift), key: key).description
        hotkeyString = combo
        onChange?(combo)
        isRecording = false
        recordButton.title = "Record"
    }
}
