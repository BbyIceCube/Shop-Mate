# Shop Calculator — Implementation Blueprint

> A fast, offline bill calculator for small shopkeepers.
> Every completed calculation is auto-saved into a local SQLite database.

---

## 1. Guiding Principles

| Principle | What it means in practice |
|---|---|
| **Speed over polish** | The app must open in under 1 second and respond to taps in under 16 ms. No splash screen. No animations that block input. |
| **Fat fingers, small screens** | Every tappable target is at least 56 dp tall. Fonts are oversized. The shopkeeper glances — not reads. |
| **Zero data loss** | Every `=` press writes to SQLite before the UI updates. If the process dies mid-write, the WAL journal recovers automatically. |
| **Offline forever** | No network permission. No Firebase. No analytics. No remote config. The APK is the product. |
| **Swap the skin, keep the brain** | UI widgets never touch the database. Business logic never imports `material.dart`. The two halves connect through providers. |

---

## 2. Technology Stack

| Layer | Choice | Why |
|---|---|---|
| Framework | Flutter (stable) | Single codebase for Android. Compiles to native ARM. |
| Language | Dart (null-safe) | Sound null safety prevents an entire category of runtime crashes. |
| Database | `sqflite` + `path` | The only mature SQLite binding for Flutter. No ORM overhead. |
| State | `provider` | Lightweight. No boilerplate. `Selector` widgets prevent unnecessary rebuilds. |
| Formatting | `intl` | Locale-aware date/time and number formatting. |
| Math engine | Custom Dart tokenizer + evaluator | No `eval()`. No `math_expressions` package. Full control over error handling and precision. |

---

## 3. File Structure

```
lib/
├── main.dart
│
├── models/
│   └── history_model.dart          # Data class: id, expression, result, createdAt
│
├── database/
│   └── database_helper.dart        # Singleton. Opens DB, creates tables, runs CRUD.
│
├── services/
│   └── calculator_engine.dart      # Pure functions. Tokenize → parse → evaluate.
│                                   # No state. No side effects. Easy to unit test.
│
├── providers/
│   ├── calculator_provider.dart    # Owns: expression string, live result, memory value,
│   │                               #        last-3-saved cache. Calls engine + DB.
│   └── history_provider.dart       # Owns: full history list. Fetches, deletes, clears.
│
├── screens/
│   ├── calculator_screen.dart      # Composes display + keypad + saved-results bar.
│   └── history_screen.dart         # Full scrollable history with delete actions.
│
├── widgets/
│   ├── calculator_button.dart      # Single button. Takes label, color, onTap.
│   ├── display_panel.dart          # Expression line + result line + memory indicator.
│   ├── saved_results_bar.dart      # Last 3 saved calculations. Tap to restore.
│   └── history_tile.dart           # One row in the history screen.
│
└── utils/
    ├── constants.dart              # Colors, sizes, durations.
    └── format_number.dart          # "1500.0" → "1,500"  •  "3.10" → "3.1"
```

**Why no `tables/` subfolder, no `receipt_service.dart`, no `line_item_model.dart`?**
Because they don't exist yet. YAGNI. The structure above has clear seams where those files slot in later, but shipping dead code makes the project harder to read today.

---

## 4. Database

### 4.1 Schema

```sql
CREATE TABLE IF NOT EXISTS history (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  expression TEXT    NOT NULL,
  result     TEXT    NOT NULL,
  createdAt  INTEGER NOT NULL   -- milliseconds since epoch (UTC)
);

CREATE INDEX IF NOT EXISTS idx_history_created
  ON history (createdAt DESC);
```

That's it. Four columns. No nullable future columns cluttering the schema. When discounts, taxes, or customer names are needed, a migration adds them (the `onUpgrade` callback in `DatabaseHelper` handles versioning).

### 4.2 Operations

| Method | SQL | Used by |
|---|---|---|
| `insert(HistoryModel)` | `INSERT INTO history …` | `CalculatorProvider` on `=` press |
| `getRecent(int n)` | `SELECT … ORDER BY createdAt DESC LIMIT ?` | `CalculatorProvider` for saved-results bar (n = 3) |
| `getAll()` | `SELECT … ORDER BY createdAt DESC` | `HistoryProvider` for history screen |
| `delete(int id)` | `DELETE FROM history WHERE id = ?` | `HistoryProvider` on swipe-to-delete |
| `deleteAll()` | `DELETE FROM history` | `HistoryProvider` on "Clear All" |

### 4.3 Singleton Pattern

```
DatabaseHelper._()          // private constructor
static final instance = DatabaseHelper._()
late final Database _db     // initialized once in ensureInitialized()
```

The database opens lazily on first access. Every subsequent call reuses the same `Database` handle. No race conditions because `sqflite` serializes writes internally.

---

## 5. Calculator Engine (`calculator_engine.dart`)

A stateless service with one public entry point:

```dart
/// Returns the numeric result, or an error message.
/// Never throws.
String evaluate(String expression);
```

### 5.1 Pipeline

```
Raw input string
  │
  ▼
Tokenizer ──→ List<Token>  (numbers, operators)
  │
  ▼
Validator ──→ trims trailing operators
           ──→ rejects empty expressions
  │
  ▼
Parser    ──→ respects × ÷ before + -
           ──→ left-to-right within same precedence
  │
  ▼
Evaluator ──→ double arithmetic
           ──→ catches division by zero → "Cannot divide by zero"
  │
  ▼
Formatter ──→ strips trailing ".0"
           ──→ caps at 10 decimal places
           ──→ returns string
```

### 5.2 Operator Precedence

Standard arithmetic: `×` and `÷` bind tighter than `+` and `-`. Evaluated left-to-right within the same level. No parentheses needed — shopkeepers don't use them.

### 5.3 Edge Cases

| Input | Behavior |
|---|---|
| `""` or just operators | Returns `"0"` — no crash, no save |
| `100 + 200 +` (trailing op) | Stripped to `100 + 200` → `"300"` |
| `5 ÷ 0` | Returns `"Cannot divide by zero"` — `=` press does NOT save |
| `0.1 + 0.2` | Returns `"0.3"` (formatted, not `0.30000000000000004`) |
| `99999999999 × 99999999999` | Returns the result via `double`. If `Infinity`, returns `"Number too large"` |
| `...` or `1..2` | Input rules prevent this from ever being entered (see §6) |

---

## 6. Input Rules (enforced in `CalculatorProvider`)

These rules fire **on every button press**, before the character is appended to the expression string. They make it impossible to construct an invalid expression.

| Rule | Detail |
|---|---|
| **Operator replacement** | Pressing `×` when the expression ends with `+` replaces `+` with `×`. No two consecutive operators. |
| **One decimal per number** | `.` is ignored if the current number token already contains one. |
| **Leading decimal** | `.` on empty or after an operator inserts `0.` |
| **Double-zero** | `00` on empty or after an operator inserts `0` (not `00`). After a non-zero digit, appends `00` normally. |
| **Leading zero** | A digit `1-9` after a bare `0` replaces it (so you get `5`, not `05`). |
| **Operator on empty** | `+`, `×`, `÷` are ignored on empty display. `-` is allowed (negative first number). |
| **DEL** | Removes last character. If expression becomes empty, result resets to `"0"`. |
| **C** | Clears expression and result. Does NOT clear memory. |

---

## 7. Memory (`M+` / `M-`)

Memory is a **running accumulator** — a single `double` that persists for the lifetime of the app session (not saved to SQLite — it resets on app restart, which matches how physical calculators work).

| Button | Action | Feedback |
|---|---|---|
| **M+** | `memory += currentResult` | Brief green flash on the memory indicator |
| **M-** | `memory -= currentResult` | Brief red flash on the memory indicator |
| **Tap the `M:` pill** | Pastes the memory value into the expression (Memory Recall) | Value appears at cursor position |
| **Long-press the `M:` pill** | Clears memory to zero (Memory Clear) | Pill disappears |

The `M:` pill is only visible when `memory ≠ 0`. It sits in the top-left of the display panel, below the date/time.

---

## 8. Screen Layout

### 8.1 Calculator Screen (Primary)

The entire screen is a single `Column` with no scrolling. Everything is visible at once.

```
╔══════════════════════════════════════════════════╗
║  ☰  Shop Calculator                             ║ ← Header (red menu icon, app title)
╠══════════════════════════════════════════════════╣
║                                                  ║
║  23 Nov 2026, 11:16 AM                           ║ ← Date/time (top-left, grey, small)
║  M: 2,400                                        ║ ← Memory pill (only if ≠ 0)
║                                                  ║
║                        125 + 300 = 425        ↩  ║ ← Saved result #1 (tap to restore)
║                        400 × 3 = 1,200        ↩  ║ ← Saved result #2
║                        1,800 - 250 = 1,550    ↩  ║ ← Saved result #3
║                                                  ║
║                              150 + 40 × 2        ║ ← Current expression (right-aligned)
║                                      230         ║ ← Live result (huge, bold, right-aligned)
║                                                  ║
╠══════════════════════════════════════════════════╣
║                                                  ║
║  ┌────┐  ┌────┐  ┌────┐  ┌──────────────────┐   ║
║  │ M+ │  │ M- │  │ DEL│  │     SAVE  💾     │   ║ ← Row 1: memory + delete + SAVE
║  └────┘  └────┘  └────┘  └──────────────────┘   ║
║                                                  ║
║  ┌────┐  ┌────┐  ┌────┐  ┌────┐                 ║
║  │ C  │  │  ÷ │  │  × │  │  - │                 ║ ← Row 2: clear + operators
║  └────┘  └────┘  └────┘  └────┘                 ║
║                                                  ║
║  ┌────┐  ┌────┐  ┌────┐  ┌────┐                 ║
║  │ 7  │  │  8 │  │  9 │  │  + │                 ║ ← Row 3
║  └────┘  └────┘  └────┘  └────┘                 ║
║                                                  ║
║  ┌────┐  ┌────┐  ┌────┐  ┌────────┐             ║
║  │ 4  │  │  5 │  │  6 │  │        │             ║ ← Row 4 (= spans 2 rows)
║  └────┘  └────┘  └────┘  │   =    │             ║
║  ┌────┐  ┌────┐  ┌────┐  │        │             ║ ← Row 5
║  │ 1  │  │  2 │  │  3 │  │        │             ║
║  └────┘  └────┘  └────┘  └────────┘             ║
║                                                  ║
║  ┌─────────┐  ┌────┐  ┌────┐                     ║
║  │   00    │  │  0 │  │  . │                     ║ ← Row 6: double-zero + zero + decimal
║  └─────────┘  └────┘  └────┘                     ║
║                                                  ║
╚══════════════════════════════════════════════════╝
```

**Key layout decisions I changed:**

1. **`=` spans two rows.** It's the most pressed button on a bill calculator. A tall target means the shopkeeper's thumb hits it without looking. This is how every serious Casio shop calculator works.

2. **`SAVE` is wide (spans 2 columns).** It's the commitment action — big and green so it's unmissable. It's separated from `=` to prevent accidental saves. `=` evaluates and shows the result. `SAVE` commits it to the database, refreshes the saved-results bar, and clears the display for the next customer.

3. **Row 1 is the utility row** — `M+`, `M-`, `DEL`, `SAVE`. These are used less often than digits and operators, so they sit at the top where they won't be hit by accident.

4. **Row 2 groups `C` with operators** because clearing is a mid-calculation action, not a commit action. Having `C` next to `SAVE` in the old layout was an accident waiting to happen.

5. **Bottom row has no `=` duplicate.** The old draft had `=` twice — that wastes space and confuses muscle memory.

6. **`+` and `-` are NOT stacked in the same column.** The old layout had `+` appearing twice. Each operator appears exactly once.

### 8.2 History Screen

Accessed via the `☰` menu icon or a drawer.

```
╔══════════════════════════════════════════════════╗
║  ←  History                        🗑 Clear All  ║
╠══════════════════════════════════════════════════╣
║                                                  ║
║  ┌──────────────────────────────────────────┐    ║
║  │  125 + 300                               │    ║
║  │  = 425                          10:45 AM │    ║ ← Bold result, right-aligned time
║  │                            23 Nov 2026   │    ║
║  └──────────────────────────────────────────┘    ║
║                                                  ║
║  ┌──────────────────────────────────────────┐    ║
║  │  400 × 3                                 │    ║
║  │  = 1,200                        10:42 AM │    ║
║  │                            23 Nov 2026   │    ║
║  └──────────────────────────────────────────┘    ║
║                                                  ║
║  ... (ListView.builder, newest first)            ║
║                                                  ║
╚══════════════════════════════════════════════════╝
```

- **Swipe left** on any tile → delete with undo snackbar.
- **Tap** any tile → navigates back to calculator with that expression loaded.
- **Clear All** → confirmation dialog ("Delete all history? This cannot be undone.").

---

## 9. Color System

Built on a restrained 6-color palette. No gradients, no shadows deeper than `elevation: 2`. The goal is clarity under fluorescent shop lighting.

| Token | Hex | Used for |
|---|---|---|
| `surface` | `#F0F2F5` | App scaffold background |
| `card` | `#FFFFFF` | Display panel, keypad panel, history tiles |
| `brand` | `#E53935` | Header bar, menu icon container |
| `numKey` | `#FAFAFA` | Digit buttons (`0-9`, `00`, `.`) |
| `numKeyText` | `#1A1A2E` | Text on digit buttons |
| `opKey` | `#EDE7F6` | Operator buttons (`+`, `-`, `×`, `÷`) |
| `opKeyText` | `#4527A0` | Text on operator buttons |
| `actionKey` | `#FFEBEE` | `C` and `DEL` buttons |
| `actionKeyText` | `#C62828` | Text on `C` and `DEL` |
| `memoryKey` | `#FFF8E1` | `M+` and `M-` buttons |
| `memoryKeyText` | `#E65100` | Text on memory buttons |
| `saveKey` | `#1B5E20` | `SAVE` button background |
| `saveKeyText` | `#FFFFFF` | Text on `SAVE` |
| `equalsKey` | `#4527A0` | `=` button background |
| `equalsKeyText` | `#FFFFFF` | Text on `=` |
| `expression` | `#424242` | Expression text in display |
| `result` | `#000000` | Result text in display |
| `muted` | `#78909C` | Date/time, saved-results text |
| `memoryPill` | `#FFF3E0` | Memory indicator background |
| `memoryPillText` | `#BF360C` | Memory indicator text |

### Font Sizes

| Element | Size | Weight |
|---|---|---|
| App title | 20 sp | Bold |
| Date/time | 13 sp | Regular |
| Memory indicator | 14 sp | Semi-bold |
| Saved results | 13 sp | Regular |
| Expression | 24 sp | Regular |
| Live result | 42 sp | Bold |
| Digit buttons | 24 sp | Medium |
| Operator buttons | 26 sp | Bold |
| `SAVE` label | 18 sp | Bold |
| `=` label | 32 sp | Bold |

---

## 10. Provider Design

### `CalculatorProvider extends ChangeNotifier`

```
State:
  String _expression = ""
  String _result = "0"
  double _memory = 0.0
  List<HistoryModel> _recentSaved = []  // last 3

Methods:
  appendDigit(String d)      // "0"-"9", "00"
  appendDecimal()            // "."
  appendOperator(String op)  // "+", "-", "×", "÷"
  deleteLast()               // DEL
  clear()                    // C
  evaluate()                 // = (calls engine, does NOT save)
  save()                     // SAVE (calls evaluate first, then writes to DB, refreshes recent)
  memoryAdd()                // M+
  memorySubtract()           // M-
  memoryRecall()             // tap M: pill → paste value
  memoryClear()              // long-press M: pill → reset to 0
  restoreSaved(HistoryModel) // tap a saved result → load expression
  loadRecentSaved()          // called on init & after save
```

**Critical detail:** `evaluate()` and `save()` are separate actions.
- `=` calls `evaluate()` — shows the result but does NOT touch the database.
- `SAVE` calls `save()` — which internally calls `evaluate()`, writes to SQLite, refreshes the saved-results bar, and clears the display.

This prevents the database from filling up with intermediate calculations. The shopkeeper hits `=` to check a subtotal, then `SAVE` only when the final bill is confirmed.

### `HistoryProvider extends ChangeNotifier`

```
State:
  List<HistoryModel> _history = []
  bool _isLoading = false

Methods:
  loadAll()
  deleteOne(int id)
  deleteAll()
```

Loaded lazily when the history screen opens. No eager loading at startup.

---

## 11. HistoryModel

```dart
class HistoryModel {
  final int? id;
  final String expression;
  final String result;
  final DateTime createdAt;

  // fromMap(Map<String, dynamic>) — for SQLite reads
  // toMap() → Map<String, dynamic> — for SQLite writes
  // copyWith(...)
}
```

`createdAt` is stored as `int` (milliseconds since epoch UTC) in SQLite but exposed as `DateTime` in Dart. The conversion happens inside `fromMap` / `toMap`.

---

## 12. Performance Checklist

| Concern | Solution |
|---|---|
| Rebuilds on every keystroke | `Selector<CalculatorProvider, String>` for expression and result separately. Keypad never rebuilds — it's a `const` widget tree. |
| History screen with 10,000 entries | `ListView.builder` — only visible tiles are built. |
| Database on main thread | `sqflite` runs queries on a background isolate by default. Single inserts take < 1 ms. |
| App startup time | No async work before `runApp()`. Database opens lazily on first save. The calculator is usable instantly. |
| APK size | ~8 MB. Only 3 packages beyond Flutter core. |

---

## 13. Future Extension Points

The architecture has clear seams but no premature abstractions.

| Future feature | Where it plugs in |
|---|---|
| Line items (product × qty) | New `LineItemModel` + `line_items` table with `history_id` FK. `HistoryModel` gains an optional `List<LineItem>`. Display panel gains an expandable item list. |
| Tax / Discount | Computed fields on `HistoryModel`. Calculator engine gains `applyTax(rate)` and `applyDiscount(amount)`. Two new buttons or a bottom sheet. |
| Customer info | `customerName` column added via `onUpgrade`. Optional text field on the save action. |
| Receipt printing | New `print_service.dart` implementing an abstract `ReceiptPrinter`. ESC/POS over Bluetooth is a separate package. Zero changes to calculator or database code. |
| Daily totals / reports | SQL `GROUP BY date(createdAt)` query in `DatabaseHelper`. New `ReportsScreen`. |
| Themes / dark mode | `constants.dart` already centralizes all colors. Swap the map. |
| Multi-currency | `format_number.dart` already isolates formatting. Add a locale/currency setting. |

---

## 14. Build Phases

| # | Phase | Deliverable | Depends on |
|---|---|---|---|
| 1 | **Project scaffold** | `flutter create`, `pubspec.yaml` with 3 deps, folder structure | — |
| 2 | **Model + Database** | `HistoryModel`, `DatabaseHelper` with all 5 CRUD methods | 1 |
| 3 | **Calculator engine** | `evaluate()` with tokenizer, parser, formatter, all edge cases | 1 |
| 4 | **Providers** | `CalculatorProvider` and `HistoryProvider` wired to engine + DB | 2, 3 |
| 5 | **Widgets** | `CalculatorButton`, `DisplayPanel`, `SavedResultsBar`, `HistoryTile` | 1 |
| 6 | **Screens** | `CalculatorScreen` and `HistoryScreen` composing widgets + providers | 4, 5 |
| 7 | **Polish + test** | Edge case testing, number formatting, haptics, final color tuning | 6 |
