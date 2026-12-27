# Building from source

FastDir is written in [Carrot](https://github.com/RicardoMilos7/carrot) with its
UI toolkit Radish. It needs a Carrot newer than 0.12.1 (until the next release
is out, build the compiler from its `main` branch).

```sh
carrot run . --release
```

The compiler embeds the icon ([`assets/fastdir.ico`](../assets/fastdir.ico)), the
manifest and the version information named in [`carrot.toml`](../carrot.toml).

For screen reader support in a local build, fetch the library beside the program:

```sh
packaging/accesskit.sh windows target/carrot/release/bin    # or linux, macos
```

## Project layout

FastDir is a Carrot workspace. The root package is a thin binary; all reusable
logic lives in focused packages so it can be built and tested without the UI:

| Package | Contents |
|---|---|
| `fastdir` (root) | `src/main.ct` (GUI, or the CLI for subcommands) |
| `packages/fastdir_core` | Tree model, parallel scanner, drives, file-system ops, formatting |
| `packages/fastdir_treemap` | Squarified cushion layout, sunburst layout, hit-testing and CPU rendering |
| `packages/fastdir_updater` | Release check, verified download and self-update |
| `packages/fastdir_settings` | Persisted settings (`config.toml`) |
| `packages/fastdir_locale` | Translations, number and date formatting |
| `packages/fastdir_ui` | Radish window, list/treemap panels, dialogs and menus |
| `packages/fastdir_cli` | Headless CLI (`fastdir_cli` binary, shipped as `fastdir-cli`), agent JSON schema and MCP server |

Dependency direction is `ui -> treemap -> core`, `ui -> updater` and
`ui -> settings`; `cli -> core`. Only `fastdir_ui` depends on Radish.

Run the tests of every package, which also check for memory leaks, with:

```sh
carrot test --workspace
```

## Benchmarks

Scanner, tree-building, MFT and treemap benchmarks work on Windows, Linux and
macOS:

```sh
carrot bench packages/fastdir_core --bench scanner       # scan (default, exclusions, 1 vs all threads), arena build, sorting, MFT parse and build
carrot bench packages/fastdir_treemap --bench treemap    # squarify layout for 1k / 10k / 100k nodes, CPU render, sunburst render / hit test
```

The scan benchmarks use a synthetic tree (200k files, 20k directories, a few
huge folders, fixed seed) that is generated once in `fastdir-bench-tree` in the
temporary folder, or in the folder named by `FASTDIR_BENCH_TREE`, and reused;
delete that folder to regenerate it. Run on an otherwise idle machine; these are
**warm-cache** numbers.

To check a change against a baseline:

```sh
git checkout main
carrot bench packages/fastdir_core --bench scanner --save-baseline main
git checkout my-branch
carrot bench packages/fastdir_core --bench scanner --baseline main
```

For a **cold-cache** run before a release, scan a real folder after dropping the
OS file cache: reboot (or on Linux `sync; echo 3 | sudo tee /proc/sys/vm/drop_caches`,
on macOS `sudo purge`), then run
`carrot run -p fastdir_cli --release -- scan <path>` once and note the time.
Subsequent runs are warm.

## Building the installer locally

Install [Inno Setup 6](https://jrsoftware.org/isinfo.php), then:

```powershell
carrot build --release
bash packaging/accesskit.sh windows    # Git Bash
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /DAppVersion=0.4.1 installer\fastdir.iss
```

The installer is written to `dist\`.

## Building the Linux packages locally

`packaging/linux/package.sh` builds the `.deb`, `.rpm` and AppImage from the
release binaries; see [`packaging/README.md`](../packaging/README.md) for the
tools it needs and how the release workflow uses it.
