#!/usr/bin/env bash
# Fetches AccessKit, the library FastDir talks to screen readers through. It is
# loaded at run time from beside the program (or ../lib/fastdir on Linux);
# without it everything works except screen readers.
#
#   packaging/accesskit.sh <windows|linux|macos> [out-dir]
#
#   out-dir  where the library and its license go (default: target/accesskit)
#
# Radish is written for exactly this version of its C interface.
set -euo pipefail

version=0.24.0
sha256=648da01c966ad94aef91d15b3af3ffb1f988c137368608b441e3ca4e949cc186

platform=${1:?usage: accesskit.sh <windows|linux|macos> [out-dir]}
out_dir=${2:-target/accesskit}
case "$platform" in
    # The MinGW build needs no Visual C++ runtime, just like FastDir.
    windows) inside=windows/x86_64/mingw/shared/accesskit.dll file=accesskit-$version.dll ;;
    linux) inside=linux/x86_64/shared/libaccesskit.so file=libaccesskit-$version.so ;;
    macos) inside=macos/arm64/shared/libaccesskit.dylib file=libaccesskit-$version.dylib ;;
    *) echo "unknown platform: $platform" >&2; exit 1 ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
name=accesskit-c-$version
curl -fsSLo "$work/$name.zip" \
    "https://github.com/AccessKit/accesskit-c/releases/download/$version/$name.zip"
if command -v sha256sum > /dev/null; then
    sum=$(sha256sum < "$work/$name.zip")
else
    sum=$(shasum -a 256 < "$work/$name.zip")
fi
if [ "${sum%% *}" != "$sha256" ]; then
    echo "$name.zip has an unexpected checksum: ${sum%% *}" >&2
    exit 1
fi

if command -v unzip > /dev/null; then
    unzip -qj "$work/$name.zip" "$name/lib/$inside" "$name/LICENSE-MIT" -d "$work/files"
else
    # Windows runners have no unzip, but the tar that comes with Windows reads zip files.
    mkdir "$work/files"
    "$(cygpath "$SYSTEMROOT")/System32/tar.exe" -xf "$(cygpath -w "$work/$name.zip")" \
        -C "$(cygpath -w "$work/files")" --strip-components 1 "$name/lib/$inside" "$name/LICENSE-MIT"
    mv "$work/files/lib/$inside" "$work/files/"
fi
mkdir -p "$out_dir"
mv "$work/files/$(basename "$inside")" "$out_dir/$file"
mv "$work/files/LICENSE-MIT" "$out_dir/accesskit-LICENSE.txt"
# Debug information makes up most of the Windows and Linux builds.
if [ "$platform" != macos ] && command -v strip > /dev/null; then
    strip --strip-unneeded "$out_dir/$file"
fi
ls -l "$out_dir"
