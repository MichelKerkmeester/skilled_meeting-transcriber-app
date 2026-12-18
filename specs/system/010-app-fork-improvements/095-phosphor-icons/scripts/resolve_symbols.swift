// Prints each name read on stdin that macOS resolves as an SF Symbol.
import AppKit
while let line = readLine() {
    let name = line.trimmingCharacters(in: .whitespaces)
    if name.isEmpty { continue }
    if NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil { print(name) }
}
