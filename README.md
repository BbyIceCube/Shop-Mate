# Shop Mate

An offline-first Flutter calculator and unit converter built for shopkeepers, retailers, and wholesalers. It combines rapid cashier bill calculation, local SQLite sales tracking, and practical unit/packaging/currency conversions in a dark iPhone-style interface.

---

## Core Features & Functions

### 1. Shopkeeper Calculator
- **Arithmetic & Live Preview:** Evaluates multi-term expressions (`+`, `-`, `×`, `÷`, `%`) with standard operator precedence, shop discount/tax percentage math (`1000 - 10%`), decimal support, `00` fast-entry key, negative numbers, and division-by-zero protection.
- **Editable Expression & Result Fields:** Tap anywhere inside the expression or result line to position the cursor and edit with on-screen keys or a physical keyboard. The active field smoothly animates to the large bold font.
- **Auto-Save on `=`:** Pressing `=` (on-screen button or physical `Enter` / `=`) evaluates the expression and automatically saves valid bills to local storage (skipping empty inputs, error states, and `M+` edit mode).
- **Paid & Change Calculation:** After evaluating a bill, tap **Paid** to enter the amount received and see live **Change** or **Short** amounts; pressing `=` again saves the Paid/Change figures to the bill.
- **Clear & Delete Controls:**
  - `DEL` deletes at the active cursor position.
  - `C` clears the current calculation while preserving memory.
  - `AC` clears everything including memory (`M:`).
- **Invalid-Key Warnings:** Displays a floating red warning banner for invalid keyboard characters, duplicate decimals, invalid operators on empty input, empty saves, or division by zero.

### 2. Running Memory (`M+` / `M-` / `M:`)
- **`M+` / `M-`:** Adds or subtracts the current value from memory, displays the new running total immediately, and resets input state (like `=`) so the next digit starts a fresh entry.
- **`M:` Badge Controls:**
  - **Tap:** Recalls the current memory total onto the display.
  - **Double-tap:** Loads every `M+`/`M-` entry as an editable expression (`500+50-...`); pressing `=` updates memory with the edited total.
  - **Long-press:** Clears memory (`MC`).

### 3. Sale History & Local Database
- **Recent Bills Bar:** Shows the 3 most recently saved bills on the display panel for one-tap restore.
- **In-Place Bill Editing:** Restoring a saved bill from recent bills or Sale History and pressing `=` after editing updates the existing record instead of creating a duplicate.
- **Date-Grouped Sale History:** Groups saved bills by calendar date with SQL `SUM()` daily totals and database size inspection (`AppBar` badge).
- **Date Sales Detail Page:** Tapping a date opens a numbered single-line list (`#1`, `#2`, ...) with swipe or button delete and confirmation dialogs for individual bills, single days, or clearing all history.
- **Optimized SQLite Storage (`v3`):** Stores monetary results in exact integer minor units (`result_minor`), local `date_key` (`YYYYMMDD`), and Unix-second timestamps with WAL mode, composite indexing, lossless migrations, and `VACUUM` on bulk deletes (with `localStorage` fallback on Web).

### 4. Unit Converter *(Drawer → Unit converter)*
- **Main Shop Categories:** **Weight / Mass** (including Myanmar `KyatThar (kt)` and `PeikThar (pt)`), **Currency**, **Volume** (US customary), and **Length**, plus an expandable **Other** section (**Packaging / Quantity**, **Cooking / Kitchen**, **Area**, **Temperature**, **Time**, **Speed**, **Digital Storage** SI vs. binary, **Energy**, **Power**, **Pressure**, and **Fuel Economy**).
- **Instant & Multi-Unit Conversion:** Live calculation while typing, From/To searchable unit selectors, Swap button, Clear input, one-tap Copy, and a full breakdown across all units in the selected category.
- **Packaging & Custom Units:** Supports `piece`, `pair`, `dozen`, `score`, `gross`, and user-defined packaging chains (`box`, `carton`, `pack`, etc.) or custom units with validation and cycle detection.
- **Live & Offline Currency:** Fetches live rates via ExchangeRate-API (`THB`, `CNY`, `JPY`, `USD`, `SGD`, `GBP`, `MMK`, `EUR`, `MYR`) and caches them in SQLite for offline use with a live/cached timestamp banner and manual Refresh.
- **Favorites & Conversion History:** Star pairs for quick access and reuse or clear saved conversions.

---

## Project Structure

- `lib/main.dart` — App entry point and `MultiProvider` setup
- `lib/screens/` — `calculator_screen.dart`, `history_screen.dart`, `date_sales_screen.dart`, `unit_converter_screen.dart`, `converter_detail_screen.dart`, `converter_saved_screen.dart`, `custom_units_screen.dart`
- `lib/providers/` — `calculator_provider.dart`, `history_provider.dart`, `unit_converter_provider.dart`
- `lib/services/` — `calculator_engine.dart`, `unit_converter_engine.dart`, `currency_service.dart`
- `lib/database/` — `database_helper.dart` and conditional `web_storage` helpers
- `lib/models/` & `lib/utils/` — `history_model.dart`, `unit_model.dart`, `unit_definitions.dart`, `format_number.dart`, `constants.dart`

---

## Commands

```bash
# Static analysis
flutter analyze

# Run unit & widget tests
flutter test

# Build release Android APK
flutter build apk --release
```
