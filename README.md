<p align="center">
  <img src="assets/logo.svg" width="96" height="96" alt="">
</p>

<h1 align="center">FastDir</h1>

<p align="center">
  Disk usage analyzer for Windows, Linux, and macOS<br>
  <a href="https://github.com/enekocm7/fastdir/releases/latest"><strong>Download FastDir</strong></a> ·
  <a href="docs/guide.md">Desktop guide</a> ·
  <a href="docs/cli.md">CLI reference</a>
</p>

FastDir scans drives and folders in parallel. Explore a treemap or sunburst
chart to find large files, compare scans to see what grew, and review
duplicate files before you remove them.

![FastDir showing the Studio folder by size, a breakdown by file extension, and a color-coded treemap](assets/fastdir-screenshot.png)

*Example scan using synthetic data. Each block represents a file, sized by its storage use and colored by extension.*

## Install

Choose a package from the [latest release](https://github.com/enekocm7/fastdir/releases/latest).
Each includes the desktop app and `fastdir-cli`.

| Platform | Download |
| --- | --- |
| Windows x64 | Run the `.exe` installer or extract the portable `.zip`. |
| Linux x64 | Install the `.deb` or `.rpm`, or run the AppImage. See [Linux installation](docs/guide.md#linux-installation) for requirements and other options. |
| macOS on Apple silicon | Open the `.dmg` or extract the `.tar.gz` archive. |

## Explore disk usage

1. **Scan a drive or folder.** Choose a drive on the home screen or press `Ctrl+O` to select a folder.
2. **Find what takes up space.** Click a block in the treemap to locate it in the directory tree. Check **Size on disk** to see how much storage it uses.
3. **Review cleanup options.** Open **Duplicates** to compare identical files or **Cleanup** to inspect caches, temporary files, and old downloads.

On Windows, running as administrator lets FastDir read the NTFS Master File
Table directly for faster scans. Standard scans work without elevation.

## Command line

Open PowerShell in the FastDir folder. The first command lists the 10 largest
files in your home folder. The second saves an offline HTML report there.

```powershell
.\fastdir-cli.exe top "$HOME" --limit 10 --format csv
.\fastdir-cli.exe scan "$HOME" --format html -o "$HOME\fastdir-report.html"
```

The [CLI reference](docs/cli.md) covers filters, snapshots, CSV and NDJSON exports,
the [JSON schema](docs/cli.md#json-schema), and [MCP server setup](docs/cli.md#mcp-server).

## Development

[FastDir](https://github.com/enekocm7/fastdir) is written in [Carrot](https://github.com/RicardoMilos7/carrot) with
Radish UI. The [build guide](docs/building.md) covers setup, tests, and benchmarks.

Licensed under [GPL-3.0-or-later](LICENSE).
