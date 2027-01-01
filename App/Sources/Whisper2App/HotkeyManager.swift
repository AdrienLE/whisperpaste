import AppKit
import Carbon
import WhisperpasteCore

final class HotkeyManager {
    private var currentRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private var onTrigger: (() -> Void)?

    func register(hotkey: Hotkey?, onTrigger: @escaping () -> Void) {
        unregister()
        self.onTrigger = onTrigger
        guard let hk = hotkey, let mapping = HotkeyManager.mapToCarbon(hk) else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(GetEventDispatcherTarget(), { (next, theEvent, userData) -> OSStatus in
            guard let userData = userData else { return noErr }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            manager.onTrigger?()
            return noErr
        }, 1, &eventType, selfPtr, &eventHandler)

        let hotKeyID = EventHotKeyID(signature: OSType(0x57534832), id: UInt32(1)) // 'WSH2'
        RegisterEventHotKey(mapping.keyCode, mapping.modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &currentRef)
    }

    func unregister() {
        if let ref = currentRef { UnregisterEventHotKey(ref); currentRef = nil }
        if let handler = eventHandler { RemoveEventHandler(handler); eventHandler = nil }
        onTrigger = nil
    }

    deinit { unregister() }

    struct CarbonHotKey { let keyCode: UInt32; let modifiers: UInt32 }

    private static let numberRow = [
        "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3, "4": kVK_ANSI_4,
        "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8, "9": kVK_ANSI_9
    ]

    static func recordedKey(for event: NSEvent) -> String? {
        // Shift changes the character (e.g. 7 to &), and keypad digits share
        // characters with the number row. Only the physical row should match.
        if let digit = numberRow.first(where: { $0.value == event.keyCode }) {
            return digit.key
        }
        if event.keyCode == kVK_Space { return "space" }
        guard let key = event.charactersIgnoringModifiers?.uppercased(),
              keyCodeForLetter(key) != nil else { return nil }
        return key
    }

    static func mapToCarbon(_ hk: Hotkey) -> CarbonHotKey? {
        let mods: UInt32 = (hk.cmd ? UInt32(cmdKey) : 0) |
                           (hk.ctrl ? UInt32(controlKey) : 0) |
                           (hk.alt ? UInt32(optionKey) : 0) |
                           (hk.shift ? UInt32(shiftKey) : 0)
        let code = hk.key.lowercased() == "space" ? kVK_Space
            : numberRow[hk.key] ?? keyCodeForLetter(hk.key.uppercased())
        guard let code else { return nil }
        return CarbonHotKey(keyCode: UInt32(code), modifiers: mods)
    }

    private static func keyCodeForLetter(_ key: String) -> Int? {
        switch key {
        case "A": return kVK_ANSI_A
        case "B": return kVK_ANSI_B
        case "C": return kVK_ANSI_C
        case "D": return kVK_ANSI_D
        case "E": return kVK_ANSI_E
        case "F": return kVK_ANSI_F
        case "G": return kVK_ANSI_G
        case "H": return kVK_ANSI_H
        case "I": return kVK_ANSI_I
        case "J": return kVK_ANSI_J
        case "K": return kVK_ANSI_K
        case "L": return kVK_ANSI_L
        case "M": return kVK_ANSI_M
        case "N": return kVK_ANSI_N
        case "O": return kVK_ANSI_O
        case "P": return kVK_ANSI_P
        case "Q": return kVK_ANSI_Q
        case "R": return kVK_ANSI_R
        case "S": return kVK_ANSI_S
        case "T": return kVK_ANSI_T
        case "U": return kVK_ANSI_U
        case "V": return kVK_ANSI_V
        case "W": return kVK_ANSI_W
        case "X": return kVK_ANSI_X
        case "Y": return kVK_ANSI_Y
        case "Z": return kVK_ANSI_Z
        default: return nil
        }
    }
}
