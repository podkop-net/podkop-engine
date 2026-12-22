#!/bin/sh
# The patches of a line from the fork's branch, one file a commit, named by the number each commit carries in its
# trailer "Pdk-Patch: NNNN" (a number is a name: it does not follow from the place in the series).
#   scripts/export-patches.sh <sing-box clone> <ref> [line]
# <ref> is the head of the series on top of v<SB_<line>_VERSION>. Stops, and changes nothing, on a commit without the
# trailer or with several, on a number met twice, out of order or retired (the table of docs/PATCHES.md), and on an
# author or committer other than the fork's identity. Then replaces patches/v<line>/*.patch.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 2 ] || { sed -n '2,8p' "$0" >&2; exit 64; }
repo=$(cd "$1" && pwd); ref=$2; LINE=${3:-1.14}
WHO=${WHO:-FiyeroT <me@fiyero.xyz>}
. "$here/versions.env"
eval "v=\$SB_$(echo "$LINE" | tr . _)_VERSION"
retired=$(sed -n '/^## Retired numbers/,/^## /s/^| \([0-9][0-9][0-9][0-9]\) |.*/\1/p' "$here/docs/PATCHES.md" | tr '\n' ' ')

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
last=0000; n=0
for c in $(git -C "$repo" rev-list --reverse "v$v..$ref"); do
  what="$(git -C "$repo" log -1 --format='%h %s' "$c")"
  who=$(git -C "$repo" log -1 --format='%an <%ae>|%cn <%ce>' "$c")
  [ "$who" = "$WHO|$WHO" ] || { echo "STOP: $what: by $who" >&2; exit 1; }
  number=$(git -C "$repo" log -1 --format='%(trailers:key=Pdk-Patch,valueonly)' "$c" | sed '/^$/d')
  case $number in
    [0-9][0-9][0-9][0-9]) ;;
    '') echo "STOP: $what: no trailer Pdk-Patch" >&2; exit 1 ;;
    *) echo "STOP: $what: Pdk-Patch: $(echo "$number" | tr '\n' ' ')" >&2; exit 1 ;;
  esac
  case " $retired" in *" $number "*) echo "STOP: $what: the number $number is retired" >&2; exit 1 ;; esac
  # the leading 1 keeps the shell from reading 0408 as octal
  [ "1$number" -gt "1$last" ] || { echo "STOP: $what: $number after $last" >&2; exit 1; }
  # --no-renames: quilt reads no renames of git; --zero-commit: the hash of a commit changes with every one before it, and
  # each file would change with it
  git -C "$repo" format-patch -q --no-renames --zero-commit -1 --start-number 1 -o "$out/one" "$c"
  f=$(ls "$out/one")
  mv "$out/one/$f" "$out/$number-${f#*-}"
  last=$number; n=$((n + 1))
done
[ "$n" -gt 0 ] || { echo "STOP: no commit in v$v..$ref" >&2; exit 1; }
rmdir "$out/one"
mkdir -p "$here/patches/v$LINE"
rm -f "$here/patches/v$LINE"/*.patch
mv "$out"/*.patch "$here/patches/v$LINE/"
echo "$LINE: $n patches of $(git -C "$repo" rev-parse "$ref") in patches/v$LINE"
