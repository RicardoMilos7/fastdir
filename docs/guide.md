# FastDir desktop guide

[Install](../README.md#install) · [Scan settings](#scan-settings) · [Scan history](#scan-history-and-growth-over-time) · [Keyboard shortcuts](#keyboard-shortcuts) · [Accessibility](#accessibility)

## Start a scan

Choose a drive from the overview or press **Ctrl+O** to select a folder. On Windows, you can also pass a path or a saved scan to the executable.

```text
fastdir.exe              open the drive overview
fastdir.exe D:\          scan a drive right away
fastdir.exe "C:\Users"   scan a folder right away
fastdir.exe scan.json    open a scan saved earlier
fastdir.exe scan.fdscan  open a binary scan saved earlier
```

- **Live progress** – files, folders, bytes, files/s, the current path, and a
  real percentage when you scan a whole drive.
- **Partial results while scanning** – each top-level folder appears in the
  tree as soon as it finishes, and the treemap preview refreshes about once a
  second, so you can start browsing before the scan ends. Turn it off under
  `…` → *Show partial results while scanning*.

## Explore the results

- **Directory tree** with subtree-percentage bars, %, size, items, files,
  folders, last change and (when owners are collected) owner. Sort by any
  column.
- **Search and filters** – `Ctrl+F` filters the tree by name or glob
  (`*.iso`), expanding to every match. Filter by minimum size, extension and
  modified date (`Ctrl+Shift+F`).
- **Cleanup finders** – the same dialog (`Ctrl+Shift+F`) has a *cleanup
  finders* choice that narrows the list to empty folders, zero-byte files or
  paths longer than a length limit (260 characters by default). Results are
  ordinary rows: select, open, delete or move them as usual.
- **Top files** – a flat, sortable list of the N largest files in the whole
  scan (bounded heap, default 1,000), the quickest way to find cleanup
  targets.
- **Extension list** with the colour each type has in the treemap. A
  *By category / By extension* switch groups extensions into file-type
  categories (video, images, audio, archives, documents, code, executables,
  disk images, system and other), expandable to their extensions, with a
  stacked share bar. The same panel switches to *By owner* when the scan
  collected owners. Clicking a category (or an owner) highlights its files
  in the treemap, which can also be coloured by category.
- **Cushion treemap** (squarified, SequoiaView-style shading), rendered on
  the CPU in parallel and drawn as one image. Hover to see a path, click
  to find the item in the tree, double-click to open it. Zoom into any
  folder and climb back out with the breadcrumb above the treemap.
- **Sunburst view** as an alternative to the treemap (`…` → *Show as
  sunburst*, or *Settings → Treemap → View*; `layout = "sunburst"` under
  `[treemap]` in the config). The folder sits in the middle and every
  level below it is a ring, up to eight levels deep; zoom in to go
  deeper. It shares everything with the treemap: selection, hover, zoom,
  the breadcrumb, palettes, the extension / age / category / change colour
  modes, highlights, free space / unknown and the size-on-disk metric.
  Clicking the centre selects the folder being shown.
- Panels can be resized by dragging.
- **Colour by age** – switch the treemap from extension colours to a
  new-to-old scale (under a week, a month, six months, a year, three years,
  older). The legend below the treemap totals each bucket, the colour-blind
  palette gets its own safe scale, and the file list can tint its *Last change*
  column to match.

## Scan settings

- **Fast, multi-threaded scanning** - a work-stealing thread pool lists
  directories in parallel. On Windows each listing is a batched
  `GetFileInformationByHandleEx` call (`FileIdBothDirectoryInfo`) that returns
  names, sizes, timestamps and file IDs together, so there's no per-file
  `stat`. ~2.7 million files / 500 GB in about 17 s on a warm cache.
- **Fast NTFS scan (default)** - with *Settings → Fast NTFS scan (MFT)* (on
  by default; `--no-mft` turns it off on the command line) and FastDir
  running as administrator, an NTFS
  volume is scanned by reading its Master File Table directly: large
  sequential reads instead of one listing per folder. Sizes, size on disk,
  hard links and `<Unknown>` follow the same rules as the normal scan. On
  other file systems, without administrator rights, or when following
  junctions or collecting owners, the normal scan runs instead, and the scan
  notice says which path was used. The MFT path opens the raw volume device
  (for example `\\.\C:`), which is why it needs administrator rights. An explicit
  `use_mft = false` in `config.toml` is kept.
- **NTFS alternate data streams (opt-in)** - with *Settings → Count alternate
  data streams* (or `--streams` on the command line), named streams such as
  the `Zone.Identifier` a downloaded file carries are measured too and shown
  in their folder as `<Alternate streams>` instead of being left in
  `<Unknown>`. Free with the fast NTFS scan; the normal scan has to open every
  file, so it is noticeably slower. Non-NTFS volumes are unaffected.

- **File owners and per-user totals** - opt-in *Collect file owners* scan
  setting (`--owners` in the CLI) records who owns each entry as
  `DOMAIN\user` (the raw SID when the account cannot be resolved). An
  **Owner** column can be shown in the tree and top-files lists, and a
  *By owner* view totals size, size on disk and file count per account.
  Click a user to highlight their files in the treemap and filter the list.
  Off by default: Windows needs one security query per file, which can make
  a scan several times slower, while Unix takes the uid from the listing it
  already does. Memory and the default scan are unaffected (an owner is a
  `u16` in a side array that only exists when the option is on).

## How FastDir counts disk space

- **Size on disk** - every row shows the allocated size next to the logical
  size, so compressed, sparse and tiny cluster-slack files are counted the way
  the volume sees them. The treemap can use either metric (`…` →
  *Treemap: size on disk*).
- **Hard links counted once** - files sharing a file ID (for example under
  `C:\Windows\WinSxS`) are counted the first time and marked as `hard link`
  afterwards, so totals are not inflated.
- **Cloud placeholders** - online-only OneDrive Files On-Demand files (and
  other cloud-sync placeholders) report their full size but occupy almost no
  disk space. They are tagged *online-only* in the list and the treemap
  tooltip (`"cloud": true` in the JSON output), and their size on disk is the
  tiny local footprint. The scan reads only directory metadata (attributes
  and sizes), never file contents, so it does not download (hydrate) them;
  the duplicate finder skips them for the same reason.

- **`<Free space>` and an explained `<Unknown>`** – a whole-drive scan adds
  the free space and `<Unknown>` (used space the scan could not attribute to
  a file) so the picture adds up to the volume. What can be measured is
  split out of `<Unknown>`:
  - `<NTFS metadata>`: the metadata files a listing never returns (`$MFT`
    and friends, often several GB on a system drive).
  - `<Shadow copies>`: restore-point storage in `System Volume Information`,
    measured when running as administrator. Double-click it to open the
    System Protection settings (nothing is deleted).
  - `<Alternate streams>`: NTFS named data streams (for example
    `Zone.Identifier`), shown inside the folder that holds them when
    *Count alternate data streams* / `--streams` is on.
  - Store apps: `C:\Program Files\WindowsApps` cannot be listed without
    elevation, but each registered package folder is read on its own and
    shown under it, so those GBs are no longer unknown.

  Folders that could not be read are listed by **Show folders** on the
  warning banner, or by double-clicking `<Unknown>`; click one to jump to it
  in the tree. Run as administrator to include them. When *Skip the Windows
  folder* is on, the same dialog notes that its bytes are in `<Unknown>`. The
  CLI lists the unreadable folders in the `unreadable` field and also reads
  Store packages one by one.

## File operations

- **File operations** that update the tree in place, with no rescan:
  rename, move (also across drives), move to Recycle Bin, delete permanently,
  refresh a single folder, show in Explorer, open, copy path.
- **Compression** (Windows on NTFS volumes): right-click **Compress…** to
  shrink files and folders with NTFS compression (LZNT1) or the CompactOS /
  WOF algorithms (XPRESS4K, XPRESS8K, XPRESS16K, LZX). The dialog shows the
  item count, total size, an estimated saving and can skip already-compressed
  formats (`.zip`, `.7z`, `.mp4`, `.jpg`, …); folders can also be flagged so
  new files inherit NTFS compression. It runs on the file-operation queue
  with progress and cancel, reports items that could not be compressed, and
  updates the size on disk in place. **Uncompress** reverses it. The actions
  are hidden on non-NTFS volumes and on machines that are not Windows.
- **Multi-select**: Ctrl+click toggles, Shift+click selects a range (also in
  the treemap, where every selected cell is outlined). The status bar shows
  the count and total size; move / recycle / delete run on the whole
  selection after one confirmation.
- **Deletion basket**: press **Ctrl+B** to collect the selection while you
  browse (across folders, tabs, filters and rescans) — the toolbar button
  shows the item count and total size. **Ctrl+Shift+B** (or the toolbar
  button) opens the basket to review the list, take items out, empty it,
  then recycle or delete everything in one confirmed step. Items inside a
  collected folder are covered by it and never counted or deleted twice.

## Finding duplicates

The **Duplicates** tab next to *Top files* searches the current scan for
files with identical content (1 MB and larger). Hashing runs in the
background with a progress line and a Cancel button; only files that share a
size are read, and only those whose first and last 64 KB also match are
hashed in full.

- Results are grouped, largest waste first: each group header shows how many
  copies there are and how much space the extra ones waste.
- Select a copy to keep it (selecting a group header keeps its first copy),
  then use **Other copies to Recycle Bin** or **Hard-link other copies**.
  Both ask for confirmation and run through the same queue as deletes and
  moves.
- Hard-linking re-checks that the files are still byte-identical, then
  replaces each extra copy with a hard link to the kept one, so every path
  keeps working while the data is stored once. Editing any of the linked
  paths changes all of them. All copies must be on the same NTFS volume.
- The list and treemap update in place: deleted, moved and hard-linked copies
  drop out of their groups. `Enter` shows the selected copy in the tree; the
  context menu and `Delete` act on it like anywhere else.

## Cleaning up known locations

The **Cleanup** tab next to *Duplicates* looks for reclaimable space in the
current scan: temp folders, browser caches, `node_modules` and Cargo `target`
folders (the latter only next to a `Cargo.toml`), Windows Update downloads,
`Windows.old` and downloads older than 90 days. Suggestions below 1 MB are
skipped and only locations inside the scan take part.

- Results are listed biggest first with their size and item count, plus a
  total at the top.
- **Move to Recycle Bin** / **Delete permanently** clean up the selected
  suggestion after asking for confirmation — always, whatever the confirm
  settings say, since a suggestion can stand for thousands of files. Both run
  through the same file-operation queue as other deletes, and the list refreshes
  in place as its targets leave the tree.
- Temp folders, caches and Windows Update files suggest their *contents* (the
  folder itself stays); `Windows.old` and stale downloads suggest the folders
  and files themselves.
- `Enter` shows the selected suggestion in the tree. The regular `Delete` key
  and the context menu stay away from this tab: a suggestion stands for many
  items, so it can only be cleaned up through the tab's own confirmed actions.

## Custom actions

FastDir can run your own commands on the selected file or folder. They appear
in the right-click **Run** submenu (and, optionally, on `Ctrl+1`…`Ctrl+9`).
Define them under Settings → Actions or directly in `config.toml`:

```toml
[[actions]]
name = "cargo clean"
command = "cargo"
args = ["clean"]
working_dir = "{path}"        # placeholders: {path} {name} {parent} {ext}
applies_to = "dir"            # dir | file | both
match = "Cargo.toml"          # file the folder must contain, or a name glob
confirm = true                # show the exact command line first
refresh_after = true          # re-scan the folder in place afterwards
show_output = false           # show stdout/stderr in a dialog
enabled = true
shortcut = 1                  # optional: Ctrl+1

[[actions]]
name = "Open in VS Code"
command = "code"
args = ["{path}"]
applies_to = "both"
confirm = false
```

- **Placeholders** are replaced per item. `{path}` is the full path, `{name}`
  the file/folder name, `{parent}` the containing folder and `{ext}` the
  extension (empty for folders).
- **Direct execution**: commands are spawned directly, not through a shell,
  so paths with spaces or non-ASCII characters work without quoting. Set
  `shell = true` to run through `cmd /C` / `sh -c` instead; placeholder
  values are then quoted for the platform shell.
- **`match`** narrows where an action appears: a plain name must be a file the
  folder contains (`Cargo.toml`, `.git`), and a glob (`*.zip`) is matched
  against the item's name. For files, a plain name compares with the file name.
- **`working_dir`** defaults to the item (a file's folder for files); `{path}`
  and `{parent}` can be used explicitly.
- **Safety**: actions with `confirm = true` show the full command line before
  anything runs. FastDir ships four disabled examples (open terminal here,
  open in VS Code, `cargo clean`, `git gc`) to copy from. Multi-select runs
  the action once per item through the same queue as deletes and moves.

## Export a report

Choose **Export → HTML report** to save the totals, treemap, largest files,
and a collapsible folder tree in one HTML file. Adjust the depth and
**Include files** settings to control how much detail appears. Anyone can
open the report offline in a browser without installing FastDir.

To generate the same report from a terminal, use
`fastdir-cli scan <path> --format html -o report.html`.

## Opening a saved scan

A scan exported from the GUI (JSON) or written by `fastdir-cli scan` (JSON or
the compact binary `.fdscan` format) can be opened again without rescanning,
which is handy when the data came from a server, a NAS or another machine:

- **Open scan…** in the toolbar `…` menu or on the drive overview
  (`Ctrl+Shift+O`), with a `.json` / `.fdscan` file picker.
- Pass the file on the command line (`fastdir.exe scan.json`) or drop it on
  the window.
- A banner marks the tree as a **saved scan** and shows the root and the time
  it was scanned.
- Rename, move, recycle, delete, open and reveal only work when the selected
  path still exists on this machine. **Rescan** starts a real scan of the
  saved root (or asks for a folder when it no longer exists).

Both formats keep hard-link markers: an extra link is listed without its
bytes, which are counted once at the entry that owns them. JSON documents
written by older versions have no markers, so those entries come back as
plain files (the bytes are still kept). Drive pseudo-items (`<Free space>`,
`<Unknown>`) and the per-folder `<Alternate streams>` item keep their kind,
which is what lets a later comparison report the change in free space. Owner
names, when the document has them, are kept and shown again. Opening a
truncated document (`--max-depth` or `--no-files`) also means totals only
reflect the entries that were written.

## Comparing two scans

**Compare with a saved scan…** in the toolbar `…` menu diffs the current tree
(possibly itself a saved scan) against a saved scan (JSON or `.fdscan`)
opened from disk. Items are matched by their relative path under the root, so
the saved scan does not have to come from this machine.

- The tree gets **Δ size**, **Δ %** and **Status** (New / Grew / Shrank /
  Unchanged) columns. Click them to sort; the initial order is the folder that
  grew the most.
- A **Removed** tab lists items that only exist in the baseline. A removed
  folder is one row with its total size and item count, not one row per file.
- `…` → *Colour treemap by change* switches the treemap to diverging colours
  (green shrank, red grew, grey unchanged) with a legend; the intensity follows
  the size of the change.
- The status bar shows the net change and, when both documents are whole-drive
  scans with volume data, the change in free space.
- A root mismatch (the saved scan is of another folder) shows a warning but
  still compares.

The diff keeps only changed nodes plus the top-most removed entries, so a
comparison starts quickly and does not keep a second copy of the whole tree in
memory.

## Scan history and growth over time

A **snapshot** is a compact saved scan with the time it was taken. Snapshots
live in `%APPDATA%\FastDir\snapshots`, one sub-folder per scanned folder or
drive, named by UTC time (`20261110T081500Z.json`). Each one is an ordinary
saved scan: it opens with *Open scan…*, works with *Compare with a saved
scan…* and with `fastdir-cli diff`.

- **Saving.** `…` → *Save snapshot* saves the scan on screen. Settings →
  Snapshots → *Save a snapshot after every scan* does it automatically (off
  by default, since whole-drive snapshots can be large). For a regular
  history without opening the app, schedule `fastdir-cli snapshot` (below).
- **Growth over time.** `…` → *Growth over time…* shows the selected folder
  (or the scan root) in every snapshot that contains it: snapshots of the
  folder itself *and* of any folder or drive above it, so a nightly snapshot
  of `D:\` gives a history for every folder on `D:`. The dialog charts the
  size per snapshot (plus the current scan), lists the change between
  snapshots and offers **Compare** to open the full comparison view against a
  snapshot of the same root.
- **Retention.** Settings → Snapshots keeps at most 10, 30 (default) or 100
  snapshots per folder, or no limit, and removes snapshots older than 90 days,
  a year (default) or never. It is applied every time a snapshot is saved; the
  newest snapshot is always kept. The same values live in `config.toml`:

```toml
[snapshots]
dir = "D:\\FastDir snapshots"   # optional; default %APPDATA%\FastDir\snapshots
auto_save = false
keep_count = 30                 # 0 = no limit
max_age_days = 365              # 0 = no limit
```

A scheduled task that snapshots `D:` every night and follows the app's
retention settings:

```powershell
# Per-user install path; all-users installs live in C:\Program Files\FastDir
$cli = "$env:LOCALAPPDATA\Programs\FastDir\fastdir-cli.exe"
$action = New-ScheduledTaskAction -Execute $cli -Argument 'snapshot D:\ --config --quiet'
$trigger = New-ScheduledTaskTrigger -Daily -At 3am
Register-ScheduledTask -TaskName 'FastDir snapshot D' -Action $action -Trigger $trigger
```

## Preferences

- **Themes and settings** (`Ctrl+,`). The
  *System* option follows the Windows light / dark setting. Everything is
  remembered between launches: window geometry, panel sizes, sort order, the
  last scanned path, size units (binary / decimal), relative or absolute
  dates, visible columns, percent base, treemap palettes (including a
  colour-blind-safe one), flat shading, cell borders, age-tinted dates,
  list-only mode, excluded
    paths, hidden/system skipping, skipping the Windows folder (opt-in, makes
  system-drive scans much faster), fast NTFS scanning through the MFT (default,
  needs administrator rights), junction following (opt-in), thread count,
  startup mode, single-instance mode, interface scale, update channel and
  frequency, per-action delete confirmations, custom cleanup actions, whether
  the list stays on the current item after a delete (on by default) and the
  default delete action.
- **Localized UI** (Settings → Language, applies immediately): English,
  Spanish, French, German, Italian, Portuguese, Dutch, Polish, Russian,
  Ukrainian, Turkish, Chinese, Japanese, Korean, Arabic and Czech. New
  installs follow the Windows display language; numbers and dates (digit
  grouping, decimal separator, date order, relative times like
  "3 days ago") follow the selected locale too.
- **Explorer integration** (optional, from the installer): right-click any
  folder or drive → *Analyze with FastDir*. It can also be toggled per-user
  under Settings → Integration (all-users installs stay installer-managed).

## Updates and configuration

FastDir checks GitHub Releases in the background on its configured schedule
(per launch, daily or weekly; stable or pre-release channel). When a
newer version exists, a notification and a toolbar button offer **Update now**
(downloads, verifies the SHA-256 and relaunches), **Release notes** and **Skip
this version**. Use the toolbar's `…` menu to check manually or to turn the
automatic check off. All settings live in `%APPDATA%\FastDir\config.toml`,
grouped into `[scan] [treemap] [list] [sort] [ops] [startup] [updates]` and
`[appearance]`, `[integration]`, `[locale]`, `[snapshots]`, `[categories]` and
`[[actions]]` sections (older config files migrate automatically). Unknown extensions fall
into *Other*; move or add extensions to a category in `[categories]`:

```toml
[categories]
video = ["mp4", "m4v", "custom-video"]
documents = ["pdf", "txt", "my-notes"]
```

## Keyboard shortcuts

| Key | Action |
|---|---|
| ↑ ↓ / PgUp PgDn / Home End | Move the selection |
| Shift+↑ / Shift+↓ | Extend the selection |
| → / ← | Expand / collapse (or go to parent) |
| Enter | Toggle the folder |
| Backspace | Select the parent folder |
| Ctrl+Enter | Open with the default app |
| Z | Zoom the treemap into the selected folder |
| Shift+Z | Zoom the treemap out one folder |
| F8 | Move keyboard focus to the treemap (and back) |
| Tab / Shift+Tab | Cycle search box → list → treemap |
| ↑ ↓ ← → *(treemap focused)* | Select the neighbouring cell; the list follows |
| ← → / ↓ / ↑ *(sunburst focused)* | Move round the ring / step out into the largest child / step back in to the parent |
| Enter / Backspace *(treemap focused)* | Zoom into the selected folder / zoom out |
| Esc *(treemap focused)* | Give the keys back to the list |
| Ctrl+E | Show in Explorer |
| Ctrl+Shift+C | Copy the path |
| F2 | Rename |
| Ctrl+M | Move to… |
| Del | Move to Recycle Bin |
| Shift+Del | Delete permanently |
| Ctrl+B | Add the selection to the deletion basket (or take it out) |
| Ctrl+Shift+B | Open the deletion basket |
| F5 | Refresh the selected folder |
| Ctrl+R | Rescan everything |
| Ctrl+O | Scan a folder… |
| Ctrl+F | Focus the search box |
| Ctrl+Shift+F | Minimum size / extension / date filters and cleanup finders |
| Ctrl+1 … Ctrl+9 | Run the custom action bound to that number |
| Esc | Stop scanning, clear the filter, cancel a move or delete |
| Ctrl+T | Toggle light / dark |
| Ctrl+, | Open settings |

## Accessibility

- Everything is reachable by keyboard, including the treemap: press **F8**
  (or click a cell) and the arrow keys walk between cells, with an accent
  focus ring around the selected cell and the panel. The list selection
  stays in sync. The sunburst view works the same way: left and right move
  round a ring, down steps out a level and up steps back in.
- **Tab / Shift+Tab** move between the search box, the list and the
  treemap. Dialogs trap focus, close with Esc and give focus back to where
  it was.
- **Screen readers** (NVDA, Narrator, VoiceOver, Orca) work through
  [AccessKit](https://accesskit.dev), the `accesskit` library beside the
  program (FastDir runs without it, but screen readers then see an empty
  window). Buttons, switches, fields, tabs and dialogs have names and roles, list rows expose name,
  size and share plus their level / expanded / selected state, the status
  bar is a status region, and a live region announces "scan started", the
  scan summary and each selected item.
- **Contrast:** text and button colours in both themes meet WCAG AA
  (4.5:1); this is enforced by a unit test. The treemap highlight, age and
  change colour modes always show a text legend, and selected rows use a
  marker bar as well as a tint.
- **OS settings:** a Windows high-contrast theme replaces the app palette,
  "Show animations" off disables animations, and "Make text bigger"
  multiplies the interface scale (Settings → Appearance goes up to 200 %).

## Linux installation

The [Linux releases](https://github.com/enekocm7/fastdir/releases) target
x86_64 and require glibc 2.39 or newer. Replace `<version>` with the version
number in the downloaded filename.

| Distribution | Install | Updates |
|---|---|---|
| Debian, Ubuntu, Mint, Pop!_OS | `sudo apt install ./FastDir-<version>-amd64.deb` | install the next `.deb` the same way |
| Fedora, RHEL / Alma / Rocky, openSUSE | `sudo dnf install ./FastDir-<version>-x86_64.rpm` (`sudo zypper install …` on openSUSE) | install the next `.rpm` the same way |
| Arch, Manjaro, EndeavourOS | `paru -S fastdir-bin` (or any AUR helper) | your AUR helper |
| NixOS / Nix | `nix run github:enekocm7/fastdir` (CLI: `nix run github:enekocm7/fastdir#fastdir-cli -- scan /`) | `nix profile upgrade` / your flake inputs |
| Any distribution | `chmod +x FastDir-<version>-x86_64.AppImage && ./FastDir-<version>-x86_64.AppImage` | in the app (**Update now** replaces the AppImage file) |
| Any distribution | unpack `FastDir-<version>-linux-x64.tar.gz` | download the next release by hand |

For `.deb`, `.rpm`, AUR, and Nix installations, FastDir directs you to your
package manager when an update is available.
