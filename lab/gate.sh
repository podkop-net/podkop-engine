#!/bin/sh
# Гейт выпуска: стенд REALITY на двух вариантах сайта-прикрытия и сверка с ожиданием.
#   lab/gate.sh [lab/bin]
# Ожидание для sing-box-podkop-engine-* и xray-клиента: PASS везде, кроме сервера
# xray ≤ 25.4.30 при dest с X25519MLKEM768 (REALITY без MLKEM; так же ведёт себя xray 26.9.9).
# Второй проход (с r28): клиенты sing-box-podkop-engine-* с finalmask s1 (ClientHello записями,
# двумя TCP-кусками, как лечит podkop «нет TLS»): ожидание то же — сервер REALITY разрезанный
# hello принимает.
# The third pass (since r31): the clients of r31 and later with utls.cipher_order chacha20_first,
# the fingerprint chrome as on a CPU without AES hardware (ChaCha20-Poly1305 first). The targets of
# the stand go by the order of the client and take ChaCha20-Poly1305, which the REALITY servers of
# Xray-core 25.4.30 and older refuse: a client of r31 to r34 is expected to FAIL there with either
# target, and to PASS from 25.5.16 on. A client of r35 and later goes on to the hello such a server
# takes, without the fingerprint fallback too (patch 1001): it FAILs only where the plain pass does.
# The fourth pass (since r34): the clients of r34 and later with chacha20_first and the
# fingerprint fallback on (SING_BOX_UTLS_FALLBACK=1), chrome and edge: what auto does with REALITY
# on a CPU without AES hardware while the fallback is on, as podkop turns it on. The walk of the
# fallback ends with the hello of the fingerprint without its key share and AES-GCM first, which
# every server takes: PASS is expected everywhere, with either target.
set -u
LAB=$(cd "$(dirname "$0")" && pwd)
BIN=$(cd "${1:-$LAB/bin}" && pwd)
FPS=${FINGERPRINTS:-"chrome firefox safari"}
clients=$(cd "$BIN" && ls sing-box-podkop-engine-* 2>/dev/null | tr '\n' ' ')
[ -n "$clients" ] || { echo "GATE: no sing-box-podkop-engine-* in $BIN"; exit 1; }
newest_xray=$(cd "$BIN" && ls xray-* | sed 's/^xray-//' | sort -V | tail -1)

docker build -q -t pe-lab -f "$LAB/Dockerfile" "$LAB" >/dev/null
docker build -q -t pe-lab-bookworm -f "$LAB/Dockerfile.bookworm" "$LAB" >/dev/null

# the clients of release $1 and later
since() { for c in $clients; do r=${c##*-r}; case $r in ''|*[!0-9]*) continue;; esac; [ "$r" -ge "$1" ] && printf '%s ' "$c"; done; }
# the clients that know utls.cipher_order: r31 and later
ordered=$(since 31)
# the clients whose fallback walks a ChaCha20-first REALITY hello to AES-GCM: r34 and later
walking=$(since 34)

bad=0; rows=0
for pass in plain s1 chacha walk; do
[ $pass = chacha ] && [ -z "$ordered" ] && continue
[ $pass = walk ] && [ -z "$walking" ] && continue
for img in pe-lab pe-lab-bookworm; do
  if [ $pass = plain ]; then
    echo "##### dest: $img"
    docker run --rm -v "$BIN:/lab/bin:ro" -e SINGBOX_BINS="$clients xrayc-$newest_xray" -e FINGERPRINTS="$FPS" "$img" > /tmp/gate-$img.txt
  elif [ $pass = chacha ]; then
    echo "##### dest: $img, cipher order chacha20_first"
    docker run --rm -v "$BIN:/lab/bin:ro" -e SINGBOX_BINS="$ordered" -e FINGERPRINTS="chrome" -e CIPHER_ORDER=chacha20_first "$img" > /tmp/gate-$img.txt
  elif [ $pass = walk ]; then
    echo "##### dest: $img, cipher order chacha20_first, fingerprint fallback"
    docker run --rm -v "$BIN:/lab/bin:ro" -e SINGBOX_BINS="$walking" -e FINGERPRINTS="chrome edge" -e CIPHER_ORDER=chacha20_first -e UTLS_FALLBACK=1 "$img" > /tmp/gate-$img.txt
  else
    echo "##### dest: $img, finalmask $pass"
    docker run --rm -v "$BIN:/lab/bin:ro" -e SINGBOX_BINS="$clients" -e FINGERPRINTS="$FPS" -e FINALMASK=$pass "$img" > /tmp/gate-$img.txt
  fi
  cat /tmp/gate-$img.txt
  while read -r xv client fp res _; do
    case $res in PASS|FAIL) ;; *) continue;; esac
    rows=$((rows+1)); expect=PASS
    rel=${client##*-r}; rel=${rel%%+*} # of <name>-r35+chacha20_first
    if [ $pass != walk ] && { [ "$img" = pe-lab ] || { [ $pass = chacha ] && [ "$rel" -lt 35 ]; }; }; then
      case $xv in 24.*|25.[0-4].*) expect=FAIL;; esac
    fi
    if [ "$res" != "$expect" ]; then
      echo "MISMATCH: dest=$img xray=$xv client=$client fp=$fp got=$res expected=$expect"; bad=$((bad+1))
    fi
  done < /tmp/gate-$img.txt
done
done
[ $rows -gt 0 ] || { echo "GATE: no results"; exit 1; }
[ $bad -eq 0 ] && echo "GATE: OK ($rows checks)" || { echo "GATE: $bad mismatch(es)"; exit 1; }
