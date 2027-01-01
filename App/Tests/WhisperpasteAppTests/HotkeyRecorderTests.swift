import AppKit
import Carbon
import WhisperpasteCore
import XCTest
@testable import WhisperpasteApp

@MainActor
final class HotkeyRecorderTests: XCTestCase {
    private func event(_ code: Int, _ chars: String, _ modifiers: NSEvent.ModifierFlags) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
            windowNumber: 0, context: nil, characters: chars, charactersIgnoringModifiers: chars,
            isARepeat: false, keyCode: UInt16(code)
        ))
    }

    func testNumberRowRoundTripsWithAndWithoutShift() throws {
        let codes = [kVK_ANSI_0, kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4,
                     kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        let shifted = Array(")!@#$%^&*(")
        let recorder = HotkeyRecorderView(frame: .zero)
        for (digit, code) in codes.enumerated() {
            for shift in [false, true] {
                let chars = shift ? String(shifted[digit]) : String(digit)
                let flags: NSEvent.ModifierFlags = shift ? [.shift, .command] : .control
                recorder.toggleRecording()
                recorder.keyDown(with: try event(code, chars, flags))
                let hotkey = try XCTUnwrap(Hotkey.parse(recorder.hotkeyString))
                XCTAssertEqual(hotkey.key, String(digit))
                let mapped = try XCTUnwrap(HotkeyManager.mapToCarbon(hotkey))
                XCTAssertEqual(mapped.keyCode, UInt32(code))
                XCTAssertEqual(mapped.modifiers, UInt32(shift ? (shiftKey | cmdKey) : controlKey))
            }
        }
    }

    func testKeypadAndUnsupportedKeysKeepThePreviousShortcut() throws {
        let keypad = [kVK_ANSI_Keypad0, kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3,
                      kVK_ANSI_Keypad4, kVK_ANSI_Keypad5, kVK_ANSI_Keypad6, kVK_ANSI_Keypad7,
                      kVK_ANSI_Keypad8, kVK_ANSI_Keypad9]
        let recorder = HotkeyRecorderView(frame: .zero)
        recorder.hotkeyString = "ctrl+shift+space"
        var changes: [String] = []
        recorder.onChange = { changes.append($0) }
        recorder.toggleRecording()
        for (digit, code) in keypad.enumerated() {
            recorder.keyDown(with: try event(code, String(digit), [.control, .numericPad]))
        }
        recorder.keyDown(with: try event(kVK_ANSI_Semicolon, ";", .control))
        XCTAssertEqual(recorder.hotkeyString, "ctrl+shift+space")
        XCTAssertTrue(changes.isEmpty)

        recorder.keyDown(with: try event(kVK_ANSI_D, "D", [.shift, .command]))
        XCTAssertEqual(changes, ["shift+cmd+D"])
    }

    func testSavedShortcutsNeverFallBackToA() throws {
        for key in [";", "&", "😃", "1️⃣"] {
            XCTAssertNil(HotkeyManager.mapToCarbon(Hotkey(ctrl: true, key: key)))
        }
        for (name, code) in [("space", kVK_Space), ("a", kVK_ANSI_A), ("D", kVK_ANSI_D)] {
            let mapped = try XCTUnwrap(HotkeyManager.mapToCarbon(Hotkey(ctrl: true, key: name)))
            XCTAssertEqual(mapped.keyCode, UInt32(code))
            XCTAssertEqual(mapped.modifiers, UInt32(controlKey))
        }
    }
}
