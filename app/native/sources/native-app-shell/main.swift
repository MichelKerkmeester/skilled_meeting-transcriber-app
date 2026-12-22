// ───────────────────────────────────────────────────────────────
// MODULE: Main
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import TranscriberApp

@main
@MainActor
enum TranscriberMain {
    static func main() {
        TranscriberAppEntry.run()
    }
}
