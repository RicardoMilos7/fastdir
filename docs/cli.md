# FastDir command line

[Options](#options) · [Exit codes](#exit-codes) · [JSON schema](#json-schema) · [NDJSON streams](#ndjson-streams) · [MCP server](#mcp-server)

Use `fastdir-cli` to scan from a terminal or script. On Windows, run `.\fastdir-cli.exe` from the FastDir folder if the executable is outside your `PATH`. The desktop executable accepts the same commands, but `cmd.exe` may return before it finishes.

## Commands

```text
fastdir-cli scan <path> [options]   the tree under <path> (JSON by default)
fastdir-cli top <path> [options]    the largest files under <path>
fastdir-cli duplicates <path> [options]
                                    groups of identical files and the space they waste
fastdir-cli diff <old> <new>        what changed between two scans
fastdir-cli snapshot <path> [options]
                                    scan <path> and save a timestamped snapshot
fastdir-cli history <path> [options]
                                    the size of <path> in every saved snapshot
fastdir-cli mcp                     MCP server on stdin/stdout (see below)
fastdir-cli config [<file>]         the scan options a config file gives (see --config)
fastdir-cli help [<command>]        help for a command
fastdir-cli --version
```

```powershell
# Ten largest folders directly under C:\Users
fastdir-cli scan C:\Users --max-depth 1 --no-files |
  jq '.tree.children | sort_by(-.size) | .[:10] | map({path, size})'

# Fifty largest files on D:, as CSV
fastdir-cli top D:\ --limit 50 --format csv -o big-files.csv

# A self-contained HTML report of D:\Projects to share
fastdir-cli scan D:\Projects --format html -o projects-report.html

# Duplicate videos over 100 MB under D:, largest waste first
fastdir-cli duplicates D:\ --min-size 100MB --ext .mp4 --pretty

# What grew on D: since Monday's saved scan (saved.json)?
fastdir-cli diff saved.json D:\ --min-change 1GB

# Save a whole drive as a compact binary scan (loads faster than JSON)
fastdir-cli scan D:\ --format bin -o D.fdscan

# Stream a whole drive one entry per line while it scans: folders over 10 GB
fastdir-cli scan D:\ --format ndjson --no-files |
  jq -c 'select(.record == "entry" and .size > 10e9) | {path, size}'

# ISO files over 1 GB that were not touched this year
fastdir-cli top D:\ --ext .iso --min-size 1GB --older-than 1y

# Nightly snapshot of D: (folders only), keeping 60 days
fastdir-cli snapshot D:\ --no-files --max-age 60d --quiet

# How did D:\Projects grow over those snapshots?
fastdir-cli history D:\Projects --format csv
```

`snapshot` scans `<path>`, saves the result in the snapshot folder (see
[Scan history](guide.md#scan-history-and-growth-over-time)) and prints a small
`fastdir.snapshot` summary. Without `--keep`, `--max-age` or `--config` it
removes nothing; with `--config` it uses the `[snapshots]` folder and
retention of `config.toml` (flags still win). `history` reads the snapshots
only and never scans.

`diff` takes a saved scan (JSON or binary `.fdscan`) as `<old>` and either
another saved scan or a folder to scan now as `<new>`. It uses the same
matcher as the GUI: entries
are paired by relative path, so the baseline can come from another machine.
A new or removed folder is one row with its subtree total, and every other
row has its own sizes.

## Options

| Option | Commands | Description |
|---|---|---|
| `--format json\|csv\|ndjson\|bin\|html` | scan | Output format (default `json`; `ndjson` streams one entry per line while the scan runs, see [NDJSON streams](#ndjson-streams); `bin` writes the compact `.fdscan` scan; `html` writes one self-contained report with the summary, a treemap image, the largest files and a folder tree, honouring `--max-depth` and `--no-files` but not filters) |
| `--format json\|csv\|ndjson` | top | Output format (default `json`; `ndjson` writes one file per line) |
| `--format json\|csv` | duplicates, diff | Output format (default `json`; CSV uses the export dialog's columns) |
| `-o, --output <file\|->` | scan, top, duplicates, diff | Write to a file instead of stdout |
| `--pretty` | scan, top, duplicates, diff | Indent the JSON (ignored for `ndjson`) |
| `--max-depth <n>` | scan | List entries up to `<n>` levels below `<path>` (`0` = just the root). Sizes always count everything. |
| `--max-depth <n>` | diff | Only list changed entries up to `<n>` levels below the root (`0` = the root row) |
| `--no-files` | scan | List folders only |
| `--name <text\|glob>` | scan, top | Keep entries whose name contains `<text>`, or matches the glob when it contains `*`/`?` (case-insensitive) |
| `--min-size <size>` | scan, top | Keep entries at least this large (`500MB`, `1.5 GiB`) |
| `--ext <ext>` | scan, top | Keep only files with this extension; repeatable |
| `--newer-than <date\|age>` | scan, top | Keep entries modified on/after a date (`2026-01-01`) or within an age (`30d`, `6m`, `1y`) |
| `--older-than <date\|age>` | scan, top | Keep entries modified on/before a date, or older than an age |
| `-n, --limit <n>` | top | How many files (default 20) |
| `-n, --limit <n>` | diff | Cap the number of changed entries (largest \|change\| first) |
| `--min-change <size>` | diff | Hide changes smaller than `<size>` (e.g. `20GB`, `500MB`) |
| `--min-size <size>` | duplicates | Smallest file to hash (default 1 MB); accepts `500MB` or `1.5 GiB` |
| `--ext <ext>` | duplicates | Only files with this extension; repeatable |
| `-n, --limit <groups>` | duplicates | How many groups to report (default all); totals still count every group |
| `--threads <n>` | scan, top, duplicates, diff, snapshot | Scan threads, 1–64 (default automatic) |
| `--exclude <glob>` | scan, top, duplicates, diff, snapshot | Skip entries whose name matches; repeatable |
| `--follow-junctions` | scan, top, duplicates, diff, snapshot | Descend into junctions / symlinked folders |
| `--cross-volumes` | scan, top, duplicates, diff, snapshot | With `--follow-junctions`, also enter other volumes |
| `--skip-hidden` (`--skip-system`) | scan, top, duplicates, diff, snapshot | Skip hidden and system entries |
| `--skip-windows` | scan, top, duplicates, diff, snapshot | Skip the Windows folder (`%SystemRoot%`, usually `C:\Windows`) for a much faster system-drive scan; its bytes count as `<Unknown>` |
| `--mft` | scan, top, duplicates, diff, snapshot | Read the NTFS Master File Table directly (much faster on large volumes). On by default. Needs administrator rights; otherwise a normal scan runs and the summary on stderr says so |
| `--no-mft` | scan, top, duplicates, diff, snapshot | Always walk the folders instead of reading the MFT (overrides the config file) |
| `--streams` | scan, top, duplicates, diff, snapshot | Measure NTFS alternate data streams and show them in each folder as `<Alternate streams>`. Free with `--mft`; the normal scan opens every file, so it is slower. Off by default |
| `--owners` | scan, top, diff, snapshot | Record the owning account of every entry (Owner field, per-user totals) |
| `-q, --quiet` | scan, top, duplicates, diff, snapshot | Nothing on stderr except errors |
| `--dir <folder>` | snapshot, history | Snapshot folder (default `%APPDATA%\FastDir\snapshots`, or `[snapshots] dir` with `--config`) |
| `--keep <n>` | snapshot | Keep at most `<n>` snapshots of this root (`0` = no limit); the newest is always kept |
| `--max-age <age>` | snapshot | Remove snapshots older than `90d`, `6m`, `1y`, … (`0` = no limit) |
| `--max-depth <n>` / `--no-files` | snapshot | Store a smaller snapshot: entries up to `<n>` levels / folders only (sizes still count everything) |
| `--format json\|csv`, `-o`, `--pretty` | history | Output format and destination, as for `scan` |
| `--config[=<file>]` | scan, top, duplicates, diff, snapshot, history, mcp | Use the `[scan]` section of `config.toml` (the default file, or `<file>`); `snapshot` and `history` also read `[snapshots]` |

`scan` filters work like the GUI's filtered tree: matching entries and the
ancestors needed to reach them are kept, while every folder's totals still
count everything below it. `top` filters choose which files are ranked. Ages
use `d` (days), `w` (weeks), `m` (30 days) and `y` (365 days); dates are local
and include the whole day.

Scan options apply to `diff` only when `<new>` is a folder; comparing two
saved scans does not scan anything.

## Using the app's scan settings

By default the command line uses these
flags only and never reads `config.toml`, which keeps scripts reproducible.
Add `--config` to opt in: the `[scan]` section of
`%APPDATA%\FastDir\config.toml` (or `--config=<file>`; a bare `--config
<file>` also works when the file ends in `.toml`) becomes the base for the
scan. It covers excluded names, hidden/system skipping, Windows-folder
skipping (`skip_windows_dir`), MFT scanning (`use_mft`), alternate stream
counting (`count_streams`), junction following,
cross-volume and thread
count. Explicit flags win over it: `--threads`
replaces the configured count, `--exclude` adds to the configured exclusions,
and switches such as `--follow-junctions` turn things on. A missing or
invalid file is an error (exit code 2), never a silent fallback.
`fastdir-cli config [<file>]` prints the options the file gives, as JSON, for
debugging. Without `--config`, nothing changes.

## Output streams

The result goes to stdout. stderr gets a live progress
line (only when it is a terminal) and a one-line summary, unless `--quiet`.
**Ctrl+C** stops the scan cleanly; nothing is written to stdout (with
`--format ndjson`, the lines written so far stay, without an `end` line). A second
Ctrl+C ends the process at once.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Error while scanning or writing the output |
| 2 | Invalid arguments |
| 3 | Path not found or not a directory |
| 4 | Permission denied |
| 130 | Cancelled with Ctrl+C |

## JSON schema

Each document has a `schema` name and a `version` (currently `1`). Within a
version, fields may be added but are never renamed or removed. Sizes are
bytes, and timestamps are ISO 8601 UTC (`null` when unknown).

`fastdir-cli scan --format bin` does not write JSON: it writes a separate compact
binary document (a `.fdscan` file, magic `FDSCAN`, format version `2`;
version `1` files still load). It
carries the same facts as the JSON tree, keeps hard-link markers, and loads
much faster for very large scans. It is read back by `diff`, the GUI's *Open
scan…* / *Compare with…* and MCP `compare_scans`; use JSON when another
program has to read the document. The binary format is independent of the
`fastdir.scan` schema and its version number only moves on incompatible
changes.

`fastdir-cli scan` (`schema: "fastdir.scan"`):

```jsonc
{
  "schema": "fastdir.scan", "version": 1, "fastdir_version": "0.2.0",
  "root": "C:\\Users",               // absolute path that was scanned
  "scanned_at": "2026-11-03T12:00:00Z",
  "elapsed_ms": 1234,
  "errors": 2,                        // folders that could not be read
  "unreadable": [                     // their paths (contents missing from the totals)
    "C:\\Users\\Default\\Application Data", "C:\\Users\\other"
  ],
  "tree": {                           // an entry, see below
    "name": "C:\\Users", "path": "C:\\Users", "type": "dir",
    "size": 123456789,                // logical size
    "disk_size": 130000000,           // allocated on disk
    "items": 4567, "files": 4000, "folders": 567,
    "modified": "2026-11-02T18:30:00Z",
    "error": false,                   // this folder could not be read
    "hard_link": false,               // extra hard link, bytes counted elsewhere
    "cloud": false,                   // online-only cloud placeholder (OneDrive Files On-Demand)
    "owner": "DOMAIN\\user",          // only with --owners; omitted otherwise
    "truncated": false,               // dirs only: children cut off by --max-depth
    "children": [ /* entries, largest first; dirs only */ ]
  }
}
```

`type` is `dir` or `file`. Automatic items use their own type: `free_space`,
`unknown` and `streams` (the `<Alternate streams>` item of a folder). Files
have the same fields without `truncated` and
`children` (`files` is `1` and `items` is `1` for a file).

`fastdir-cli top` (`schema: "fastdir.top"`) has the same `schema`, `version`,
`fastdir_version`, `root`, `scanned_at`, `elapsed_ms` and `errors` fields,
plus `limit`, `total` (`size`, `disk_size`, `files`, `folders` of the whole
scan) and `files`: a list of `{ name, path, extension, size, disk_size,
modified, owner? }`, largest first. Hard links are listed once. `owner` is
only present with `--owners`; CSV gains an `owner` column in the same case.
With filter options, `files` contains only matching files while `total` still
describes the whole scan.

## NDJSON streams

`--format ndjson` (also `jsonl`) writes newline-delimited JSON: one compact
JSON object per line, each with a `record` field saying what it is. A stream
is one `start` line, the data lines, then one `end` line. A stream without an
`end` line was cut short (Ctrl+C, exit code 130, or a write error). The
NDJSON streams have their own schema names and versions; the `fastdir.scan`
and `fastdir.top` documents above are unchanged.

`fastdir-cli scan --format ndjson` (`schema: "fastdir.scan.ndjson"`) writes each
entry **while the scan runs**, as soon as it is final, so a script can start
on the first folders long before a drive scan ends and never has to load one
huge document. While entries keep arriving, the output is flushed about
every 100 ms. Closing the pipe
(`... | head`) stops the scan.

```jsonc
{"record": "start", "schema": "fastdir.scan.ndjson", "version": 1, "fastdir_version": "0.5.0",
 "root": "C:\Users", "scanned_at": "2026-11-03T12:00:00Z"}
{"record": "entry", "name": "notes.txt", "path": "C:\Users\me\notes.txt", "type": "file",
 "depth": 2, "size": 1200, "disk_size": 4096, "items": 1, "files": 1, "folders": 0,
 "modified": "2026-11-02T18:30:00Z", "error": false, "hard_link": false, "cloud": false,
 "extension": ".txt"}                // files only; null when the name has none
{"record": "entry", "name": "me", "path": "C:\Users\me", "type": "dir", "depth": 1, ...}
{"record": "entry", "name": "C:\Users", "path": "C:\Users", "type": "dir", "depth": 0, ...}
{"record": "end", "elapsed_ms": 1234, "errors": 2,
 "unreadable": ["C:\Users\other"],  // as in fastdir.scan
 "entries": 4567,                    // entry lines written
 "total": {"size": 123456789, "disk_size": 130000000, "items": 4567, "files": 4000, "folders": 567}}
```

(Shown wrapped here; each record is one line.) An `entry` has the fields of a
`fastdir.scan` entry (including `owner` with `--owners`) without `children`
and `truncated`, plus `depth` (levels below `root`, which is `0`) and, for
files, `extension`. Its `path` is always complete, so a line can be used on
its own.

- **Order.** Entries come in the order the scan finishes them, which varies
  between runs because folders are scanned in parallel. A folder's line comes
  after every line below it (its totals are only known then), so the root is
  always the last entry.
- **Repeated folders.** On Windows, when an unreadable `WindowsApps` folder is
  recovered package by package (see the summary line), its packages are
  written after the scan and `WindowsApps` and each folder above it are
  written again with their larger totals. Keep the last line for a path.
- **Options.** `--max-depth` and `--no-files` decide which entries are
  written. Filters (`--name`, `--min-size`, `--ext`, `--newer-than`,
  `--older-than`) write only the matching entries, without the ancestors the
  JSON tree keeps (each line carries its full path instead).
- With `--mft` the tree is read in one go, so the entries are written right
  after it is read rather than during the scan.

`fastdir-cli top --format ndjson` (`schema: "fastdir.top.ndjson"`) ranks after
the scan, then writes a `start` line (as above), one `file` line per file
(largest first, with the fields of a `fastdir.top` file), and an `end` line
with `elapsed_ms`, `errors`, `limit`, `count` (files written) and `total`.

## Comparison output

`fastdir-cli diff` (`schema: "fastdir.diff"`):

```jsonc
{
  "schema": "fastdir.diff", "version": 1, "fastdir_version": "0.2.0",
  "old": { "root": "C:\\Users", "scanned_at": "2026-11-01T09:00:00Z" },
  "new": { "root": "C:\\Users", "scanned_at": "2026-11-03T09:00:00Z" },
  "total": {
    "old_size": 123456789,           // scanned bytes (drive pseudo-items excluded)
    "new_size": 234567890,
    "delta": 111111101,              // new_size - old_size
    "added": 50000000,               // bytes in top-level added entries
    "removed": 3000000,              // bytes in top-level removed entries
    "added_items": 120, "removed_items": 8,
    "free_delta": -111111101         // free-space change, or null
  },
  "min_change": 0,                   // options echo, for scripts
  "limit": null,
  "entries": [                       // largest |delta| first, then by path
    {
      "path": "C:\\Users", "type": "dir", "status": "changed",
      "old_size": 123456789, "new_size": 234567890, "delta": 111111101,
      "old_disk_size": 130000000, "new_disk_size": 240000000
    }
  ]
}
```

`status` is `added`, `removed` or `changed` (grown and shrunk are both
`changed`; read the sign of `delta`). `type` is `dir` or `file`. The root row
is always included; its `delta` equals `total.delta`. An added or removed
folder is one row with its subtree totals. Removed rows use the baseline's
`root`. CSV uses the header
`path,type,status,old_size,new_size,delta,old_disk_size,new_disk_size`.

## Duplicates output

`fastdir-cli duplicates` (`schema: "fastdir.duplicates"`) has the same scan
metadata (`schema`, `version`, `fastdir_version`, `root`, `scanned_at`,
`elapsed_ms`, `errors`) plus the filters that were applied and the groups:

```jsonc
{
  "schema": "fastdir.duplicates", "version": 1, "fastdir_version": "0.2.0",
  "root": "D:\\Media",
  "scanned_at": "2026-11-03T12:00:00Z", "elapsed_ms": 840,
  "errors": 0,
  "min_size": 1048576,               // the --min-size that was used
  "extensions": [".mp4"],            // empty when --ext was not given
  "limit": null,                     // --limit, or null for every group
  "candidates": 812,                 // files that passed the filters
  "total_groups": 12,                // every group found, before --limit
  "total_wasted": 3221225472,        // reclaimable bytes over every group
  "hashed_bytes": 4831838208,        // read while hashing (samples included)
  "hash_errors": 0,                  // files that could not be read
  "groups": [                        // largest waste first
    {
      "size": 536870912,             // bytes of one copy
      "hash": "5f2d…",               // BLAKE3 of the whole file (64 hex chars)
      "wasted": 536870912,           // size × (files - 1)
      "files": [
        { "path": "D:\\Media\\a.mp4", "modified": "2026-10-01T09:30:00Z" },
        { "path": "D:\\Backup\\a.mp4", "modified": "2026-09-02T18:12:00Z" }
      ]
    }
  ]
}
```

Files are grouped by size, then the first and last 64 KB are hashed, and only
the files that still match get a full BLAKE3 hash. Zero-byte files are
skipped, and extra hard links to an already-counted file are not duplicates.

With `--format csv`, `duplicates` writes one row per file:

```csv
group,wasted,path,size,hash,modified_iso
1,536870912,D:\Media\a.mp4,536870912,5f2d…,2026-10-01T09:30:00Z
1,536870912,D:\Backup\a.mp4,536870912,5f2d…,2026-09-02T18:12:00Z
```

`group` is 1-based; rows of the same group share `wasted` (the group's
reclaimable bytes) and `hash`.

## Snapshot output

`fastdir-cli snapshot` (`schema: "fastdir.snapshot"`) reports the saved file:

```jsonc
{
  "schema": "fastdir.snapshot", "version": 1, "fastdir_version": "0.5.0",
  "root": "D:\\", "scanned_at": "2026-11-10T03:00:00Z",
  "elapsed_ms": 15400, "errors": 3,
  "file": "C:\\Users\\me\\AppData\\Roaming\\FastDir\\snapshots\\D-…\\20261110T030000Z.json",
  "snapshots_dir": "C:\\Users\\me\\AppData\\Roaming\\FastDir\\snapshots",
  "size": 512000000000, "disk_size": 515000000000,
  "files": 2700000, "folders": 310000,
  "snapshots": 30,                   // snapshots of this root after retention
  "pruned": ["…\\20261010T030000Z.json"]   // files removed by retention
}
```

## History output

`fastdir-cli history` (`schema: "fastdir.history"`) lists `<path>` in every
snapshot that contains it, oldest first:

```jsonc
{
  "schema": "fastdir.history", "version": 1, "fastdir_version": "0.5.0",
  "path": "D:\\Projects", "snapshots_dir": "…",
  "change": 2147483648,              // last size - first size, or null
  "points": [
    {
      "scanned_at": "2026-11-09T03:00:00Z", "file": "…", "root": "D:\\",
      "found": true,                 // false when <path> was not in that snapshot
      "size": 10737418240, "disk_size": 10800000000,
      "files": 52000, "folders": 4100,
      "delta": null                  // change since the previous point that had it
    }
  ]
}
```

CSV uses the header
`scanned_at,size,disk_size,files,folders,delta,root,file`.

## MCP server

`fastdir-cli mcp` runs a [Model Context Protocol](https://modelcontextprotocol.io)
server over stdio, so agents such as Claude Code can query disk usage. Scans
stay in memory (the four most recent folders), so follow-up questions do not
rescan. A tool given a folder outside every cached scan scans it first.

| Tool | Description |
|---|---|
| `scan_path` | Scan (or rescan) a folder or drive; returns its totals and largest entries |
| `get_children` | Entries directly inside a folder, largest first |
| `largest_files` | Largest files anywhere under a folder, optionally filtered by name, minimum size, extension or modified date |
| `search` | Find entries by name substring or glob, minimum size, extension, modified date or type |
| `path_info` | One entry's sizes and counts, and its share of its parent and of the scan |
| `find_duplicates` | Groups of identical files under a folder and the space they waste; reuses the cached scan |
| `compare_scans` | What changed since a cached scan or a saved scan (JSON or `.fdscan`), as `fastdir.diff` |
| `export_scan` | Write a folder to a JSON (`fastdir.scan`), CSV or binary `.fdscan` file, or a standalone HTML report (`format: "html"`) |

`largest_files` and `search` take the same optional filter fields as the
command line: `query` (or `name`), `min_size`, `extension` (a string or a
list), `newer_than` and `older_than` (`2026-01-01` or an age such as `30d`).

`compare_scans` takes `old` (a scan root cached in this session, or a saved
scan file, JSON or `.fdscan`) and `new` (a folder scanned now, or a saved scan
file), plus optional `min_change`, `max_depth` and `limit`. It returns the same
`fastdir.diff` document as the CLI command.

Only read-only tools are offered by default. Start the server with
`--allow-destructive` to also offer `recycle_path` and `delete_path`
(permanent; the tool requires `confirm: true`).

Register it with Claude Code:

```sh
# Per-user install path; all-users installs live in C:\Program Files\FastDir
claude mcp add fastdir -- "%LOCALAPPDATA%\Programs\FastDir\fastdir-cli.exe" mcp
```

Or in any client's JSON configuration:

```json
{ "mcpServers": { "fastdir": { "command": "fastdir-cli", "args": ["mcp"] } } }
```

Add `--config` (or `--config=<file>`) to `mcp` to apply the `[scan]` section of
`config.toml` to every scan the server runs, so the agent sees the same scan
as the app. Per-call `scan_path` arguments add to or override it. Without
`--config` the file is ignored.
