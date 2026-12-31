# Features and options

[Русский](FEATURES.ru.md)

What podkop-engine adds to sing-box that you can configure: the options of `/etc/config/sing-box`,
the environment of the init script, options of the sing-box JSON configuration and command-line
tools. Fixes and changes that need no configuration are in [CHANGELOG.md](../CHANGELOG.md), each
patch is in [PATCHES.md](PATCHES.md).

"Since rN" names the podkop-engine release. Everything here is on the 1.14 line (`v1.14.12-r36`, not
released yet).
The 1.13 line is no longer built (last release `v1.13.21-r18`); the 1.12 line has only the REALITY
and uTLS patches. The 1.14 line had no r3 and r4: what they brought reached 1.14 in r5. sing-box
without these patches refuses the JSON options below (for example `json: unknown field …`); a program that
writes configurations for several engines checks the [Features line](#the-features-line).

## Contents

- [The package on OpenWrt](#the-package-on-openwrt)
- [Outbounds and transports](#outbounds-and-transports)
- [URL test groups (urltest)](#url-test-groups-urltest)
- [DNS](#dns)
- [Rule-sets (lists)](#rule-sets-lists)
- [Sniffing: BitTorrent](#sniffing-bittorrent)
- [Programs that embed the engine](#programs-that-embed-the-engine)
- [Tools](#tools)
- [Works without configuration](#works-without-configuration)

## The package on OpenWrt

One of two packages is installed. `podkop-engine` has the outbounds podkop writes: direct, socks,
shadowsocks, trojan, vless, hysteria2, tuic, selector, urltest, http (since r15) and block (since
r19). `podkop-engine-full` adds vmess, snell, tor, ssh, shadowtls, anytls, hysteria and naive
(NaiveProxy only on some architectures). Inbounds in both: tproxy, direct, mixed. An outbound of
`podkop-engine-full` fails `sing-box check` in `podkop-engine` with "… not included in this build
(podkop_slim), install podkop-engine-full". Neither package has other inbounds (tun, socks, http,
…), the DNS servers `quic` and `h3`, or the services api and ssm-api: those fail with "… not
included in this build (podkop_slim)". Since r32 `podkop-engine` also refuses, with "… not included
in this build (podkop_slim), install podkop-engine-full or rebuild with -tags podkop_full", what
podkop never configures and `podkop-engine-full` keeps: the neighbor resolver (`route.find_neighbor`,
`source_mac_address` and `source_hostname` in a rule or a DNS rule, `neighbor_domain` of a `local`
DNS server), DNS records written as text (a record as base64 of its wire format still works),
`kernel_tx` and `kernel_rx`, and the `port_mapping` of a Hysteria2 realm. Neither package talks to
D-Bus any more (systemd-resolved, NetworkManager, iwd and ConnMan; the Wi-Fi state comes from
wpa_supplicant), and both speak English only. Choosing and switching packages: [INSTALL.md](INSTALL.md).

### Options of /etc/config/sing-box

Section `sing-box.main`. The options of the OpenWrt sing-box package (`enabled`, `user`, `conffile`,
`workdir`, `ifaces`) work as there. An upgrade adds `dns_fallback`, `urltest_download_check`,
`urltest_download_url` and `liveness` with their defaults when they are missing; set values stay.

| Option | Default | What it does | Since |
|---|---|---|---|
| `dns_fallback` | `1` | With podkop installed: a DNS server reached directly through the WAN that fails is answered by the [provider's DNS](#fallback-to-the-providers-dns) | r4 (1.14: r5) |
| `urltest_download_check` | `1` | The [download check](#download-check) before a urltest group switches | r8 |
| `urltest_download_url` | `https://speed.cloudflare.com/__down?bytes=65536` | Its URL: `http://` or `https://` without spaces; since r14 another value is skipped with a line in the log, and the check is off | r8 |
| `memory_limit` | not set: [automatic](#memory-limit) | `off`, or a size in MiB or GiB (`64MiB`, `1GiB`, at most 7 digits), passed as `GOMEMLIMIT`; since r14 another value is skipped with a line in the log | r9 |
| `failsafe` | not set: on | `0`, `off`, `false`, `no` or `disabled` turns the [failsafe service](#failsafe-and-liveness-probe) off, the liveness probe with it | r12 (service since r4; 1.14: r5) |
| `liveness` | `1` | The liveness probe; the same values turn it off | r13 |
| `tor_unrestricted` | not set: off | `podkop-engine-full`: `1` permits [Tor outbounds](#tor) to start other programs than tor (bridges such as obfs4, `extra_args`), passed as `SING_BOX_TOR_UNRESTRICTED` | r35 |

```sh
uci set sing-box.main.urltest_download_check=0
uci commit sing-box; service podkop restart     # without podkop: service sing-box restart
                                                # failsafe, liveness: service podkop-engine restart
```

`dns_fallback`, `failsafe` and `liveness` act only with podkop installed.

The init script also sets, with no option: 65536 open files, 15 s for a stop, a crash loop counted
from crashes less than 10 minutes apart (`respawn 600 5 5`), no color codes in the log.

### Environment of sing-box

The init script passes these; a program that runs sing-box itself may set them.

| Variable | Set by the init script | Effect | Since |
|---|---|---|---|
| `SING_BOX_DNS_FALLBACK` | `ubus`, with podkop installed and `dns_fallback` on | Any non-empty value turns the DNS fallback on | r4 (1.14: r5) |
| `SING_BOX_URLTEST_DOWNLOAD_URL` | `urltest_download_url`, when `urltest_download_check` is on | The download check URL of a urltest group without `download_url` | r8 |
| `SING_BOX_RULESET_RECOVERED_HOOK` | `/usr/libexec/podkop-engine/lists-recovered`, with podkop installed | Shell command run when remote rule-sets that failed at start have come (one run for the sets that come within 5 s of each other, another for any that come later); their tags, comma-separated, are in `SING_BOX_RULESET_TAGS` | r2 |
| `GOMEMLIMIT` | from `memory_limit` | Go's memory limit in place of the automatic one | r9 |
| `SING_BOX_TOR_UNRESTRICTED` | `1`, with `tor_unrestricted` on | `1`, and no other value, permits what `experimental.tor_unrestricted` does ([Tor](#tor)) | r35 |
| `SING_BOX_UTLS_FALLBACK` | — | Any non-empty value turns the [uTLS fingerprint fallback](#utls-fingerprint-fallback) on for a configuration without `experimental.utls_fallback` | r13 (any value since r17) |
| `SING_BOX_RULE_SET_START_EMPTY` | — | A remote rule-set with nothing cached starts empty at once and downloads in the background, so the start does not wait for it (podkop-experimental sets it; `rule.RemoteStart` in the context of a box overrides it since r29) | r15 |
| `XCRYPTO_CHACHA20_MIPS` | — | On mipsle, read once at the start: `r1` takes the form of ChaCha20 that every MIPS32 CPU runs, `go` the generic Go code, in place of the form chosen from the `isa` line of `/proc/cpuinfo` (for a CPU whose kernel names its release wrongly, and for checks); the form with the rotate instruction of release 2 cannot be forced | r34 |

### Start without lists

When a remote rule-set cannot be downloaded at start (no WAN yet, a wrong clock, a dead first urltest
member), sing-box starts with it empty and tries again after 5, 10 and 20 s, then every 30 s, instead
of exiting with `FATAL … initial rule-set`. When the lists have come, the hook runs
`podkop list_update`, so that podkop's own lists come too. A cached list starts from the cache.
Since r2.

### Memory limit

By default sing-box keeps Go's memory limit at what Go holds plus what the system can still give
(`MemAvailable`, or the rest of a cgroup limit), recomputed after each garbage collection: when memory
runs short, the collector works before the OOM killer does. The start logs
`memory limit <N>, following the available memory`. `memory_limit`, `GOMEMLIMIT` or
`experimental.debug.memory_limit` replaces it. Since r9.

### Memory guard

Since r31, when the memory the system can still give (`MemAvailable`) falls below half of the
kernel's reserve (`vm.min_free_kbytes`: 8 MB on OpenWrt from 128 MB on), or the memory of TCP or UDP
sockets reaches the kernel's mark of pressure (`tcp_mem`, `udp_mem`), sing-box closes the relayed
connections that have carried nothing for longest: an eighth of them at once, then more while the
memory stays below half of that floor or keeps falling, until it is back above the floor by half of
it. A connection that carried data in the last second stays, and so does a request still waiting for
its answer (10 s); a closed TCP connection is reset on the device's side, so that the memory of a
paused download comes back at once. The log says `memory short: …` when it begins and `memory back:
… connections closed …` when it ends. Before, nothing limited the connections, and on a router with
128 MB some 1600 open at once made the kernel kill sing-box, with the DNS of the LAN. With the guard
an x86 VM with 128 MB held 3000 connections opened in steps of 1000 without it, and a download
running beside them was never cut; with paused downloads and bursts of them the memory ran out for
10 s at most and sing-box was not killed (r30 ran out for up to 4 minutes and was killed). 3000
connections opened at once right after a start still got it killed: the guard closed a few times and
then, while the system thrashed, no more, for a reason not found. Linux only; no option. In a
container the guard does not see the container's memory limit.

Since r32 the guard rests while the connections are quiet: once none has carried a byte, and none
has come, for 10 s, it reads the memory every 10 s instead of every second, and the first byte or
connection wakes it at once. On an emulated mipsel router at rest podkop, which runs this engine,
used 0.37 % of a core and made 846 system calls a minute, against 0.83 % and 5379 with the guard of
r31; paused downloads started after a rest were still seen 1–2 s after their start. Memory that
something else takes while every connection is quiet is seen up to 10 s later.

### Failsafe and liveness probe

The service `/etc/init.d/podkop-engine` watches procd's events for sing-box. When sing-box crashes in a loop and procd
gives up, it runs `/etc/init.d/podkop stop`: dnsmasq returns to its usual servers, and the network
works without the proxy. The reason and the router's memory go to the log and to
`/etc/sing-box/failsafe.last`; `service podkop start` starts podkop again. Since r4 (1.14: r5).

The liveness probe (since r13) asks sing-box for podkop's test name through `127.0.0.42` every 20 s.
After three queries in a row without an answer (49–72 s) it kills the process; procd starts it again,
and that counts as a crash. Silence counts only for a process that has already answered with a
FakeIP address;
rounds during `podkop list_update` or while the router itself does not deliver (connection table 95 %
full, no answer to its own ping) do not. A kill leaves `has not answered DNS on 127.0.0.42 for N s`
in the log.

## Outbounds and transports

### XHTTP transport

The client of Xray's XHTTP (SplitHTTP) transport, `"transport": {"type": "xhttp"}`, for any
outbound with a V2Ray transport: vless and trojan, and vmess in `podkop-engine-full`. Field names follow sing-box-extended; a range is `"100-1000"`, `"30"`, a number or
`{"from": 100, "to": 1000}`; an unknown field fails `sing-box check`. Feature name
`transport.xhttp`. Since r11.

```json
"transport": { "type": "xhttp", "mode": "auto", "host": "example.com", "path": "/api/" }
```

| Field | Default | Notes |
|---|---|---|
| `mode` | `auto` | `packet-up`, `stream-up`, `stream-one`; `auto` is `stream-one` with REALITY (`stream-up` with `download`), otherwise `packet-up` |
| `host`, `path`, `headers` | — | `headers` cannot set `Host`, `Upgrade`, `Transfer-Encoding`, `Connection` or `Content-Length` |
| `x_padding_bytes` | `100-1000` | not 0, at most 65536 |
| `uplink_http_method` | `POST` | `GET` only in `packet-up` |
| `sc_max_each_post_bytes` | `1000000`; `4096` when `uplink_data_placement` is `header` or `cookie` | Xray's megabyte does not fit into the 8 KiB of headers a server takes |
| `sc_min_posts_interval_ms` | `30` | |
| `xmux` | when it sets nothing: `max_connections` 3, `h_max_request_times` 600-900, `h_max_reusable_secs` 1800-3000 | `max_connections` and `max_concurrency` exclude each other; also `c_max_reuse_times`, `h_keep_alive_period` |
| `download` | — | another server for the download: `server`, `server_port` (required), `tls`, `detour` and the fields above except `mode`; not with `stream-one` |

A download nobody reads (a paused download, a tab in the background, a phone on weak Wi-Fi) holds
as much memory as the receive window of its stream for as long as it stays open: 4.3 MB each with
the 4 MiB window of the HTTP/2 library, 20 of them 85 MB (an OpenWrt VM). Since r31 the window of a
connection is taken when the connection opens, from the memory the system can still give then: a
32nd of it, at least 1 MiB, at most the library's 4 MiB (1 MiB on an x86 VM with 128 MB, 1.7 MiB on
an MT7621 with 128 MB, 4 MiB from some 128 MB available on). There is no option: when the memory
runs short, the [memory guard](#memory-guard) closes downloads nobody reads, which carry nothing.
The window is also what one download gets a round trip on a long path: with 100 ms added to the
round trip, 36 MB/s with 4 MiB, 19 MB/s with 2 MiB, 9.8 MB/s with 1 MiB, 5.0 MB/s with 512 KiB.

Other Xray fields keep their names (`x_padding_*`, `session_*`, `seq_*`, `uplink_data_*`,
`uplink_chunk_size`, `no_grpc_header`); server-side fields are accepted and not used. VLESS `flow`
over XHTTP needs [VLESS Encryption](#vless-encryption). No server side or Browser Dialer; [finalmask](#finalmask) is a dial option of the outbound. Without
hardware AES the cipher matters most: MT7621 (r11, 50 MB) gave 1.9 MB/s with `utls` `chrome`
(AES-GCM first), 3.26 MB/s without `utls` (ChaCha20), 3.75 MB/s without a proxy. Since r31 `chrome`
and `edge` offer ChaCha20 first on such a CPU, since r35 `firefox` too and all of them with REALITY:
[cipher order](#cipher-order-of-chrome-and-edge).

### io_mode of hysteria2

```json
{ "type": "hysteria2", "tag": "home", "server": "example.com", "server_port": 443, "io_mode": "one", … }
```

Chooses how many goroutines the data of a connection passes. Each hand-over between two of them can wake another thread, and
on a small router with several cores that costs more than the work itself. Since r36:

| `io_mode` | What it does |
|---|---|
| `off`, or not set | the way of r35: every step has a goroutine of its own |
| `batch` | the same goroutines, but they hand over many packets at a time |
| `loop` | the goroutine of the QUIC connection also reads and writes the UDP socket |
| `one` | as `loop`, and it also moves the data to and from the TCP socket of the device where it can |

`one` is the mode that was measured on routers, against r35: an MT7621 downloads at 8.2 in place of 3.9 MB/s; a Filogic 830
moves an upload beside a download at 33.5 in place of 16.2 MB/s and answers nine of ten small questions beside them within 40 in place of
110 ms; a Filogic 820 with a line of 100 Mbit/s spends 14 % less of its processor on a download. **On that router some answers come
later while uploads and downloads fill the line together:** beside four of each half of the small questions are answered after 100 in
place of 86 ms, and a call's packets beside one of each need 89 in place of 79 ms. On a line whose provider throws away everything above a
limit far below the speed of the port, an upload can send several times too much, in r35 at least as often. While it does, half of the
small questions are answered as soon as with r35, but with `one` nine of ten only within 64 to 73 in place of 35 to 37 ms; with `loop` this
is rarer, and `batch` and `off` do not have it (seen on one line of 100 Mbit/s, with a client with one processor, and on none of the three
routers). All the figures of the three routers and what else is worse there: [BENCHMARKS.md](BENCHMARKS.md#r36-against-r35-on-three-routers-december-2026).

- The data of a connection is the same in every mode. Above `off` a packet may leave up to 2.5 ms later, together with the next ones.
- It works on Linux, with port hopping (`server_ports`) and `obfs` too. It has no effect with `realm`, with a `max_packet_size` of `obfs`
  above 1452, and for a server that is reached through another outbound (`detour`); these go the way of `off`.
- Where the device's side of a connection is not a plain TCP socket (an inbound with TLS), `one` copies the data as `loop` does. `tproxy` and
  `mixed` have a plain one.
- A link cannot set it (`sb.io_mode` is refused with a message): it is about this device, not about the server. podkop-exp
  sets `one` from 0.8.30 on and has a setting for it. In podkop 0.7 only a server written as JSON (Outbound Config) can have it. Releases
  before r36 and other builds of sing-box refuse a configuration with the option.
- The outbounds `tuic` and `hysteria` do not have the option.

Whether a router keeps up shows in `/proxies` of the Clash API: since r36 a hysteria2 or tuic outbound with a connection has
`"quic": {"connection", "received", "missing", "dropped", "datagramsDropped", "rtt"}`. `missing` are the server's packets that did not come,
`dropped` and `datagramsDropped` those that came and were thrown away here because the engine was behind. In `loop` and `one` the engine
has no queue for packets, so `dropped` stays 0 there: packets wait in the socket.

### VLESS Encryption

`encryption` of a vless outbound is the client side of Xray's VLESS Encryption (ML-KEM-768 and
X25519, the whole stream encrypted to the server); a server with `decryption` set takes no client
without it. The value is Xray's client string, as `xray vlessenc` prints it and panels put it into
the link: `mlkem768x25519plus.<native|xorpub|random>.<1rtt|0rtt>[.<padding>…].<key>[.<key>…]`.
Empty or `none`: no encryption. A string Xray would not take fails the start. Since r14.

```json
{ "type": "vless", "server": "192.0.2.1", "server_port": 443, "uuid": "…", "flow": "xtls-rprx-vision",
  "encryption": "mlkem768x25519plus.native.0rtt.<key>", "tls": { "enabled": true, "server_name": "example.com" } }
```

`0rtt` sends data at once on a ticket of the first exchange, `1rtt` makes a full exchange each time.
A key is base64url of 32 bytes (X25519) or 1184 bytes (ML-KEM-768); several keys make a chain;
padding segments, `probability-from-to` such as `100-111-1111` (lengths and pauses in turn), whose
pauses add up to 10 s at most. With `encryption`,
`flow: xtls-rprx-vision` works over any transport and without TLS (an Xray server accepts `flow`
over XHTTP only with VLESS Encryption). AES-GCM with hardware AES, otherwise ChaCha20-Poly1305; a silent server ends the
handshake in 15 s. No server side; no name in the `Features:` line.

### tls.spoof with REALITY

The TLS options `spoof` and `spoof_method` of sing-box 1.14 (and the route option `tls_spoof`) send a
forged ClientHello with the name from `spoof` before the real one, made so that the server drops it
(`spoof_method`: `wrong-sequence` by default, `wrong-checksum`, `wrong-ack`, `wrong-md5`,
`wrong-timestamp`). Here they also work with REALITY, which upstream refuses, and the forged packet
leaves the way the connection goes (mark, interface, source address, TTL). Since r13.

```json
"tls": { "enabled": true, "server_name": "example.com", "spoof": "allowed.example.net",
  "utls": { "enabled": true, "fingerprint": "chrome" }, "reality": { "enabled": true, "public_key": "…", "short_id": "…" } }
```

Limits: root (`CAP_NET_RAW`, `CAP_NET_ADMIN`). Only a connection straight to the TLS server: a
`detour` to a proxy outbound is a configuration error (to `direct` it works); not with
`tcp_fast_open` or a transport of several streams. `wrong-timestamp` needs TCP timestamps,
`wrong-ack` a server kernel 6.7 or a stable one since December 2023. Put in `spoof` a name the filter lets through (one on its whitelist); a name not on the list
did not help.
On one provider (2026-10-08) that cuts a connection after 25 packets unless the first ClientHello has
a whitelisted name, a 200 KB download failed in 8 of 8 runs without `spoof` and passed in 21 of 21
with it (all methods but `wrong-checksum`, which did not help).

### uTLS fingerprints

```json
"tls": { "enabled": true, "utls": { "enabled": true, "fingerprint": "edge159" } }
```

Since r34 the fingerprints send the hellos of the browsers of December 2026, recorded from Chrome
159, Edge 159 and Firefox 162:

| `fingerprint` | The ClientHello |
|---|---|
| `chrome` (also empty, and the old `chrome_*` names) | Chrome 155, which Chrome 155 to 159 send and Xray-core 26.11.9 sends for `chrome` (r33: Chrome 133) |
| `edge159` | Edge 159: Chrome 155's hello without `trust_anchors`; a name of this engine only, also in links (`fp=edge159`) |
| `firefox` | Firefox 162 (r33: the Firefox 148 of uTLS); its GREASE ECH key is random bytes, as Firefox sends it |
| `edge` | Edge 85, as Xray-core means `fp=edge`: no X25519MLKEM768 key share, which some servers given with `fp=edge` refuse |
| `safari` | Safari 26.3, as Xray-core |
| `random` | one of Chrome 155, Firefox 162 and Safari 26.3, drawn at the start; since r35 one of the first two on a CPU without AES hardware |
| `randomized` | a hello of no browser, put together by uTLS at the start |

`chrome` and `edge159` shuffle their extensions on every connection with every order equally likely, as
Chrome does; the shuffle of uTLS, which Xray-core and stock sing-box use, puts the server name first in
11.0 % of its hellos against 5.9 % with Chrome. On a CPU without AES hardware they, `edge`, `firefox` and
`randomized` put ChaCha20-Poly1305 first: [cipher order](#cipher-order-of-chrome-and-edge). uTLS comes
from a copy in which `firefox` completes with a server that picks its P-256 key share and `safari` with a
server that sends its certificate's OCSP and SCT in BoringSSL's order (r34). Chrome offers ML-DSA
signatures, which uTLS cannot verify: a server with only an ML-DSA certificate fails the handshake.
Since r36 an upload begins with full TLS records, as with every browser, and behind the hellos of the Chrome family (`chrome`,
`edge159`, `edge`) a connection ends without the TLS message that Chrome does not send; `firefox`, `safari` and `randomized` send it.

### uTLS fingerprint fallback

Off by default; on for the whole configuration with:

```json
"experimental": { "utls_fallback": { "enabled": true } }
```

A TLS or REALITY client with a uTLS fingerprint then watches its handshake. When the ClientHello is
not acknowledged after two retransmissions (about a second on a 50 ms path, 5 s at most) and the
server has sent nothing, it gives the connection up and connects again: with the same candidate
once more if it is the first or has worked on this path, otherwise with the next one. The key share
of the table is X25519MLKEM768, which makes the hello of a current browser two packets long:

| `fingerprint` | Candidates, in their order |
|---|---|
| `chrome`, `firefox`, `edge159`, `random` (since r35) | as it is, with the key share, as the browser sends it; without the key share; `firefox` |
| `safari`, a `random` that has drawn Safari, `randomized` (up to r34 all but the next row) | without the key share; `firefox`; as it is |
| `edge`, `ios`, `qq`, `360`, `android` (they have no key share) | as it is; `firefox` |

With REALITY on a CPU without AES hardware, where the hello puts ChaCha20-Poly1305 first ([cipher
order](#cipher-order-of-chrome-and-edge)), the servers of some versions refuse it, and the candidates
are, since r35:

| `fingerprint` | Candidates, in their order |
|---|---|
| `chrome`, `firefox`, `edge159`, `random` | as it is; without the key share, for the older servers (session ID sealed with ChaCha20-Poly1305); without the key share; without it, AES-GCM first |
| `randomized` | without the key share; `firefox`; without the key share, for the older servers; without it, AES-GCM first |
| `edge` | as it is; for the older servers; `edge159`; AES-GCM first |
| `safari` | without the key share; `firefox`; `firefox` with AES-GCM first |
| `ios`, `qq` | as above, then `firefox` with AES-GCM first |

The names in the log and in `cache.db` say the order: `… (ChaCha20-Poly1305 first)`,
`… (ChaCha20-Poly1305 first, session ID sealed with it)`, `… (AES-GCM first)`. A choice kept by r33 or
r34 on such a CPU has none, and the server is searched again, once.

The full hello goes first since r35: up to r34 the fallback began without the key share, as no current
browser does. A REALITY server since Xray-core 26.9.8 takes it at once. One of Xray-core 25.4.30 and
older whose target takes X25519MLKEM768 refuses it: one handshake more (at most two on a CPU without AES
hardware), once, since the choice is kept. A path that drops every large hello costs 1.7 s, once
(container). The name of a later candidate in `cache.db` ends in ` after <the first>`, so a server chosen
for by r33 or r34 is searched again, once.

`safari` and `randomized` do not begin with the full hello, because it freezes a server when many
connections are made at once: that of Safari 26.3 did so in 4 of 4 bursts from a GL-MT6000 router behind a
Russian provider (December 2026), where those of Chrome 155, Firefox 162 and Edge 159 did in none; with that
of `randomized` none of 70 connections got through (October 2026). Their hellos without the key share were
in no such test. The full one is still the last candidate where the first table applies, but a start never
takes it from `cache.db`. With the fallback off `safari` sends it at once: use another fingerprint there.

The first candidate answered is kept for the server for 24 hours, in `cache.db` when the cache file
is on. A REALITY server that answers a hello as a stranger's moves the fallback on at once. When no
candidate is answered, the fallback rests 30 s (doubling, up to 10 minutes). `fingerprints` in the
section is accepted and not used. Feature name `tls.utls-fallback`. Since r13; `cache.db` since r17.

Limits: Linux; a TCP connection sing-box opens itself (not through a `detour` to a proxy outbound;
not hysteria2, tuic, shadowtls; not with `tcp_fast_open`, kTLS or ECH from DNS); only a ClientHello
dropped silently. After 24 hours one connection tries the first candidate again, with REALITY also
those between it and the kept one when it is refused; if they do not get through, the kept one stays
for another day. Other connections to a server wait up to 5 s while the first tries candidates. On
a path that freezes bursts of `chrome` ClientHellos (r17, REALITY, Xray 26.6.27), of 20 requests at
once 0 passed with `chrome` alone and 18–20 with the fallback.

### Cipher order of chrome and edge

```json
"tls": { "enabled": true, "utls": { "enabled": true, "fingerprint": "chrome", "cipher_order": "aes_first" } }
```

A server takes the first cipher suite of the client that it supports. The Client Hello uTLS has
for Chrome and Edge is the one of a desktop, with AES-GCM first, and a CPU without the AES
instructions (MT7621 and other MIPS, 32-bit ARM, arm64 without the crypto extensions) runs AES-GCM
in software at about half the speed of ChaCha20-Poly1305. Chrome itself sends another hello on such
a device: BoringSSL puts ChaCha20-Poly1305 first among the TLS 1.3 suites and among the ECDHE suites
of TLS 1.2, and takes it for the GREASE ECH extension. Since r31 the fingerprints `chrome` and
`edge` do the same, by the CPU the engine runs on (`edge159` too, since r34). The hello is a genuine
one of Chrome, and a rarer one than a desktop's: Chrome 159 and Edge 159 on an emulated x86-64 CPU
without AES-NI sent exactly the hello of `chrome` and `edge159` with ChaCha20 first, field for field.
Since r35 `firefox` puts it first among the TLS 1.3 suites, as Firefox's source has it for 32-bit ARM
(read, not recorded), and `randomized` among all of its suites. `safari`, `ios` and `qq` have one order on
every CPU.

| `cipher_order` | The hello of `chrome`, `edge159`, `edge`, `firefox` and `randomized` |
|---|---|
| `auto` (the default) | by the CPU: ChaCha20 first without AES hardware, with TLS and (since r35 always) with REALITY |
| `aes_first` | as on a CPU with AES hardware, whatever the CPU: for Chrome and Edge the hello of before r31 |
| `chacha20_first` | as on a CPU without AES hardware, whatever the CPU |

With REALITY the cipher is the one the target site takes of the hello, and the REALITY server has to go on
with it. The server knows its client by the session ID of the hello, which is sealed with a cipher too.
The servers of Xray-core 1.8.3 to 25.4.30 and of sing-box 1.12.0 to 1.12.9 open it with ChaCha20-Poly1305
when the hello puts that first; all others, older and newer, open it with AES-GCM whatever the hello is.
Up to r34 the engine sealed it with AES-GCM alone, and those servers refused a hello with ChaCha20 first;
`auto` therefore kept AES-GCM first with REALITY up to r33, and in r34 unless the fingerprint fallback was
on. Since r35 the client tries both seals, and AES-GCM first at the end, also without the fallback and
through a `detour`; it keeps what the server took. So a server costs up to two refused handshakes, once.
With the fallback on, clients with ChaCha20 first reached the servers of all 13 releases of Xray-core and
sing-box tried in containers. With kTLS and with the credentials of gRPC (a build with the full gRPC
library) nothing goes on after a refusal, and `auto` keeps AES-GCM first for REALITY there.

On an MT7621 a REALITY download without flow came to 2.85 MB/s with ChaCha20-Poly1305 against 1.84 MB/s
with AES-128-GCM, at 469 against 714 s of engine CPU a GB. A link may set the option:
`sb.tls.utls.cipher_order`.

### fragment and record_fragment with REALITY

The TLS options `fragment` (the ClientHello in several TCP segments) and `record_fragment` (in
several TLS records) act on a REALITY client too; upstream accepts them there and does nothing. The
server reassembles the same ClientHello, and REALITY verifies it. podkop-experimental offers
`"record_fragment": true` against a freeze by fingerprint: on such a path 0 of 15 connections passed
without it, 15 of 15 with it. Since r24.

### finalmask

Xray's fragment mask (`finalmask` of Xray-core, type `fragment`) as a dial option of an outbound:
it cuts what the outbound writes to the TCP connections it opens itself, beneath TLS, REALITY and
every transport. Feature name `dialer.finalmask`. Since r28.

```json
"finalmask": {"tcp": [
  {"type": "fragment", "packets": "tlshello", "length": "11-24", "delay": "0"},
  {"type": "fragment", "packets": "1-1", "length": "100-200", "max_split": "2"}
]}
```

| Field | Notes |
|---|---|
| `type` | only `fragment`; another type fails `sing-box check` (Xray's other masks need the server) |
| `packets` | `tlshello`: the first write, when it is a whole ClientHello record, cut into TLS records; `N-M` (from 1): writes N to M cut into pieces; empty: every write |
| `length`, `lengths` | the size of a record or piece, a range such as `"11-24"`, drawn as Xray draws it (11 to 23); `lengths`: a range for each piece, the last for the rest |
| `delay`, `delays` | milliseconds after each piece; with `tlshello` a single delay of `0` sends the records in one write, anything else a write per record |
| `max_split` | at most this many pieces, the last one taking the rest |

Masks in a list are chained as in Xray: the first one takes the writes first, the last one is next
to the socket (since r30; r28 and r29 read the list the other way round, so a list of two masks
written for them must be reversed). Above, the ClientHello is cut into records, and the write of
those records into two TCP pieces, the first of 100–200 bytes. On two ISPs that drop the
ClientHello of some servers this form passed 165 of 168 times; `tlshello` alone in one write was
dropped whenever the hello fits one packet (the 508 bytes of `edge` and `ios`), and a write per
record never passed. A pause ends when the connection closes or at its write deadline. With a
`detour` the outbound opens no connection of its own and the mask does nothing; UDP and QUIC are
not touched.

### Certificate pin and other names

`tls.certificate_sha256` (from sing-box 1.15; since r28) pins the SHA-256 of the server's
certificate, base64, a list. A pinned leaf is taken without the roots, a self-signed one too. A
pinned CA of the chain above the leaf, as Xray's `pinnedPeerCertSha256` takes it, becomes the only
root, and the chain is verified to it by name. Not together with `certificate` or
`certificate_path`. For an inbound with TLS, `tls.client_certificate_sha256` names the clients' certificates the same
way; since r35 it asks for one by itself, before only with `client_authentication` beside it.

`tls.certificate_server_name` (since r28): the names the certificate is verified by, in place of
`server_name`, which is still sent (Xray's `verifyPeerCertByName`): a server reached by one name
with a certificate for another. With a pinned CA the names verify the chain to it. Refused with
`insecure`; not with REALITY, naive, or the apple and windows engines. Feature names
`tls.certificate_sha256` and `tls.certificate_server_name`.

```json
"tls": { "enabled": true, "server_name": "cdn.example.com", "certificate_server_name": ["origin.example.com"] }
```

### block outbound

`block` is in `podkop-engine` too (since r19) and can be a [urltest fallback](#fallbacks) (since
r20). A connection it refuses is logged at debug, as one the `reject` action refuses; its own line
`blocked connection to …` stays at info.

### Tor

An outbound of `podkop-engine-full`; the program `tor` is a package of its own. Since r35 sing-box starts
without waiting for tor: a connection through the outbound waits up to 5 s for it, then fails with the
reason, and never goes another way. A tor that ends or does not start is started again after 5 s, then after
twice as long each time, up to a minute. tor ends with sing-box, also when sing-box is killed.

The options of the outbound could start any program as the user of sing-box, root on a router, and an
outbound may come from a subscription. Since r35 an outbound stays closed if it has:

- an `executable_path` to a program that is not named `tor`;
- any `extra_args`;
- in `torrc`: a `ClientTransportPlugin` or `ServerTransportPlugin` that starts a program (**bridges** such
  as obfs4), what lets others control tor (`ControlPort`, `ControlSocket`, `HashedControlPassword`,
  `CookieAuthentication`), or a `Log` to a file.

Then tor is not started, and every connection through the outbound fails with the reason and goes no other
way; a [urltest](#url-test-groups-urltest) group has it as a server that fails. A warning at the start and in
`sing-box check` names the outbound and what is not permitted. The configuration is valid, and all other
outbounds and rules work. Only what goes through the closed outbound stops with it: if podkop downloads its
lists through that rule ("Download Lists via Proxy/VPN"), the lists of the other rules do not come, and the
names in a missing list go directly.

Whoever uses such an outbound on purpose has to permit it once. It then holds for every Tor outbound of the
configuration, so do it only if you trust all of them.

- With podkop 0.7.24, which cannot write the option of sing-box, in `/etc/config/sing-box`:

  ```sh
  uci set sing-box.main.tor_unrestricted=1
  uci commit sing-box; service podkop restart     # without podkop: service sing-box restart
  ```

  The init script gives sing-box `SING_BOX_TOR_UNRESTRICTED=1`. `sing-box check` in a shell does not get it
  and still warns.
- In a configuration of your own: `"experimental": { "tor_unrestricted": true }`.
- podkop-exp has a setting of its own (from 0.8.29 on).

No other program is started without this permission, and that is all it promises: other options of `torrc` by
which tor writes files are not refused.

### SSH

An outbound of `podkop-engine-full`. All its connections go through one SSH connection. Since r35:

- A server that has fallen silent is left after 30 s, 15 s for the first connection after a rest, and the
  next connection logs in again; up to r34 everything through it stood still for about 16 minutes
  (container). A server that is only slow, looking up a name for example, is given up to 330 s; behind a
  `detour` the limit is 45 s.
- A connection through the server that is not open after 20 s is given up.
- Without `host_key` any server is taken, and whoever stands on the way gets the password. The log now says
  so once for each key, with the line to put into the configuration.
- With `host_key` and without `host_key_algorithms` the server is asked for the types of the keys you
  gave. Before, a server with several keys showed its ECDSA key and was refused when you had given another.
- Without `cipher`, ChaCha20-Poly1305 is asked for first on a CPU without AES hardware.

### NaiveProxy

An outbound of `podkop-engine-full`, on some architectures. Its downloads share one connection to the
server, which sends a part of each before anybody reads it. Since r35 that part follows the memory the
system can give when the outbound is made (the log names it at the start):

| Memory available | Window of the connection | Window of a download |
|---|---|---|
| up to 512 MiB | half of it, 8 to 64 MiB | 1 to 4 MiB |
| 512 MiB to 1 GiB | an eighth of it | 4 to 8 MiB |
| 1 GiB and more | 128 MiB | 8 MiB |

Up to r34 it was 128 and 64 MiB on every device: on a VM with 256 MB of memory three paused downloads took
146 MB, and nothing else got through; now they take 17 MB, and everything does. When paused downloads take
up so much of the window that the others would stop, the one unread longest is closed, with a warning in
the log; the player asks for the rest again. `stream_receive_window` sets the window of the connection by
hand, half of the available memory at most. Over QUIC the windows are Chrome's, 15 and 6 MiB.
`insecure_concurrency` is 4 at most, more is lowered with a warning: each connection is a network stack of
its own.

### AnyTLS

An outbound of `podkop-engine-full`. An AnyTLS server tells its clients how much padding to send. Since r35
a scheme can no longer end the engine or take its memory, and a session with more than 1 MiB of padding is
closed with an error. The common scheme sends about 10 KB.

## URL test groups (urltest)

Options this build adds to an outbound of type `urltest`:

| Option | Default | Since |
|---|---|---|
| `fallbacks` | — | r10; a group of fallbacks alone since r20 |
| `download_url` | `SING_BOX_URLTEST_DOWNLOAD_URL` | r10 |
| `urls` | `url` | r24 |
| `mode` | `fastest` | r24 |
| `loss_url` | — (required by `loss` and `balance`) | r24 |
| `loss_interval` | `30m` (at least `1m`) | r24 |
| `loss_threshold` | `1` (percent) | r24 |
| `balance_size` | `3` (1 to 16) | r24 |
| `balance_idle` | `5m` | r24 |
| `udp_test` | — (the UDP of the members is not judged) | r31 |

### Fallbacks

```json
{ "type": "urltest", "tag": "auto", "outbounds": ["vps-1", "vps-2"], "fallbacks": ["backup-vps", "block-out"] }
```

While any of `outbounds` passes its test, the group chooses among them as usual, even when a fallback
is faster. When none passes (no result, or the download check stopped), it takes the first fallback
in list order that has a result, and goes back as soon as a main member passes. A `block` fallback
is not tested and refuses at once; while it is chosen, rounds come after 30 s, then twice as late,
up to the interval. Before the first round after a start or a hot swap ends, no fallback is taken.
`outbounds` may be left out (since r20). A tag cannot be in both lists. The Clash API `/proxies`
ends `all` with them and, since r21, lists them in `fallbacks`. Feature name `urltest.fallbacks`.

Since r31 a group that is on a fallback because none of its `outbounds` answers does not wait for
those rounds while connections still come to it: it tests the outbounds one at a time, the one it
used last first, and takes the first that answers at once (a round of all follows). Two tests begin
2 s apart at least, and up to 15 s apart when they fail sooner than that; without a connection since
the last test they stop. This is what cuts the time a rule refuses, or goes past the proxy, after
an outage of the line that the system does not report (the link is up, the network behind it is
not). The fallback itself stays: the engine cannot tell such an outage from servers that are all
down.

Since r33 the group also closes the connections it left where they should not stay; a new choice
moves only the connections made after it. The same rules hold for every kind of member (a server, a
`direct` outbound, a group used as a member) and for TCP and UDP alike; `block` and `dns` members are
passed over. They need the records of connections, which the Clash API keeps.

- When the group leaves a member whose test failed, what is still open through that member and has
  received nothing since it stopped answering is closed. A connection that still receives is left
  alone. Before, a `direct` member and a group were passed over: the UDP flow of a tunnel, which its
  keepalive keeps open, stayed on a dead `direct` member while the group was on its fallback.
- When the choice comes up the order of the group, back from the fallbacks to the `outbounds`, or
  from a fallback to one before it in the list, what is open through the fallbacks after the new
  choice is closed at the end of the next round, whether it receives or not, unless the choice went
  down again in between; only the network whose choice moved. With an `interval` of 1m that is about
  1 minute after the move. Before, such a connection stayed on the fallback for as long as it lived.
- Only what this group took through the member is closed, found by the chain of outbounds of each
  connection: the connections other groups took through the same outbound stay.
- A group that carries connections is not idle: its rounds go on past `idle_timeout` while a
  connection made through it is open.

### Download check

A server behind a DPI that freezes connections after about 16 KB passes a URL test of a few hundred
bytes. So before switching to a member the group downloads 64 KiB through it; a member whose download
stops is passed over until its next test result; with no other member a frozen one is taken. Cost:
64 KiB a switch. The group's `download_url` wins over
`urltest_download_url`: `""` turns the check off, a URL turns it on even with
`urltest_download_check=0`; the body must be 64 KiB or more. Feature name `urltest.download_url`.
Since r8; the option of the group since r10.

Since r31 the member in use is tested as well when its connections show the freeze: three that
ended after 4–48 KB received with no end from the server, in different 2 s, and none that carried
more since (the box has to keep the records of connections: the Clash API). A download that stops
freezes it, and the group leaves it. A member that stays frozen is tested after 1, 3, then 7
rounds, and the test runs on its own, not inside the selection.

Since r31 the test also tells a throttled download: operators that do not freeze a connection may
slow it to 2–20 KB/s after its first 10–20 KB. A member whose 64 KiB came whole and took 2.2 s or
more from the request (the bytes after the first 20 KiB at 20 KB/s or less) is held as a frozen
one, with one difference: it carries connections, so it is passed over only while another outbound
is neither frozen nor throttled, and no fallback is taken in its place. The time is taken from the
request, because the bytes come in whole pieces of up to 16 KiB and the moment the first 20 KiB
are in is seen up to a second late; a download that is slow from its first byte is so taken for
throttled up to 30 KB/s. The time and the speed are kept with the result of the test
(`urltest.DownloadResult`).

### Several URLs, median, retry

```json
{ "type": "urltest", "tag": "auto", "outbounds": ["a", "b"],
  "urls": ["https://check-1.example.com/generate_204", "https://check-2.example.com/generate_204"] }
```

One URL a round, in turn, chosen by the clock, so all groups of the process use the same URL in a
round. A member's delay is the median of the last rounds (as many as URLs). A member that did not
answer the URL of the round is tested again with the URL that answered through it last time: it is
down when two URLs fail. With `urls`, `url` is not used. Since r24.

Since r31 the member the group uses is compared by the least of its medians of the last 5 minutes,
or by its last median when that is less; the other members by their last median, with the same
`tolerance`. A long download through the member fills a queue that its own tests wait in and the
tests of the others do not, and the group used to switch back and forth for as long as the download
lasted (on a VM at podkop's cadence 4 times in 15 minutes, the first after 4 minutes). With the
window it held still for the first 5 minutes of a download; after that the member stays only while
its loaded delay is within the `tolerance` of the others' (on the VM: with the queue of the member's
own egress 0 and 2 switches in two runs, the first 9 minutes in; with a queue downstream of the
server, which the median alone sat out, 2 switches in one of two runs, the first 7 minutes in). This
holds at an `interval` of a minute or less: at 3 minutes the window keeps one loaded round of two,
at 5 minutes none. The price: a member in use that really became slower is left up to 5 minutes
later (on the VM 415 s after its delay rose instead of 175 s); one that stops answering is left at
once.

A delay test through the Clash API (`/proxies/{name}/delay`) keeps an `http://` URL that a URL test
group holding the outbound, itself or through a group in it, tests with; the delay test of a group
that is no URL test group (`/group/{name}/delay` of a selector) does so member by member (since
r34). Any other `http://` URL is replaced by the default URL, as upstream does for the plain-HTTP
default of a dashboard. Before, a test by hand of a member of a group with `http://` URLs measured
the default URL, and a member that reached the group's sites but not the default one was left until
the next round.

Since r35 such a test that fails takes nothing away from the member: the URL of a dashboard may be blocked
where those of the group are not. The group tests the member itself, or its next round does, and only
that counts. A server that really died loses its result up to about 30 s later.

All groups share one tester (since r24): a test another group waits for is not repeated, and tests
through the same first server start 2 s apart. At most 4 URL tests run at once in the process (since
r20; the wait is not part of the timeout), and one loss probe. Since r35 a group does not leave the member it
uses for a result of another that is older by more than an interval, and a member that has a result
again is back in the next round (r34 could pass it over for up to 7 rounds).

### UDP of the members

```json
{ "type": "urltest", "tag": "auto", "outbounds": ["a", "b"], "udp_test": ["1.1.1.1:53", "8.8.8.8:53"] }
```

The members are tested over TCP, and without this option the choice for UDP is the choice for TCP.
A member whose TCP works and whose UDP does not get through (a Shadowsocks server behind a firewall
that passes TCP only, a proxy with its UDP relay off, UDP to the server filtered on the way) then
carries the UDP of the group, QUIC, calls and games, for as long as it is chosen: a packet
connection through it opens without an error, and nothing comes back.

With `udp_test` (DNS servers as `host:port`, since r31) the group judges the UDP of each member the
way it judges TCP: the traffic gives a suspicion, a test decides.

- Three packets written through the member by flows that have had nothing back for one
  retransmission timeout of the member, after the last packet that came back through it, are a
  suspicion. They may all go to one destination from one socket: a game, a call.
- The test asks every server of the list a DNS question over UDP through the member, again every
  retransmission timeout, for 15 s at most. Any DNS answer passes. Traffic that is never answered
  (the peers of BitTorrent) is a suspicion too; after a test that passed the next waits twice as
  long each time, up to an interval.
- A member that failed is passed over by the choice for UDP (and by the UDP of a balance) while
  another outbound's UDP gets through; TCP is untouched. It is tested again after a round, then 1,
  3 and 7 rounds later each time it fails, while the group carries UDP. When no outbound is left,
  UDP goes by the choice for TCP. The warning in the log names the outbounds the UDP goes on through
  (since r35).
- Since r34, once for each failed test, the UDP connections through the member that have received
  nothing since the test began (15 s before its verdict) are closed, and the device's next datagram
  goes by the choice for UDP. Before, only new UDP connections moved, and a flow kept open by a
  tunnel's keepalive (WireGuard, AmneziaWG) stayed on the member for as long as the device sent (on
  a VM 430 s without an answer; with r34 it was answered through the other server 26 s after the
  member's UDP was cut). A connection that still receives stays, TCP is untouched, and nothing is
  closed while the choice for UDP is itself a member whose UDP is down. A false verdict (DNS on
  53/udp filtered at one exit while its other UDP works) therefore also moves that server's UDP
  flows that were silent for those 15 s, an idle tunnel or a call on hold, to another server and
  its exit address.

Name two servers: one of them out of reach of a member is then not taken for its UDP down. The
verdict is kept with the test results of the member (`urltest.UDPResult`).

### Modes loss and balance

```json
{ "type": "urltest", "tag": "auto", "outbounds": ["a", "b", "c"], "mode": "balance",
  "loss_url": "https://speed.cloudflare.com/__down?bytes=1048576", "balance_size": 2 }
```

- `loss`: delays weighed by the loss of the members. Every `loss_interval` the member in use and
  the three best others download 256 KiB from `loss_url`; a member the group would switch to without a
  fresh count first downloads 1 MiB in the background. Loss that all counted members show is the
  line's and moves nothing. On the stand a page cost 59 + 4.85·RTT + p·(155 + 1.2·RTT) ms (RTT in ms,
  p the loss in percent): 0.8 % at 20 ms costs what a clean member at 50 ms does (a member over TCP; a hysteria2 or tuic
  member pays much less at short RTTs: 1 % costs ×1.03 at 20 ms, ×1.44 at 100 ms).
- `balance`: connections are spread by source address over at most `balance_size` best members
  (within `tolerance`, loss not above `loss_threshold`). A device stays on its member, leaves it at
  once when it fails, and is spread again after `balance_idle` without connections. A device is a source
  address: one with several IPv6 addresses counts as several. From r31 to r35 all devices got one and the
  same member; since r36 each has its own again, and members whose tags differ only at the end (NL-1, NL-2)
  get even shares. With `udp_test`, while the UDP of its member does not get through, the UDP of a device goes by
  another member of the balance and its TCP stays (since r36 for a device in use too).

The probes run while the group carries connections (since r29): a group that is the fallback of
another downloads nothing while the outbounds of that group answer. Its first choice goes by delay.
The members it then probes and has no count of (the one in use and three others; in a balance those
in it and two more) are each probed with 1 MiB once, one at a time, so loss decides within seconds;
after that with 256 KiB every `loss_interval`. A member has one such probe in a `loss_interval` at
most, and counts are kept for 24 hours. `idle_timeout` after the last connection the probes stop: a
shorter `idle_timeout` (at least `interval`) on a fallback group stops them sooner once the group
above has its outbounds back. A group that was idle tests its members at its first connection.

A balance rests while the group carries no connections: it goes by its one choice, as `fastest`. The
first connection after that is spread at once, by the delays; the download tests of the members run
from then, and a member that fails one leaves the balance. A member that passed it within the
`loss_interval` is not tested again. `/proxies` shows no `balance` while it rests, an empty one when
no member is in it.

`loss_url` should serve 1 MiB or more. The probe counts the lost segments of its own TCP connection
(packet socket, root). A hysteria2 or tuic member is counted by its QUIC packets (since r27; since r36 without those that
the engine threw away itself because the router was too slow) when
`loss_url` takes a `bytes` parameter or HTTP Range; otherwise it goes by delay, as a member over a
multiplexed transport does. The Clash API `/proxies` shows `mode`, `balance` and each member's `loss`
over 1–24 hours. Since r24.

## DNS

### Fallback to the provider's DNS

Turned on by `SING_BOX_DNS_FALLBACK` (option `dns_fallback`, with podkop installed). It covers a
server sing-box reaches through a plain socket (no `detour` or a `detour` to `direct`; no
`bind_interface`, `routing_mark`, bind address, netns) at a public address or a domain name; servers
behind a proxy or a group, the VPN sections of podkop and local or private resolvers are left alone.
Since r4 (1.14: r5).

- No answer in 3.5 s, a refused or reset connection, a TLS or HTTP error, or SERVFAIL: the query is
  asked of the provider's DNS (netifd, over ubus); its answers live 60 s at most. Two failures in a
  row (not SERVFAIL) set the server aside, tested by a copy of a query after 30 s, up to every 5
  minutes. A provider that fails twice turns the fallback off for that server for a minute.
- Since r33 a server given by name whose own name did not resolve has failed, whatever response
  code that lookup ended with, and the query goes to the provider's DNS. Before, the code of the
  lookup (NXDOMAIN from a resolver that blocks the name of a public DoH server, for one) was sent
  to the device as the answer to its own question.
- The provider's servers: of the device sing-box binds to (`auto_detect_interface`,
  `default_interface`); without binding (since r16), of every uplink with a default route, not a
  tunnel, each asked through its uplink. With mwan3 such a socket needs an `ip rule` before mwan3's
  rules that sends it to the main table; podkop-experimental adds one.
- The log tells at warn (since r14): `server <tag> falls back to provider DNS when it fails` or
  `no provider DNS fallback for server <tag>: <reason>`.

### Group of servers and the provider's DNS

Two DNS server types (since r21):

```json
"servers": [
  { "type": "https", "tag": "dns-1", "server": "dns.example.com" },
  { "type": "provider", "tag": "dns-2" },
  { "type": "udp", "tag": "dns-3", "server": "192.0.2.53" },
  { "type": "group", "tag": "dns-server", "servers": ["dns-1", "dns-2", "dns-3"], "strategy": "order" }
]
```

- `provider` (no options) asks the provider's DNS the way the fallback does; when the router knows
  none, the query fails at once.
- `group` asks its `servers` (not `group`, `fakeip` or `hosts`). `strategy`: `order` (default) in
  list order; `fastest` the fastest by smoothed time first, measuring the others with background
  copies. NOERROR and NXDOMAIN are answers; other codes move to the next member. A member given by
  name whose own name did not resolve has failed, whatever the response code of that lookup (since
  r33; before, an NXDOMAIN for the member's name was passed on as the answer to the query).
- An attempt waits 4 smoothed times of the member, 1.5 to 3 s (3 s unmeasured); the last one only the
  query's deadline. After a timeout with more than one member left, the rest are asked together
  (since r25): the first reply is taken, their order does not decide among them. Two failures in a
  row set a member aside, tested after 30 s, up to every 5 minutes.
- Since r33 an attempt that is not the last takes no more than half of the time the caller has
  left, and a member that gives no answer in that time has failed. It matters to a group that
  resolves the names of other DNS servers (`domain_resolver`): such a lookup runs inside one attempt
  of the server it is for, 3–3.5 s, and the group now reaches its second member within it (1.5 s
  with a silent first member; before, the server by name failed and was set aside for 30 s). A
  query of a device, with 10 s, is not shortened.
- With the fallback on, a group without `provider`, one of whose members would have the fallback
  alone, asks the provider when every member failed.

Closed stand, three servers of 80, 20 and 40 ms: `order` gave a median of 82 ms, `fastest` 22 ms with
copies for 0.6 % of the queries.

### ipv6_if_no_ipv4

```json
"dns": { "strategy": "ipv4_only", "ipv6_if_no_ipv4": true }
```

With `ipv4_only`, the AAAA question goes out when the A question of the same name through the same
server got a successful answer without A records: a site with IPv6 alone opens. A name with IPv4
still gets an empty AAAA, FakeIP names are not touched. sing-box's own lookups (an outbound's
server, the `resolve` action) and `ipv4_only` in a DNS rule follow the option. With the DNS cache off
each AAAA costs one more A query. Off by default; podkop-experimental turns it on. Since r17.

## Rule-sets (lists)

### Format text

```json
{ "type": "remote", "tag": "my-list", "format": "text", "url": "https://example.com/domains.txt" }
```

A local or remote list in plain text, one item a line. A domain (with a dot, or beginning with `.` or
`+.`) matches itself and its subdomains (`domain_suffix`); an IP address or CIDR matches the
destination (`ip_cidr`); `#` and `//` begin a comment. Other lines are skipped; a list without a
single item (a block page in its place) is an error. Since r15.

### Download fallbacks and paths

Two options of an HTTP client, used by the remote rule-sets that name it:

```json
"http_clients": [
  { "tag": "lists-any", "outbounds": ["direct", "proxy-1", "proxy-2"] }
],
"route": { "rule_set": [
  { "type": "remote", "tag": "my-list", "format": "binary", "url": "https://example.com/list.srs", "http_client": "lists-any" }
] }
```

- `fallback` (since r25, **deprecated since r35**: use `outbounds`, which also remembers the way that worked and
  starts the next one beside a slow one; `fallback` still works, with a warning in the log at the start,
  and a later release removes it): tags of clients of `http_clients`,
  `{ "tag": "lists", "fallback": ["via-proxy"] }`. A list that did not come through its own
  client (an error, a foreign answer, 30 s without data, not a list) is downloaded again through each
  fallback in turn, each with its own 30 s.
- `outbounds` (since r26): only on a client of `http_clients`, not with `detour` or `fallback`; the
  ways its downloads may take. For a host, the way that brought its last file goes first, then the
  first of the list, ways known to work (faster first), the unknown, and those that failed for it.
  The next way starts beside the running ones after 4 s without an answer or a 1 s pause in the body
  (3 s after the first MiB), three at most; the first answer that parses as a list wins. Times from
  1200 downloads a client (Filogic 820, MT7621, x86): the slowest working answer 3.78 s, the longest
  pause in a body 0.94 s.

### Where lists are stored

A remote list is kept in a file beside the cache file, `<path of cache.db>.rule-sets/<tag>-<hash>`,
not inside it (since r18); when the cache has moved to the temporary directory because its storage
refused a write (since r31), the lists are beside the file there, `/tmp/sing-box-cache-<euid>/`; lists of an earlier release are moved at start, and going back makes it
download them again. A 304 answer writes only the time of the check (since r16). A list over 50 MiB is
refused; lists of 1 MiB and more update one at a time. The checksum of a binary list (`.srs`) is compared since r35: a
damaged copy is downloaded again, and a local file with a wrong checksum is an error at the start.

## Sniffing: BitTorrent

The sniffer `bittorrent` (in the default set of the `sniff` action) recognises the UDP socket of a
torrent client. DHT (BEP 5) is a new packet sniffer: the client sends DHT, uTP and the UDP tracker
from one socket, and its first packet, a DHT query, decides the protocol of the socket. uTP is taken
only from a SYN, as Xray does; of 200 000 random packets of 40–1400 bytes none was taken for uTP or
DHT, and a WireGuard tunnel is not taken for uTP (since r18). Since r27.

```json
"rules": [ { "action": "sniff" }, { "protocol": "bittorrent", "outbound": "direct" } ]
```

## Programs that embed the engine

Go APIs that podkop-experimental uses; neither `config.json` nor the command line reaches them.
The two below are the larger ones; every symbol, option, variable and text such a program relies
on is in [EMBEDDING.md](EMBEDDING.md).

### Outbounds replaced while sing-box runs

```go
// package box (github.com/sagernet/sing-box)
func (s *Box) UpdateOutbounds(outbounds []option.Outbound, remove []string, limit int) (OutboundUpdate, error)
```

Builds and starts the new outbounds under their tags in the running box and takes out the tags in
`remove`. New connections go through the new objects; the old ones close when the Clash API lists no
connection through them, after 2 minutes to a day (an older connection through a shared transport —
gRPC, HTTP/2, XHTTP, QUIC, multiplex — is cut then). A replaced urltest group hands its choice over.
Refused: an outbound that stays goes through one that changes, or more than `limit` replaced
outbounds (not groups; `0`: no limit) still carry connections; a refused update changes nothing. A
`detour` (HTTP client, DNS server, XHTTP download) finds its outbound by tag at each dial. Since r19.

### Block detector

With the cache file on, the engine records for each REALITY server whether no ClientHello was
answered, whether the handshake failed after an answer, and whether the server refused the first
fallback candidate as a stranger's (Xray-core since 26.9.8), with the fingerprint in use
(`adapter.CacheFile.LoadDetectOutcome`). Connections count bytes both ways and know whether the
remote side ended the stream; the URL test history keeps the last failed test and the last download
check. Nothing of this changes a connection. Since r21. Also: `adapter.DNSGroupTransport`,
`adapter.DNSProviderTransport` (r21).

## Tools

### sing-box tools decode-link

```sh
echo 'vless://…@example.com:443?type=xhttp&security=tls&…#name' | sing-box tools decode-link --compact
```

Prints the outbound of one share link (stdin or an argument): status 0 and JSON, with `warning: …`
lines on stderr; 2 and one `error: …` line when the link cannot be used; 1 otherwise. Messages never
repeat the link. The outbound is built by the code of `sing-box check`, so what is printed this
binary accepts. Schemes: `vless`, `trojan`, `ss`, `socks` (also `socks4`, `socks4a`, `socks5`, `socks5h`), `hysteria2`/`hy2`, `tuic`,
`http`/`https`; in `podkop-engine-full` also `vmess`, `hysteria`, `anytls`, `naive+https`/`naive+quic`.
Any other option: `sb.<path>` (`sb.tls.record_fragment=1`). Since r35 a `vmess` link that names no packet
encoding gets `xudp`, as in Xray, so that one UDP socket can talk to several addresses (calls, games);
`packetEncoding=none` in the link keeps the plain form. Feature name `tools.decode-link`. Since
r11, all protocols since r13. Every parameter: [LINKS.md](LINKS.md) (in Russian).

### The Features line

```
$ sing-box version
sing-box version 1.14.4-pdk-r28
…
Features: urltest.fallbacks,urltest.download_url,transport.xhttp,tools.decode-link,tls.utls-fallback,dialer.finalmask,tls.certificate_sha256,tls.certificate_server_name
```

The last line of `sing-box version` (since r11) names what this build adds that a configuration or a
script may depend on: `urltest.fallbacks` and `urltest.download_url` (the options since r10),
`transport.xhttp`, `tools.decode-link`, since r13 `tls.utls-fallback`, and since r28
`dialer.finalmask`, `tls.certificate_sha256` and `tls.certificate_server_name`. A name is never removed
and never changes its meaning; podkop does not write an option whose name is missing. r35 and r36 add no name (`io_mode` of hysteria2 is told by the version). Options
without a name are told by the version (`-pdk-rN`).

Neither package has the API service. `podkop-engine` also has no `sing-box tools networkquality`,
`sing-box tools stun` or `sing-box schema` (since r26); `podkop-engine-full` keeps these three.

## Works without configuration

In short; details in [CHANGELOG.md](../CHANGELOG.md) and [PATCHES.md](PATCHES.md).

- REALITY as the Xray 26.9.9 client (X25519MLKEM768, version 26.3.27). The uTLS fingerprints send
  the hellos of current browsers: `chrome` Chrome 155 to 159 (as Xray-core 26.11.9), `firefox`
  Firefox 162, `edge159` Edge 159, `safari` Safari 26.3; Chrome's extension order is drawn as Chrome
  draws it (r34).
- A CPU without AES instructions: the fingerprints of Chrome, Edge and Firefox put ChaCha20-Poly1305 first,
  with TLS and with REALITY (r35).
- Downloads over TLS, REALITY, WebSocket and XHTTP reach the device in fewer, larger writes: less processor time for each MB, the
  most on routers whose processor is the limit ([figures](BENCHMARKS.md#the-protocols-over-tcp); r36).
- UDP: the sockets of `tproxy` and of the outbounds hold a burst of some 460 packets in place of 39 (r36).
- `sing-box run`: a SIGHUP with a configuration that does not start keeps the old one running (r36).
- 32-bit MIPS: ChaCha20 and Poly1305 of x/crypto are faster (ChaCha20-Poly1305 on an MT7621: 35.1
  MB/s with the mipsle assembly against 13.4 with Go code); with ChaCha20 first for REALITY, r34
  moved REALITY, XHTTP and Hysteria2 on an MT7621 at 29–75 % less engine CPU a GB than r33.
- DNS: a socket per UDP query to a server reached without a proxy; DoH and DoT hold under loss; a
  DNS server whose own name does not resolve is a server that failed, not an answer (r33).
- FakeIP: a connection to a FakeIP address whose client shows another name is matched with the rules by both names, the
  shown one and the one the address was given for (r35).
- FakeIP: the table lives in memory, `cache.db` is written in the background; after a crash no
  address goes to another domain. Going back to an earlier release or to stock sing-box keeps
  cache.db readable, but the names it knew get new addresses once.
- urltest: a member whose connections fail or stay silent is tested at once and left.
- Lists in compact structures; less memory per connection; a panic in a sniffer costs one
  connection. A uTLS fingerprint on hysteria, hysteria2 or tuic is dropped with a warning.
- REALITY: the fingerprints `android` and `360` are a configuration error, `edge`, `ios` and `qq` a
  warning (Xray-core 26.9.8+ servers refuse them; since r35 only without the fingerprint fallback); a
  `short_id` over 16 hex digits is an error.
