// ───────────────────────────────────────────────────────────────
// MODULE: SQLite Text
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one way a text goes into a SQLite statement, for every store of the app.
import Foundation
import SQLite3

public enum SQLiteText {
    /// Binds a copy of a whole text. SQLite ends a text of unknown length at its first null character,
    /// and its own text functions and every read of a column stop there too, so everything behind one
    /// would be lost. The null characters stay out and the length goes along.
    @discardableResult
    public static func bind(_ value: String, at index: Int32, in statement: OpaquePointer?) -> Int32 {
        var text = value
        if text.utf8.contains(0) { text.unicodeScalars.removeAll { $0.value == 0 } }
        text.makeContiguousUTF8()
        return sqlite3_bind_text(statement, index, text, Int32(text.utf8.count), unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    }
}
