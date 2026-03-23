import AppKit
import Foundation

class ClipboardWatcher {
    private let pasteboard = NSPasteboard.general
    private var lastChangeCount: Int
    private var timer: Timer?

    init() {
        lastChangeCount = pasteboard.changeCount
    }

    func start() {
        print("clipboard-fix: watching clipboard (Ghostty only)")
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.check()
        }
        RunLoop.main.run()
    }

    private func check() {
        let currentCount = pasteboard.changeCount
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        guard isGhosttyFocused() else { return }
        guard let text = pasteboard.string(forType: .string) else { return }

        let rawLines = text.components(separatedBy: "\n")
        guard rawLines.count > 1 else { return }

        // Strip Claude Code's 2-space indent and trim trailing whitespace
        let lines = rawLines.map { line -> String in
            var l = line
            if l.hasPrefix("  ") { l = String(l.dropFirst(2)) }
            return l.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression)
        }

        var result = ""
        var i = 0
        while i < lines.count {
            let line = lines[i]

            // Skip empty lines — they represent paragraph breaks
            if line.isEmpty {
                if !result.isEmpty { result += "\n\n" }
                // Skip consecutive empty lines
                while i < lines.count && lines[i].isEmpty { i += 1 }
                continue
            }

            // If result already has content, decide: newline or space before this line?
            if !result.isEmpty && !result.hasSuffix("\n") {
                let shouldBreak: Bool = {
                    // Check if THIS line starts a structural block
                    if line.hasPrefix("- ") || line.hasPrefix("* ") || line.hasPrefix("+ ") { return true }
                    if line.range(of: "^\\d+[.)] ", options: .regularExpression) != nil { return true }
                    if line.hasPrefix("# ") { return true }
                    if line.hasPrefix("```") { return true }
                    if line.hasPrefix("> ") { return true }
                    if line.hasPrefix("    ") || line.hasPrefix("\t") { return true }

                    // Check previous line context
                    let prevLine = lines[i - 1]
                    if prevLine.hasSuffix(":") { return true }
                    if prevLine.count < 40, let last = prevLine.last, ".!?".contains(last) { return true }

                    return false
                }()

                result += shouldBreak ? "\n" : " "
            }

            result += line
            i += 1
        }

        result = result.trimmingCharacters(in: .whitespacesAndNewlines)

        if result != text {
            pasteboard.clearContents()
            pasteboard.setString(result, forType: .string)
            lastChangeCount = pasteboard.changeCount
        }
    }

    private func isGhosttyFocused() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        return app.bundleIdentifier == "com.mitchellh.ghostty"
    }
}

let watcher = ClipboardWatcher()
watcher.start()
