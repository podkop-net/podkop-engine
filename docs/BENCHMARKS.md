# Benchmarks

[Русский](BENCHMARKS.ru.md)

podkop-engine against vanilla sing-box of the same version, and releases against the one
before. The newest comparison, r36 against r35 on three routers, comes first. The comparisons of r28 against r27 and of
r27 against sing-box 1.14.4 on two servers follow, then the earlier ones, which show what a patch did when it was made.

## r36 against r35 on three routers (December 2026)

The first figures of this page that come from routers, measured on 30 December 2026:

- **MT7621**, a Beeline SmartBox TURBO+: 32-bit MIPS, four hardware threads, no AES instructions. Two runs of a good hour each.
- **Filogic 820**, a Routerich AX3000: arm64 with AES. Its WAN port runs at 100 Mbit/s, so both releases fill the line and
  the processor time is what differs. One run of an hour.
- **Filogic 830**, a GL.iNet GL-MT6000: arm64 with AES, a line of 500 Mbit/s. One run of an hour.

r35 is the released code and r36 the code of this release, both with the tags of `podkop-engine`; Go's changed runtime
(`openwrt/golang-patches/`, all three files) is part of r36. A small program on the router itself makes the load through the
`mixed` inbound, against test servers on the internet (Hysteria 2.14.0 and Xray 26.11.9; three of them for the MT7621 and the 820, two
for the 830), so the way from a device in the LAN through `tproxy` is not in these figures. The target is **plain HTTP**: a site over
HTTPS is the same work for the engine, but for Vision, which then lets the kernel move the data (it has a row of its own). podkop was
stopped on the MT7621 and went on running beside the test on the two others.

The two releases take turns, each load with one right behind the other: a pair. The MT7621 has 14 to 17 pairs for each load, the 820
nine and the 830 eight to ten. A "small question" is a request on a connection of its own, sent every tenth of a second while the
transfer runs. "Processor" is the time that the engine takes for each MB it moves, over all processors together. The pairs, not the
medians, decide what is better or worse. In the tables **bold** is worse than with r35 (by chance alone once in a hundred
times at most), and **?** says that the pairs do not decide it.

### Hysteria2 with `io_mode` `one`

r36 has [`io_mode`](FEATURES.md#io_mode-of-hysteria2) set to `one`, which is not the default of the engine. Medians, r35 → r36:

| Router, load | download, MB/s | upload, MB/s | answer to a small question, ms | nine of ten answers, ms | processor, ms a MB |
|---|---|---|---|---|---|
| MT7621, one download | 3.89 → 8.19 | — | 72 → 46 | 86 → 59 | 636.1 → 126.0 |
| MT7621, four downloads | 3.39 → 7.92 | — | 78 → 45 | 102 → 58 | 771.9 → 123.3 |
| MT7621, four downloads beside a call and a UDP stream | 3.04 → 4.06 | — | 1694 → 37 | 2402 → 54 | 884.8 → 405.0 |
| MT7621, one upload | — | 3.55 → 5.66 | 29 → 27 | 34 → 30 | 565.8 → 293.4 |
| MT7621, four uploads | — | 3.70 → 5.59 | 30 → 28 | 41 → 31 | 535.1 → 293.2 |
| MT7621, one upload and one download at once | 3.18 → 4.55 | 0.78 → 3.51 | 73 → 43 | 90 → 57 | 604.3 → 172.6 |
| MT7621, four of each at once | 2.72 → 4.49 | 0.76 → 3.27 | 76 → 43 | 102 → 55 | 750.4 → 177.1 |
| MT7621, one of each beside a call | 3.02 → 4.48 | 0.73 → 3.15 | 69 → 38 | 85 → 49 | 649.9 → 191.8 |
| Filogic 820, one download | 11.7 → 11.7 | — | 77 → 73 | 80 → 77 | 78.6 → 67.8 |
| Filogic 820, four downloads | 11.1 → 11.1 | — | 78 → 73 | 81 → 79 | 81.0 → 64.8 |
| Filogic 820, four downloads beside a call and a UDP stream | 11.6 → 11.6 | — | 78 → 77 | 82 → 80 | 84.1 → 68.3 |
| Filogic 820, one upload | — | 11.1 → 11.7 | 97 → 61 | 108 → 72 | 77.7 → 63.5 |
| Filogic 820, four uploads | — | 11.1 → 11.7 | 93 → 59 | 107 → 70 | 77.3 → 64.7 |
| Filogic 820, one upload and one download at once | 11.5 → 11.4 | 10.3 → 11.4 | 87 → 107 ? | 162 → 145 | 48.0 → 34.4 |
| Filogic 820, four of each at once | 11.4 → 11.5 | 9.8 → 11.5 | **86 → 100** | 169 → 134 | 50.0 → 33.2 |
| Filogic 820, one of each beside a call | 11.7 → 11.6 | 9.5 → 10.9 | **79 → 89** | **86 → 105** | 49.5 → 35.7 |
| Filogic 830, one download | 54.0 → 63.9 | — | 40 → 37 | 86 → 55 | 27.4 → 13.1 |
| Filogic 830, four downloads | 58.9 → 65.4 | — | 43 → 39 | 93 → 55 | 27.5 → 13.5 |
| Filogic 830, four downloads beside a call and a UDP stream | 55.4 → 64.8 | — | 40 → 33 | 51 → 42 | 31.2 → 16.0 |
| Filogic 830, one upload | — | 53.1 → 65.7 | 24 → 29 ? | 29 → 35 | 25.3 → 19.8 |
| Filogic 830, four uploads | — | 65.5 → 64.8 ? | 31 → 29 | 34 → 35 | 24.9 → 20.8 |
| Filogic 830, one upload and one download at once | 40.9 → 45.7 | 16.2 → 33.5 | 38 → 32 | 110 → 40 | 28.7 → 14.8 |
| Filogic 830, four of each at once | 42.1 → 44.6 | 17.8 → 29.7 | 40 → 33 | 105 → 39 | 28.9 → 15.1 |
| Filogic 830, one of each beside a call | 42.0 → 45.3 | 15.6 → 31.9 | 32 → 30 ? | 40 → 37 | 28.8 → 15.4 |

Beside a call the third and fourth columns are the way of the call's packets there and back.

- **A call beside four downloads and a second UDP stream** lost 44 % of its packets on the MT7621 with r35 and none with r36; on the
  830 it was 12.9 and 0.6 %, on the 820 2.8 and 1.2 %. Beside one upload and one download it lost 12.7 % on the 830 with r35, none with r36.
- **An upload that begins beside a running download** had its first 5 MB there after 1.7 in place of 6.0 s on the MT7621 and after
  0.5 in place of 0.7 s on the 830. On the 820 it was 1.1 in place of 1.2 s, no sure difference.
- **A single download on the Filogic 830 does not stand still.** With a build of r36 that did not have Go's repair of golang/go#82146
  yet (`openwrt/golang-patches/`, `003`) the garbage collector stopped such a connection now and then, in this run in four of
  ten downloads of 10 s. With r36 it was none of ten, as with r35. Chance alone gives that in 4 of 100 such runs, but the bursts of
  interrupts that come with it were gone too.

What is worse than with r35:

- **On the Filogic 820 some answers come later while uploads and downloads fill the line together.** Beside four of each half of
  the small questions are answered after 100 in place of 86 ms; nine of ten are answered sooner, after 134 in place of 169. The packets of a
  call beside one of each need 89 in place of 79 ms, nine of ten 105 in place of 86. The uploads run 18 % faster then, so the line is
  fuller; compared at the same speed of the upload most of the difference goes away.
- On the Filogic 830 a small question beside one upload is answered after 29 in place of 24 ms (nine of ten after 35 in place of 29),
  while the upload runs at 65.7 in place of 53.1 MB/s.

### The protocols over TCP

The same runs. Each cell has three figures: the processor time in ms a MB, the speed in MB/s and the answer to the small question in ms. The
figure is r35's median, and × is what r36 made of it (the middle of the pairs, so it is not the quotient of two medians). The processor
time of one download is compared at the same speed, because a slow one costs more for a MB; not so for Vision with a site over HTTPS.

| Load | MT7621 | Filogic 820 | Filogic 830 |
|---|---|---|---|
| REALITY, one download | 156.6 ×0.60, 6.82 ×1.03 ?, 23 ×0.97 | 42.6 ×0.83, 11.7 ×0.98, 62 ×0.96 | 7.0 ×0.88, 59.6 ×0.96 ?, 22 ×1.00 |
| REALITY, four downloads | 159.0 ×0.71, 13.73 ×1.01, 29 ×0.91 | 43.4 ×0.89, 11.7 ×1.00, 67 ×1.04 | 10.3 ×0.95, 66.1 ×1.00, 27 ×0.99 |
| REALITY, one upload | 108.2 ×0.68, 13.19 ×1.06, 24 ×1.00 | 6.9 ×0.93, 11.7 ×1.00, 63 ×1.00 | 3.7 ×0.97, 55.1 ×1.19, 25 ×0.99 |
| REALITY, four uploads | 121.5 ×0.81, 23.00 ×1.06, 32 ×1.01 | 7.3 ×0.95, 11.8 ×1.00, 63 ×1.00 | 3.9 ×0.96, 66.3 ×0.96, 25 ×1.10 ? |
| Vision, one download | 155.6 ×0.60, 7.88 ×1.01, 23 ×1.06 | 42.0 ×0.81, 11.7 ×1.00, 55 ×1.00 | 7.2 ×0.86, 54.5 ×0.93 ?, 21 ×1.00 |
| Vision, a download of a site over HTTPS | 54.3 ×0.64, 4.62 ×1.02 ?, 23 ×1.00 | 43.0 ×0.80, 11.7 ×1.00, 56 ×0.93 | 3.0 ×1.00 ?, 53.0 ×1.03, 22 ×1.00 |
| WebSocket, one download | 202.0 ×0.51, 5.86 ×1.10, 23 ×1.00 | 52.4 ×0.85, 11.7 ×0.99 ?, 54 ×1.00 | 9.4 ×0.72, 43.5 ×0.99 ?, 22 ×1.00 |
| WebSocket, one upload | 124.0 ×0.70, 11.61 ×1.06, 23 ×0.98 | 7.9 ×0.97, 11.7 ×1.00, 64 ×1.02 ? | 4.4 ×0.98, 47.6 ×1.06 ?, 22 ×1.06 |
| XHTTP, one download | 281.5 ×0.44, 6.23 ×1.33, 24 ×0.98 | 66.0 ×0.61, 11.5 ×1.04, 60 ×1.04 ? | 15.3 ×0.56, 46.1 ×1.17, 23 ×1.03 |
| XHTTP, one upload | 233.7 ×0.61, 8.47 ×1.24, 25 ×0.97 | 29.4 ×0.91, 11.7 ×0.94 ?, 69 ×0.90 ? | 12.5 ×0.84, 44.2 ×1.04, 21 ×0.99 |

- **What costs less:** a router whose processor is the limit has the most of it, 19 to 56 % on the MT7621. On the 820, where the line is the
  limit, it is 3 to 39 %. On the 830 one download takes 12 to 44 % less, but for Vision with a site over HTTPS, which costs what
  it did; four REALITY downloads take 5 % less, and uploads 2 to 4 %, over XHTTP 16 %.
- **The speed of one download over TCP** scattered so much on the MT7621 and the 830 that neither a gain nor a loss is shown. The uploads
  on the MT7621 are faster: ×1.24 over XHTTP, ×1.06 over REALITY and WebSocket.
- **What is worse:** an XHTTP upload that begins right behind a full download, on a way of 55 to 90 ms there and back, gets going about 0.7 s
  later than with r35; after a pause of one second it gets going about 0.7 s sooner. That was measured on an ARM64 server, with a line of
  100 Mbit/s and ways of drawn length (40 and 20 pairs); at 20 and 40 ms no difference was shown. In the runs on the routers the XHTTP
  upload always begins right behind a download: on the 820 it ran at 10.9 in place of 11.7 MB/s in the median, but the pairs do
  not decide it.
- On the MT7621 a small question beside a Vision download is answered after 24 in place of 23 ms, nine of ten after 28 in place of 26.

### How far this can be trusted

- The 820 and the 830 have one hour of one day each. Another hour can look different.
- Two runs on the same routers on 28 and 29 December, with earlier builds of r36, agree in the main. The largest difference: on the 830 an
  XHTTP upload gained about a half then and one Hysteria2 upload gained no speed, so these two rows are the least certain.

### Not in these figures

- `io_mode` `off`, `batch` and `loop` of r36 beside r35 on a router; TUIC; Trojan; Shadowsocks.
- A router with one processor. In an emulated one (MIPS 24Kc) a small question beside a REALITY or XHTTP transfer comes back sooner
  than with r35, but not in every case ([PATCHES.md](PATCHES.md), 1058).
- The Filogic 830 on a line of more than 500 Mbit/s.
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
