# Benchmarks

[Русский](BENCHMARKS.ru.md)

podkop-engine against vanilla sing-box of the same version, and releases against the one
before. The newest comparison, r36 against r35 on three routers, comes first. The comparisons of r28 against r27 and of
r27 against sing-box 1.14.4 on two servers follow, then the earlier ones, which show what a patch did when it was made.

## r36 against r35 on three routers (December 2026)

The first figures of this page that come from routers:

- **MT7621**, a Beeline SmartBox TURBO+: 32-bit MIPS, four hardware threads, no AES instructions.
- **Filogic 820**, a Routerich AX3000: arm64 with AES. Its WAN port runs at 100 Mbit/s, so both releases fill the line and
  the processor time is what differs.
- **Filogic 830**, a GL.iNet GL-MT6000: arm64 with AES, a line of about 530 Mbit/s.

A small program on the router itself makes the load through the `mixed` inbound, against test servers on the internet, so
the way from a device in the LAN through `tproxy` is not in these figures. The target is **plain HTTP**: a site over
HTTPS is the same work for the engine, but for Vision, which then lets the kernel move the data (it has a row of its own). podkop was
stopped. r35 is the released code and r36 the code of this release as it was then, both with the tags of `podkop-engine`; Go's
changed runtime (`openwrt/golang-patches/`, `001` and `002`) is part of r36. These figures were not measured again after what
came later: the move from sing-box 1.14.11 to 1.14.12, which hardly touches such transfers ([CHANGELOG](../CHANGELOG.md),
**upstream**), Go's repair of a standstill (`003`, see below), and a correction of the window that a download gets when
the processor is the limit (1039). The two take turns in every pass, and the figures are
medians. A "small question" is a request on a connection of its own, sent every tenth of a second while the transfer runs.
"Processor" is the time that the engine takes for each MB it moves, over all processors together.

Two more things are newer than these figures: the answer of a server that refuses an upload early now arrives (1059), which did not
change the cost of a transfer, and there is newer cipher code for 32-bit MIPS (0002), which takes about 1 to 3 % off the processor
time of the MT7621, by calculation.

### Hysteria2 with `io_mode` `one`

29 December 2026, six passes on each router, server Hysteria 2.14.0. r36 has [`io_mode`](FEATURES.md#io_mode-of-hysteria2) set to
`one`, which is not the default of the engine. r35 → r36:

| Router, load | download, MB/s | upload, MB/s | answer to a small question, ms | nine of ten answers, ms | processor, ms a MB |
|---|---|---|---|---|---|
| MT7621, one download | 3.91 → 8.11 | — | 74 → 47 | 88 → 60 | 641 → 125 |
| MT7621, four downloads | 3.32 → 7.71 | — | 84 → 47 | 108 → 59 | 799 → 123 |
| MT7621, one upload and one download at once | 3.19 → 4.52 | 0.75 → 3.46 | 77 → 44 | 97 → 60 | 613 → 174 |
| MT7621, four of each at once | 2.75 → 4.45 | 0.74 → 3.25 | 82 → 44 | 110 → 58 | 747 → 177 |
| MT7621, one of each beside a call | 3.07 → 4.48 | 0.74 → 3.28 | 74 → 39 | 91 → 53 | 643 → 191 |
| MT7621, one upload * | — | 4.00 → 5.79 | 32 → 28 | 38 → 31 | 481 → 286 |
| Filogic 820, one download | 11.7 → 11.8 | — | 57 → 56 | 59 → 58 | 79.6 → 67.7 |
| Filogic 820, one upload and one download at once | 11.6 → 11.5 | 9.1 → 11.4 | 62 → 69 | 76 → 83 | 49.4 → 34.2 |
| Filogic 820, four of each at once | 11.4 → 11.6 | 9.8 → 11.6 | 67 → 70 | 122 → 82 | 50.3 → 32.1 |
| Filogic 820, one of each beside a call | 11.6 → 11.6 | 9.1 → 11.3 | 62 → 67 | 67 → 76 | 50.2 → 34.6 |
| Filogic 820, one upload * | — | 11.7 → 11.6 | 52 → 35 | 62 → 43 | 79.5 → 65.9 |
| Filogic 820, four uploads * | — | 11.1 → 11.6 | 57 → 35 | 64 → 42 | 78.9 → 66.5 |
| Filogic 830, one download | 55.1 → 63.9 | — | 36 → 36 | 106 → 75 | 27.1 → 13.3 |
| Filogic 830, four downloads | 59.4 → 65.3 | — | 40 → 35 | 86 → 71 | 27.4 → 13.6 |
| Filogic 830, one upload and one download at once | 41.3 → 47.3 | 17.5 → 34.9 | 42 → 31 | 121 → 39 | 28.2 → 14.6 |
| Filogic 830, four of each at once | 43.1 → 45.7 | 18.7 → 30.9 | 38 → 32 | 102 → 38 | 28.5 → 15.2 |
| Filogic 830, one of each beside a call | 42.4 → 46.6 | 16.4 → 33.2 | 31 → 30 | 39 → 36 | 28.6 → 15.3 |
| Filogic 830, one upload * | — | 66.6 → 66.4 | 33 → 30 | 38 → 35 | 22.1 → 18.1 |

A star marks the loads that ran with a build of r36 without the window of a download that follows what the processor can
handle; with it an upload alone has not run on a router. Beside a call the third and fourth
columns are the way of the call's packets there and back.

What is worse than with r35:

- **On the Filogic 820 with an upload and a download at once a small question waits 7 ms longer** (69 against 62). The packets
  of a call beside them take 5 ms longer (67 against 62), and nine of ten are there and back within 76 in place of 67 ms. Probably
  fewer of them are lost (1.4 against 3.3 % in the median, fewer in five of six passes). The upload runs at 11.4 in place of
  9.1 MB/s, so the line is fuller.
- On the same router an upload that begins beside a running download probably takes 0.1 to 0.3 s longer for its first 2 to 5 MB; over
  all it is faster (7.2 against 6.2 MB/s).
- On the Filogic 830 one single download in six was slower than r35's in the same pass (40.7 against 55.2 MB/s). An earlier
  build showed the same now and then. The cause is Go's garbage collector, which stopped such a connection
  again and again, up to 1.1 s in a row (golang/go#82146). The program that was measured did not have Go's repair of it yet. The
  packages of r36 have it (`openwrt/golang-patches/`, `003`); where it was tried: [CHANGELOG](../CHANGELOG.md), **Go**.

### The protocols over TCP

28 December 2026, six passes on the MT7621 and seven on each of the others, servers Xray 26.11.9. The build was that of the day before; for
these protocols its code is the one of r36 but for patch 1058, which does nothing on a router with several processors, and
for the newer cipher code for 32-bit MIPS (0002).
Each cell has three pairs: the processor time in ms a MB, the speed in MB/s and the answer to the small question in ms. The figure is
r35's, and × is what r36 made of it (the median of the quotients within a pass):

| Load | MT7621 | Filogic 820 | Filogic 830 |
|---|---|---|---|
| REALITY, one download | 153.4 ×0.66, 9.2 ×0.98, 25 ×1.00 | 38.5 ×0.88, 11.7 ×1.00, 46 ×0.97 | 6.7 ×0.93, 66.2 ×0.96, 24 ×0.98 |
| REALITY, four downloads | 150.9 ×0.73, 16.6 ×1.18, 35 ×0.85 | 43.2 ×0.95, 11.7 ×1.00, 51 ×1.04 | 10.3 ×1.00, 66.4 ×1.00, 24 ×1.02 |
| REALITY, one upload | 109.1 ×0.72, 13.5 ×1.05, 25 ×0.99 | 7.0 ×0.94, 11.8 ×1.00, 44 ×0.97 | 3.7 ×0.97, 57.6 ×1.02, 24 ×1.03 |
| REALITY, four uploads | 119.3 ×0.92, 23.4 ×1.09, 35 ×1.10 | 7.4 ×0.94, 11.8 ×1.00, 43 ×0.99 | 3.8 ×0.98, 66.2 ×1.00, 28 ×1.00 |
| Vision, one download | 177.4 ×0.55, 6.6 ×1.37, 25 ×1.02 | 40.8 ×0.86, 11.7 ×1.00, 48 ×0.89 | 7.0 ×0.87, 63.8 ×1.01, 24 ×0.96 |
| Vision, a download of a site over HTTPS | 48.1 ×0.65, 6.7 ×0.96, 24 ×0.98 | 47.6 ×0.64, 11.8 ×1.00, 48 ×0.92 | 2.8 ×0.96, 62.7 ×0.99, 24 ×0.97 |
| WebSocket, one download | 205.2 ×0.54, 6.1 ×1.11, 25 ×1.00 | 48.8 ×0.84, 11.7 ×1.00, 47 ×1.01 | 9.3 ×0.70, 58.9 ×0.97, 24 ×0.93 |
| WebSocket, one upload | 124.2 ×0.71, 11.8 ×1.05, 25 ×1.01 | 8.1 ×0.95, 11.7 ×1.00, 43 ×1.04 | 4.5 ×0.97, 49.3 ×1.07, 24 ×1.02 |
| XHTTP, one download | 288.7 ×0.43, 6.8 ×1.12, 25 ×1.06 | 65.8 ×0.59, 11.7 ×1.00, 47 ×0.99 | 14.1 ×0.59, 64.6 ×1.00, 23 ×1.00 |
| XHTTP, one upload | 243.7 ×0.64, 8.2 ×1.21, 26 ×1.02 | 36.9 ×0.90, 11.7 ×1.00, 43 ×1.01 | 13.8 ×0.88, 33.5 ×1.48, 23 ×1.00 |

- **What costs less:** a router whose processor is the limit has the most of it. Where the line is the limit (the 820), the same speed
  takes 5 to 41 % less of the processor. On the 830 four REALITY downloads and plain uploads cost what they did.
- **The speed of one TCP connection** scattered by a factor of up to two or three from pass to pass on the lines of the MT7621 and the
  830. Only three gains held in every pass: XHTTP uploads on the MT7621 (×1.21) and the 830 (×1.48), and four REALITY uploads
  on the MT7621 (×1.09).
- **What is worse:** beside an XHTTP download on the MT7621 a small question takes 27 in place of 25 ms (in all six passes), and
  beside four REALITY uploads there it leans the same way (38 against 35 ms in the median, five passes of six). One REALITY download
  on the 830 leaned to be slower here (×0.96); in twelve more pairs on 29 December it was as fast as r35.

### Not in these figures

- `io_mode` `off`, `batch` and `loop` of r36 beside r35 on a router; TUIC; Trojan; Shadowsocks.
- A router with one processor. In an emulated one (MIPS 24Kc) a small question beside a REALITY or XHTTP transfer comes back sooner
  than with r35, but not in every case ([PATCHES.md](PATCHES.md), 1058).
- Real use over days, and traffic of devices through `tproxy`.

## How the two comparisons on servers were measured

r28 against r27, and in the same way r27 against sing-box 1.14.4: both binaries are built the same way (Go 1.26.8, static,
`-trimpath`, the tags of the package; the engine adds `podkop_slim`, so the comparison includes
what the slim set leaves out). Each test runs 5 rounds per binary, the two taking turns; the
tables give medians. A difference is reported when the Mann–Whitney p is 0.008 (the smallest
possible with 5 + 5 rounds). For CPU per DNS query and per connection it must also lie outside the
run of r27 against itself on that host (the A/A ratio: x86_64 1.05 and 0.93, arm64 0.99 and 1.00).
Differences at p 0.03–0.1 are shown with their p. A single result that neither the other host nor a
related test repeats is not counted; it is named below the table.

## r28 against r27 (2026-11-21)

The same two hosts, harness and rules as below; both arms are engine builds (r27 and r28, the
same Go, flags and tags), so this shows what r28 changed. Proxy downloads go to the test server
over the internet (REALITY on Xray 26.9.9, hysteria2 on sing-box).

| Test | x86_64: r27 → r28 | arm64: r27 → r28 |
|---|---|---|
| DNS, a name of the lists (FakeIP) at 500 queries/s, CPU per query | the same | the same (103 µs both) |
| DNS, FakeIP at saturation: queries a second | the same (12 050 → 11 800, p 0.55) | 15 740 → 14 840 (−6 %, p 0.008; a rerun of 8 rounds: −3 %, p 0.010), see below |
| DNS, a name asked of an upstream server at 500/s, CPU per query | 256 → 244 µs (−5 %, p 0.008; not repeated on arm64) | the same |
| Connections through the mixed inbound, CPU per connection | the same | the same; at 100 a second −2 % (p 0.016) |
| Idle, 30 s after the start: RSS / anonymous memory | the same | the same |
| Lists of 100 000 entries (domains and subnets in `.srs`, domains in source JSON): start, CPU, memory | the same | the same |
| Proxy traffic, CPU per GB: hysteria2, REALITY with and without Vision, Trojan, Shadowsocks AES and ChaCha20 | the same (a noisy path that day: 1–12 MB/s) | the same (14–20 MB/s) |
| REALITY with Vision, with the `finalmask` podkop sets against a dropped ClientHello (r28 alone) | not measured: the path was too noisy | the same: 17.6 → 17.2 MB/s, the same CPU per GB |
| Static binary | 35.33 → 35.39 MB | 32.96 → 33.10 MB |

- **DNS at saturation on arm64** came out 3–6 % slower with r28 in two runs. r28 changes no file
  on that path (`dns/`, `route/`, FakeIP, the direct inbound, `log/`), the CPU profiles of the two
  arms have the same shape, x86_64 shows no difference, and neither does FakeIP at 500 queries a
  second. It is taken for an effect of the build (where the code lands in the binary), not a change
  of r28, and not counted. The same holds for the two small gains (DNS of an upstream server on
  x86_64, connections at 100/s on arm64).
- **finalmask** cuts the ClientHello once per connection; downloads with and without it do not
  differ.

## r27 against sing-box 1.14.4 (2026-11-17)

Two hosts: **x86_64**, one core of an AMD Ryzen 9 7950X3D shared by sing-box and the load, AES;
**arm64**, Neoverse, sing-box on one of 4 cores and the load on two others, AES. This is why the
saturation figures of the two hosts differ. The load runs on the same host; proxy downloads go to a test server over the
internet.

| Test | x86_64: vanilla → r27 | arm64: vanilla → r27 |
|---|---|---|
| REALITY to an Xray 26.9.9 server | **refused (0 of 10) → works (10 of 10)** | **refused (0 of 10) → works (10 of 10)** |
| Proxy traffic, CPU per GB: hysteria2, Trojan, Shadowsocks, REALITY on Xray 26.6.27 | the same | the same, except REALITY without flow: +25 % (p 0.008, not repeated; see below) |
| DNS, a name of the lists (FakeIP) at 500 queries/s, CPU per query | 116 → 113 µs, the same | 101 → 97 µs (−4 %) |
| DNS, FakeIP at saturation: queries a second | 8 788 → 12 110 (**+38 %**) | 10 060 → 18 120 (**+80 %**) |
| DNS, FakeIP at saturation: CPU per query | 72 → 39 µs (−46 %) | 99 → 55 µs (−44 %) |
| DNS, a name asked of an upstream server at 500/s, CPU per query | 153 → 209 µs (**+37 %**, see below) | 161 → 219 µs (**+36 %**) |
| Connections through the mixed inbound, CPU per connection | the same | the same |
| Idle, 30 s after the start: RSS / anonymous memory | 35.9 → 32.6 MB / the same | 33.0 → 30.5 MB / the same |
| A list of 100 000 domains in source JSON: start | 0.37 → 0.02 s | 0.68 → 0.05 s |
| The same list: anonymous memory | −21 % | −20 % |
| A list of 100 000 subnets in `.srs`: start; anonymous memory | 0.03 → 0.02 s; −15 % (p 0.056) | 0.05 → 0.03 s; −32 % |
| A list of 100 000 domains in `.srs` | start the same; anonymous memory +15 % (p 0.095) | the same |
| Static binary | 40.6 → 35.3 MB | 37.9 → 33.0 MB (mipsle: 42.9 → 37.6 MB) |

- **Proxy traffic** costs the same CPU: the relay code is upstream's. The downloads were limited by
  the path (11 MB/s on x86_64, 17–22 MB/s on arm64), so CPU per GB is the figure to compare.
  REALITY without flow on arm64 came out 25 % more CPU per GB with r27 on a noisy path; neither the
  x86_64 host nor Vision showed it, so it is not counted as a difference.
- **DNS at saturation** is faster because the engine keeps the goroutines of a new UDP session warm
  (r26).
- **A name asked of an upstream DNS server costs more** in the engine: it sends each query from a
  UDP socket of its own (r4), where vanilla sends every query over one socket. CPU profiles put the
  price at about 55 µs per query. The engine does this for providers that limit the queries of one
  source socket (Yandex DNS: about 20 a second). Names of the lists, answered from FakeIP, do not
  pay it.
- **Lists**: JSON lists of domains are built in one pass (r15). Domain lists in `.srs` load equally
  fast in both; subnet lists in `.srs` start a third faster (tens of milliseconds).

## Earlier comparisons (September – early November 2026)

These compare a podkop-engine release of that time with vanilla sing-box of the same version,
or with the code of upstream for one part. They show what a patch did when it was made. Later
releases changed some of these parts again.

### Size

Binaries built with the same Go 1.26.8, MiB, 2026-10-02:

| Build | x86_64 | arm64 | armv7 | mipsle |
|---|---|---|---|---|
| sing-box 1.13.21 of OpenWrt 25.12, full | 45.6 | 42.4 | 41.9 | 48.3 |
| sing-box 1.14.2 of upstream, all features | 87.7 | 82.0 | 77.5 | 97.5 |
| podkop-engine 1.14.2-r7 | 32.7 | 30.3 | 30.0 | 34.5 |

Since r9 the slim package also leaves out every outbound podkop does not write (1.14 on x86_64:
24.3 MB instead of 29.2).

### Memory of a running sing-box

x86 stand, the same podkop configuration, 2026-10-02:

| | idle, with the list russia_inside | after 3000 FakeIP names and 60 000 queries |
|---|---|---|
| sing-box 1.12.22 of OpenWrt, tiny / full | 30.1 / 37.7 MB | |
| sing-box 1.13.21 of OpenWrt, tiny / full | 32.5 / 40.3 MB | 39–43 / 47–50 MB |
| podkop-engine 1.13.21-r7 | 30 MB | 41–44 MB |
| podkop-engine 1.14.2-r7 | 34–35 MB | 41–44 MB |

Of these 30–45 MB of RSS, 22–28 MB are pages of the binary; private memory is 5–7 MB idle and
13–18 MB after the load. Every sing-box has a virtual size of 1.2–1.3 GB (Go reservations): LuCI's
process list shows that as hundreds of percent.

### FakeIP

x86 stand, cache file in /tmp, 2026-10-02. "Upstream" is a build with the FakeIP code of upstream
1.14.2; r7 is the in-memory store of podkop-engine.

| | upstream | r7 |
|---|---|---|
| New names a second | 95 | 80 000–100 000 |
| CPU per new name | 460–680 µs | 38–50 µs |
| A burst of 100 new names, the last answer | about 1040 ms | 2.1–4.8 ms |
| The same with the cache file on emulated SPI-NAND | about 1170 ms | 1.6–4.0 ms |
| Written to the cache file for 30 000 names | 1.0 GB | 150–165 MB |

### DNS

- The first DNS query of a new UDP session, x86, 150 s with 4 DNS clients under HTTP load,
  `hijack-dns` without `sniff` before it (2026-10-09): vanilla 1.13.21 left 41 of 42 306 queries
  unanswered, podkop-engine r13 0 of 56 346 (1.13) and 0 of 56 591 (1.14). podkop's own config
  (sniff first) is not affected.
- A DoH server that closes its HTTP/2 connection without a GOAWAY (Quad9), pauses of 0–90 s
  between queries (2026-10-10): `unexpected EOF` in 1 of 13 queries with both vanilla 1.13.21 and
  r13; r14 asks such a query again on a new connection.

### Lists

Loading a rule-set of the source format (JSON), x86, 2026-10-18; "upstream" is the code of
upstream that built the list:

| | upstream | podkop-engine |
|---|---|---|
| 100 000 CIDRs: growth of the process, time | +37–42 MB, 0.35 s | +3 MB, 13–15 ms |
| 1 000 000 CIDRs: the same | +346–392 MB, 3.3 s | +19 MB, 0.13 s |
| 100 000 domains: time and memory allocated while loading (Go benchmark) | 390 ms, 277 MB | 24 ms, 23 MB |

On an aarch64 emulator with 256 MB, a JSON list of 100 000 domains ran out of memory before r15
(at 135–139 MB) and loads in 2 s since.

### urltest with a failing server

x86 stand, four Xray VLESS REALITY Vision servers at 20, 80, 110 and 150 ms, page loads and a
6 Mbit/s video through a selector over a urltest group with a 30 s interval; vanilla sing-box
1.14.4 against podkop-engine r21 (2026-11-03). The share is the time spent on the first server.

| What the first server did | vanilla: share / pages failed / video stalled | r21 |
|---|---|---|
| went dead | 17 % / 6.6 % / 29 s | 12 % / 1.1 % / 29 s |
| 3 % loss | 89 % / 0 / 33 % | 89–94 % / 0 / 30–35 % |
| 10 % loss | 78 % / 0 / 79 % | 61 % / 0.4 % / 66 % |
| slow | 23 % / 7.2 % / 25 % | 28 % / 5.3 % / 32 % |

Vanilla cannot connect to Xray 26.9.9 (below), so these runs used Xray 26.6.27 servers; r21 gave
the same results on both.

### Compatibility with Xray servers (REALITY)

Matrix of Xray server versions × 11 cover sites, `chrome` fingerprint, 2026-10-25 and 2026-11-01:

| Xray server | vanilla sing-box 1.12.25–1.14.4 | podkop-engine |
|---|---|---|
| 26.7.11 and newer | refused: it announces client version 1.8.1, below the default `minClientVer`; 26.9.9 and newer also refuse a ClientHello without X25519MLKEM768 | works |
| 25.5.16 – 26.6.27 | works | works |
| 24.11 – 25.4.30, cover site that chooses X25519MLKEM768 | works | refused, unless the fingerprint fallback (r17) sends its first ClientHello without X25519MLKEM768 |

A DPI path that freezes bursts of ClientHellos with X25519MLKEM768 (2026-10-25): the engine's
`chrome` got 0 of 20 through and froze for 40–41 s; vanilla, whose ClientHello has no
X25519MLKEM768, got 43–100 % through. With the fingerprint fallback (r17) the engine gets 18–20 of
20 through.

## Not measured

- Vanilla sing-box beside the engine on a router; DNS, lists and connections on a router.
- Memory under heavy proxy traffic, days of uptime, IPv6.
