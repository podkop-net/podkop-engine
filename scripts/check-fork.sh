#!/bin/sh
# The fork must be the upstream tag plus our patches and nothing else: for each line with
# SB_<line>_FORK_COMMIT in versions.env, apply patches/v<line> to v<SB_<line>_VERSION> in a
# scratch index and compare the resulting tree with the tree of the fork commit.
#   scripts/check-fork.sh [-C <sing-box clone>] [lines...]
# Without -C a temporary bare repository fetches only the tag (SagerNet/sing-box) and the fork
# commit (podkop-net/sing-box), both with depth 1. With -C the clone must already have both.
# A line without SB_<line>_FORK_COMMIT is reported and skipped.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
UPSTREAM=${UPSTREAM:-https://github.com/SagerNet/sing-box.git}
FORK=${FORK:-https://github.com/podkop-net/sing-box.git}
repo=
if [ "${1:-}" = -C ]; then repo=$(cd "$2" && pwd); shift 2; fi
. "$here/versions.env"
[ $# -gt 0 ] || set -- $LINES

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [ -z "$repo" ]; then
  repo=$tmp/sb.git
  git init -q --bare "$repo"
  fetch=1
else
  fetch=
fi
# no automatic maintenance: a fetch starts it in the background, and it may rewrite the shallow file
# while the next fetch reads it ("shallow file has changed since we read it", the fork check of r25)
G() { git -C "$repo" -c maintenance.auto=false -c gc.auto=0 "$@"; }

status=0
for LINE in "$@"; do
  key=$(echo "$LINE" | tr . _)
  v=; fc=; eval "v=\${SB_${key}_VERSION:-}; fc=\${SB_${key}_FORK_COMMIT:-}"
  dir=$here/patches/v$LINE
  if [ -z "$v" ] || [ ! -d "$dir" ]; then echo "$LINE: unknown line" >&2; status=1; continue; fi
  if [ -z "$fc" ]; then echo "$LINE: no SB_${key}_FORK_COMMIT, skipped"; continue; fi
  if [ -n "$fetch" ]; then
    G fetch -q --depth 1 "$UPSTREAM" "refs/tags/v$v:refs/tags/v$v"
    G fetch -q --depth 1 "$FORK" "$fc"
  fi
  idx=$tmp/index-$key
  GIT_INDEX_FILE=$idx G read-tree "v$v^{tree}"
  n=0
  for p in "$dir"/*.patch; do
    # --cached: the index only, no work tree; no fuzz, so a patch that needs it fails here
    if ! GIT_INDEX_FILE=$idx G apply --cached "$p"; then
      echo "$LINE: $(basename "$p") does not apply to v$v" >&2; status=1; continue 2
    fi
    n=$((n + 1))
  done
  got=$(GIT_INDEX_FILE=$idx G write-tree)
  want=$(G rev-parse "$fc^{tree}")
  if [ "$got" = "$want" ]; then
    echo "$LINE: v$v + $n patches == fork $fc (tree $got)"
    # a copy of a module (replace A => B <base>-pdk.N) must be based on the version of A the fork
    # requires: else a later bump of A (a security release) builds and still links the old copy.
    # A pseudo-version of A names no release to compare the name of the copy with: there versions.env
    # says what the copy was made for (COPY_BASES).
    G show "$fc:go.mod" > "$tmp/go.mod-$key"
    if ! awk -v line="$LINE" -v bases="$(echo "${COPY_BASES:-}" | tr '\n' ' ')" '
      BEGIN { for (i = split(bases, list, " "); i > 0; i--) { at = index(list[i], "="); made[substr(list[i], 1, at - 1)] = substr(list[i], at + 1) } }
      $1 == "require" && $2 == "(" { inreq = 1; next }
      inreq && $1 == ")" { inreq = 0; next }
      inreq && NF >= 2 { req[$1] = $2; next }
      $1 == "require" && NF >= 3 { req[$2] = $3; next }
      $1 == "replace" && $3 == "=>" && $5 ~ /-pdk\.[0-9]+$/ { rep[$2] = $4 " " $5 }
      END {
        bad = 0
        for (a in rep) {
          split(rep[a], r, " "); base = r[2]; sub(/-pdk\.[0-9]+$/, "", base)
          if (!(a in req)) { printf "%s: %s is replaced but not required\n", line, a; bad = 1; continue }
          if (req[a] ~ /[0-9]{14}-[0-9a-f]{12}$/) {
            copy = r[1] "@" r[2]
            if (!(copy in made)) { printf "%s: %s %s is a pseudo-version, and COPY_BASES in versions.env does not say what its copy %s was made for\n", line, a, req[a], rep[a]; bad = 1; continue }
            base = made[copy]
          }
          if (req[a] != base) { printf "%s: %s %s is required, but its copy %s is based on %s\n", line, a, req[a], rep[a], base; bad = 1; continue }
          printf "%s: %s %s => %s\n", line, a, req[a], rep[a]
        }
        exit bad
      }' "$tmp/go.mod-$key" >&2; then
      echo "$LINE: a copy in the fork's go.mod is not based on the version the fork requires" >&2; status=1
    fi
    # the notices of cronet in podkop-engine-full are of one version of its library
    cronet=$(sed -n 's|^[[:space:]]*github.com/sagernet/cronet-go/lib/linux_amd64_musl \([^ ]*\).*|\1|p' "$tmp/go.mod-$key")
    if [ -n "$cronet" ] && ! grep -qF " $cronet," "$here/openwrt/podkop-engine/files/LICENSE.cronet"; then
      echo "$LINE: LICENSE.cronet is not of cronet-go/lib $cronet, which the fork requires: scripts/cronet-license.py" >&2; status=1
    fi
    # the end-to-end tests are a module of their own, and Go reads the replaces of the main module alone:
    # test/go.mod has to name the same copies, or the tests build other code (from r35 on it names them)
    copies() { sed -n 's/^replace \(.*=> .*-pdk\.[0-9]*\)$/\1/p' | sort; }
    copies < "$tmp/go.mod-$key" > "$tmp/copies-$key"
    G show "$fc:test/go.mod" | copies > "$tmp/copies-test-$key"
    if [ ! -s "$tmp/copies-test-$key" ]; then
      echo "$LINE: test/go.mod names no copies" >&2
    elif ! diff "$tmp/copies-$key" "$tmp/copies-test-$key" >&2; then
      echo "$LINE: test/go.mod does not name the copies of the fork's go.mod (< go.mod, > test/go.mod)" >&2; status=1
    fi
  else
    echo "$LINE: MISMATCH v$v + $n patches gives tree $got, fork $fc has $want" >&2
    if [ -z "$fetch" ]; then G diff --stat "$got" "$want" >&2; fi
    status=1
  fi
done
exit $status
