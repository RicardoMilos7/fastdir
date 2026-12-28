# AGENTS.md

Guidance for AI coding agents (and humans) working in this repository.

## What this is

FastDir is a fast disk usage analyzer for Windows (WinDirStat / WizTree
style), written in Carrot (edition 2027) with Radish UI. It also ships a
headless CLI (`fastdir_cli`) with JSON/NDJSON/CSV/HTML/binary output and an
MCP server. See [README.md](README.md) for the user-facing feature list.

## Workspace layout

| Package | Contents |
|---|---|
| `fastdir` (root) | `src/main.ct` (GUI, or the CLI for subcommands) |
| `packages/fastdir_core` | Tree model, parallel scanner, MFT reader, drives, file-system ops, formatting, categories, diff, duplicates, cleanup, compress, actions, basket, export, scanfile, history, integration, elevate, sysprefs, windows_apps |
| `packages/fastdir_treemap` | Squarified cushion layout, sunburst layout, hit-testing, parallel CPU rendering, offline HTML report |
| `packages/fastdir_updater` | Release check, SHA-256 verified download and self-update |
| `packages/fastdir_settings` | Persisted settings (`%APPDATA%\FastDir\config.toml`) and migrations |
| `packages/fastdir_locale` | UI string tables (16 languages) and locale-aware number/date formatting |
| `packages/fastdir_ui` | Radish desktop UI, list/treemap/sunburst panels, dialogs and menus |
| `packages/fastdir_cli` | Headless CLI, agent JSON/NDJSON/CSV schema and JSON-RPC 2.0 MCP server |

Dependency direction: `ui -> treemap -> core`, `ui -> updater`,
`ui -> settings`, `cli -> core`. **Only `fastdir_ui` may depend on `radish`**;
keep everything else GUI-free so it builds and tests quickly.

## Building, running and testing

Needs [Carrot](https://github.com/RicardoMilos7/carrot) 0.13.2 or newer.

```sh
# Format everything
carrot fmt --workspace

# Type-check and memory-check everything (including tests)
carrot check --workspace --tests

# Run the full test suite (includes leak checking)
carrot test --workspace

# Build release GUI and CLI binaries
carrot build --release

# Run the GUI app
carrot run .

# Run the CLI
carrot run -p fastdir_cli -- scan C:\Users --max-depth 1
```

Before opening a PR, `carrot fmt --workspace`, the type check and the full test
suite above must pass, with no new warnings in code you touched.

## Benchmarks: required for anything that touches scanning or performance

The benchmarks live in `packages/fastdir_core/benches/scanner.ct` (scan default
/ exclusions / 1 vs all threads, arena build, filling and sorting a huge folder,
sorting alone, finding duplicates, MFT parse and build) and
`packages/fastdir_treemap/benches/treemap.ct` (squarify layout for 1k / 10k /
100k nodes, CPU render, HTML report, sunburst render and hit test).

**You must run the benchmarks** when a change:

- touches the scanner or anything on the scan path in `fastdir_core`
  (directory listing, the threads, tree / arena building, hard-link handling,
  exclusions, sorting, size accounting, extension / category stats), **or**
- could otherwise affect performance (hot loops, allocations, data structures,
  locks, build profiles), **or**
- touches the treemap layout or renderer (then run the treemap benches too).

Compare against `main` using a saved baseline:

```sh
git checkout main
carrot bench packages/fastdir_core --bench scanner --save-baseline main
git checkout <your-branch>
carrot bench packages/fastdir_core --bench scanner --baseline main
# and, for treemap changes, after saving a main baseline the same way:
carrot bench packages/fastdir_treemap --bench treemap --baseline main
```

Carrot deletes the baseline of a `benches/` program before the next run
([carrot#2102](https://github.com/RicardoMilos7/carrot/issues/2102)); until that
is fixed, compare the printed numbers of the two runs, taken in turns.

The scan benches use a synthetic tree generated once in `fastdir-bench-tree` in
the temporary folder (or in `FASTDIR_BENCH_TREE`); these are warm-cache numbers,
so run on an otherwise idle machine and rerun anything that looks noisy.

**Document the results in the PR description**, in a `## Benchmarks`
section: the benchmarks you ran, the before/after numbers (or the change in %),
and the machine/OS. **Any regression must be called out explicitly**, even a
small one: say which benchmark regressed, by how much, and why it is acceptable
(or what the trade-off buys). Never hide or omit a regression.

## Pull requests

- **Always say which issue the PR closes** using a GitHub closing keyword in
  the description, e.g. `Closes #66` (one line per issue). If there is no
  issue, say so explicitly.
- Title: short imperative summary followed by the issue number, e.g.
  `Add file-type categories and category breakdown (#66)`.
- Description sections: `## What changed` (bullets), `## Tests` (the exact
  commands you ran), and `## Benchmarks` when required (see above).
- Branch off `main`; never commit directly to `main`.

## Code conventions

- **The version** is written down once, as `version` in the root `carrot.toml`.
  Code reads it with `fastdir_locale.version()`.
- **User-facing strings** go through `fastdir_locale` (`t` / `fmt`), never
  hard-coded in the UI. Add new keys to `en.ct` and translate them in **all**
  16 languages; the `every_language_covers_every_key` test enforces this.
  Numbers and dates use the locale helpers (`format_count`, `format_date`,
  `format_relative`, ...).
- **Settings** live in `fastdir_settings`; new fields need a sensible
  default and must keep older `config.toml` files loading (migrations are
  automatic, don't break them).
- **CLI JSON schema** (`fastdir.scan` / `fastdir.top`, `version: 1`): fields
  may be added but never renamed or removed. Update the README's schema
  section when you add one.
- Windows is the primary target, but `fastdir_core` and the benches must
  keep building on Linux and macOS (`target.os` paths).
- File operations must update the tree in place (no full rescan).
- Update `README.md` when you add or change a user-visible feature, a CLI
  flag, a setting or a keyboard shortcut.
- Add tests for new logic in the GUI-free crates.
- Every control needs a name and a role for screen readers (`voice.spoken`); a
  test looks for focusable controls without a name.
