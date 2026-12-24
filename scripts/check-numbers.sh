#!/bin/sh
# The patch numbers the docs name (docs/PATCHES.md, "Retired numbers"): a number is a file of patches/, or it went out and
# the table says where to. Only the changelogs, which tell the past, and that table may name a retired one.
#   scripts/check-numbers.sh
# Also: PATCHES.md links every patch of 1.14 and no file that is not there; no retired number is a file again; the pages
# name as many patches as there are files.
set -eu
cd "$(dirname "$0")/.."
# the numbers of the series of r25 to r34, and no other four digits that begin with 0; a new number is from 1001 on, which
# a text cannot tell from any other figure: those are checked by the links alone
number='\b0(00[12]|10[12]|2(0[1-9]|1[0-5])|3(0[1-9]|1[0-7])|4(0[1-9]|1[0-9]|2[0-4])|50[1-6]|60[1-3]|70[12]|80[12]|9(0[1-9]|1[0-9]|2[01]))\b'
files=$(for f in patches/v1.14/*.patch; do basename "$f" | cut -c1-4; done | sort)
page=docs/PATCHES.md
table() { sed -n '/^## Retired numbers/,/^## /p' $page; }
retired=$(table | sed -n 's/^| \([0-9]\{4\}\) |.*/\1/p')
[ -n "$files" ] && [ -n "$retired" ] || { echo "no patches or no table of retired numbers" >&2; exit 1; }
status=0
bad() { echo "$1" >&2; status=1; }
has() { case " $(echo $1) " in *" $2 "*) return 0 ;; esac; return 1; }

for n in $(printf '%s\n' "$files" | uniq -d); do bad "$n: two files"; done
for n in $retired; do has "$files" "$n" && bad "$n is retired, and a file of patches/v1.14"; done
for n in $(table | sed -n 's/^| [0-9]\{4\} |.*| \([^|]*\) |$/\1/p' | grep -oE '\b[0-9]{4}\b' | sort -u); do
  has "$files" "$n" || bad "$page: a retired number went into $n, which is no file"
done
for f in README.md README.ru.md CHANGELOG.md CHANGELOG.ru.md docs/*.md; do
  case $f in
    CHANGELOG*) known="$files $retired" ;;
    *) known=$files ;;
  esac
  # the text, with the numbers of its lines; the table of retired numbers and the names of files are left out
  for hit in $(sed '/^## Retired numbers/,$s/.*//; s/([^)]*\.patch)//g' "$f" | grep -noP "$number" | sort -u); do
    has "$known" "${hit#*:}" || bad "$f:${hit%%:*}: ${hit#*:} is no patch of patches/v1.14"
  done
done
for link in $(grep -oE '\.\./patches/v[0-9.]+/[^)]*\.patch' $page | sort -u); do
  [ -f "docs/$link" ] || bad "$page: no file $link"
done
for n in $files; do grep -q "(\.\./patches/v1\.14/$n-" $page || bad "$page: no entry links the patch $n"; done
# how many they are, in each place that says it: the page | a basic regular expression, the number in its group
count=$(echo $files | wc -w)
while IFS='|' read -r f text; do
  said=$(sed -n "s@^.*$text.*\$@\1@p" "$f")
  [ -n "$said" ] || { bad "$f: no \"$text\", which names the number of patches"; continue; }
  [ "$said" = "$count" ] || bad "$f: $(echo $said) patches, but patches/v1.14 has $count"
done << 'EOF'
README.md|(sing-box 1\.14\.[0-9]*, \([0-9]*\) patches)
README.ru.md|(sing-box 1\.14\.[0-9]*, \([0-9]*\) патч[^)]*)
docs/PATCHES.md|plus the \([0-9]*\) patches of `patches/v1\.14`
docs/PATCHES.md|## 1\.14\.[0-9]* — \([0-9]*\) patches
EOF
[ $status = 0 ] && echo "$(echo $files | wc -w) patches, $(echo $retired | wc -w) retired numbers; every number in the docs is known"
exit $status
