# Changelog

[Русский](CHANGELOG.ru.md)

Releases are tagged `v<sing-box version>-r<N>`; one revision number covers every sing-box line built
in it (`v1.13.21-r18` and `v1.14.4-r18` are one release). Each entry lists what changed against the
previous release and what it means for a user; a line is named only where a change applied to one
line. What each patch does: [docs/PATCHES.md](docs/PATCHES.md); the options: [docs/FEATURES.md](docs/FEATURES.md);
full notes and packages: [GitHub releases](https://github.com/podkop-net/podkop-engine/releases).

## r35 — not released

sing-box 1.14.10

- **tls, reality:** the uTLS fingerprint fallback (off by default, `experimental.utls_fallback`; podkop-exp turns it on) begins with the hello the browser sends, with its X25519MLKEM768 key share, for `chrome`, `firefox`, `edge159`, `safari` and `random`. Up to r34 it began without the key share, as no current browser does. A REALITY server on Xray-core 26.9.8 or newer now takes the first handshake. An old one, 25.4.30 or older, whose cover site takes X25519MLKEM768 refuses it: one handshake more, at most two without AES instructions, only the first time. Each server is searched once after the update, and each connection sends 1.2 kB more.
- **reality, tls:** on a CPU without AES instructions (MIPS, 32-bit ARM, arm64 without the crypto extensions) the fingerprints of Chrome, Edge and Firefox put ChaCha20-Poly1305 first with TLS and REALITY, with the fallback or without it and through a `detour` too; up to r34 Firefox never did, and with REALITY the others only with the fallback on. Servers on Xray-core 1.8.3 to 25.4.30 and sing-box 1.12.0 to 1.12.9 refused such a client; now it finds the hello they take and remembers it, at the price of one or two refused handshakes the first time. On an MT7621 router ChaCha20-Poly1305 brought a REALITY download from 1.84 to 2.85 MB/s (measured before this release). Nothing to configure; `utls.cipher_order` `aes_first` keeps the old order. The error of a failed REALITY verification now names what may be the cause.
- **vmess** (`podkop-engine-full`): a link that names no packet encoding gets XUDP, as in Xray and mihomo. Before, all packets of one UDP socket went to the first address it had written to, so calls and games that use several addresses did not work. This helps with Xray and sing-box servers; V2Fly servers behave as before. `packetEncoding=none` in the link keeps the old way; an outbound written by hand is not touched.
- **tor** (`podkop-engine-full`): **an outbound that would start a program other than tor is refused, and sing-box does not start with such a configuration.** That is an `executable_path` not named `tor`, any `extra_args`, and in `torrc` a transport plugin with a program (**bridges** such as obfs4), a control port, or a `Log` to a file. An outbound can come from a subscription, and these options ran any program as root. If you use them yourself, set `experimental.tor_unrestricted` to `true`; the error names the option.
- **tor** (`podkop-engine-full`): sing-box starts without waiting for tor. A tor that was slow or missing stopped the start of everything; now only its own connections fail, with the reason, and never go another way. A tor that ends is started again after 5 s, then after longer pauses, up to a minute.
- **anytls** (`podkop-engine-full`): a server chooses the padding of its clients, and a hostile one could end the whole engine, even when it was only being tested (22 of 78 runs in containers with r34, none now). The code is that of sing-box 1.15 (beta), and a session with more than 1 MiB of padding is closed. A burst of UDP no longer breaks the connection that carries the UDP.
- **ssh** (`podkop-engine-full`): a server that has fallen silent is left after 30 s and the next connection logs in again; before, everything through it stood still for about 16 minutes (in containers). A connection that is not open after 20 s is given up. Without `host_key` the log warns once for each key and gives the line to add. With `host_key` the server is asked for a key of that type; before, the right server could be refused when it had several keys. ChaCha20-Poly1305 goes first on a CPU without AES instructions.
- **naive** (`podkop-engine-full`): the receive windows follow the free memory, in place of 128 MiB on every device. On an OpenWrt VM with 256 MB three paused downloads took 146 MB and nothing else got through; now they take 17 MB and everything does. When unread downloads fill the window, the one unread longest is closed and the player asks for it again. Each server has windows of its own and nothing bounds their sum: slow downloads through several servers at once can still take more than is free. `insecure_concurrency` is 4 at most. The price on such VMs: one download takes 5 to 19 % more CPU a GB; it was 13 % slower from a server without delay, and at 50 and 100 ms as fast as before or faster, 4 % slower in one case.
- **urltest:** after an outage a group finds the server that is back much sooner. While no server had a result, a group without a working fallback (with the download check, which the package turns on) sent everything to the first of its list until the next round; now it stays with the server in use and tests one after another. On an OpenWrt VM with podkop-exp the first answer came 0.1 to 0.8 s after the server's return, with r34 after 4.8 to 56.3 s. If the server in use stays dead and another returns, the search takes some seconds, 22 s in the worst run (containers). A group on a fallback goes back at the first result of a server and does not wait for the end of the round.
- **clashapi, urltest:** one failed delay test from a dashboard no longer takes a server out of its group. The address of the dashboard may be blocked where that of the group is not, so the group tests the server itself and goes by that; a server that really died is shown as such up to about 30 s later (calculated, not measured). A group also no longer leaves the server in use for an old result of another, and the warning about UDP that does not get through says where the UDP goes on.
- **http client:** the option `fallback` of a client in `http_clients` is deprecated: use `outbounds` (since r26), which also remembers the way that worked and starts the next one beside a slow one. `fallback` works as before; each client that still has it is named in a warning at the start, and a later release removes it. podkop does not write it.
- **patches:** 95 patches. The 94 of r34 are cut again into 75 (18 went into the patch of their feature, one is gone: 0101, a test of an upstream fix), which changed no byte of the source, and 20 are new, 1001 to 1020. A number is now the name of a patch and is not used again; [docs/PATCHES.md](docs/PATCHES.md) lists the retired numbers and where their code is.
- **package** (`podkop-engine-full`): with NaiveProxy the package brings the copyright notices and licences of Chromium and of its parts, whose network code it contains: `/usr/share/licenses/podkop-engine-full/LICENSE.cronet`, 100 KB (17 KB compressed). The releases before did not carry them.
- **embedding:** one more `replace` line for a program that builds NaiveProxy, `github.com/sagernet/cronet-go => github.com/podkop-net/cronet-go v0.0.0-pdk.1`; without it that build fails with `unknown field StreamReceiveWindow`. AnyTLS needs `github.com/sagernet/sing-anytls` in place of `github.com/anytls/sing-anytls`. New: `urltestgroup.TestMember`, `RoundsRun`, `NoteTest` and `(*URLTest).ExtraRound`, `dialer.UnansweredError`, `option.TorUnrestricted` (an outbound made outside a box needs it in its context) and `option.NaiveMaxInsecureConcurrency`. The hellos of a REALITY client without AES instructions have new names in the log and in the cache file, and a choice r33 or r34 stored there is searched again, once. Nothing removed. All of it is in [docs/EMBEDDING.md](docs/EMBEDDING.md).
- **embedding:** with the full hello first, `LoadDetectOutcome` tells the configured fingerprint when that hello is in use, and the name with ` without X25519MLKEM768` when the server or the path did not take it. `DetectRefused` is set for `edge`, `ios`, `qq` and `randomized` only. The later hellos end in ` after <the first>` in the cache file.

## r34 — 2026-12-21

sing-box 1.14.10

- **upstream:** sing-box 1.14.10 (was 1.14.9; Go 1.26.12 as before): gRPC lite reads on after an empty message, a WireGuard handshake is no longer taken for BitTorrent, an IPv6 outbound connection follows `tcp_multi_path`, two fixes of the sing library (the addresses of a SOCKS5 UDP relay, closed connections no longer held by pending deadline timers), simpler transports of the HTTP client; most of the rest concerns TUN, WireGuard, Tailscale, OpenVPN, OpenConnect, USB/IP and the desktop clients, which the packages do not carry. Where 1.14.10 meets this engine's own changes they are kept: uTP is still taken only from a SYN, beside upstream's new WireGuard check, and the gRPC reader of r31 carries upstream's fix of the empty message. Two changes of 1.14.10 break configurations for whoever runs podkop-engine as their own sing-box: the rule actions `route-options` and `reject` of a route rule and `route-options` of a DNS rule refuse a field they do not know, where they ignored it before, so a configuration with a misspelled or outdated field there fails `sing-box check` and the start (podkop-exp and podkop 0.7.24 write no such field); and the CCM and OCM services are removed (neither package had them).
- **tls:** the fingerprints send the hellos of the browsers of December 2026, recorded from Chrome 159, Edge 159 and Firefox 162. `chrome` (also the empty fingerprint and the old `chrome_*` names) is the hello of Chrome 155, which Chrome 155 to 159 send and Xray-core 26.11.9 sends for `chrome` (r33: Chrome 133); it adds ML-DSA to the signature algorithms and `trust_anchors` with the IDs of the Chrome Root Store. `firefox` is Firefox 162 (r33: the Firefox 148 of uTLS, which still offered two CBC suites and the ffdhe groups and lacked `session_ticket` and `psk_key_exchange_modes`). The new `edge159` is Edge 159, Chrome's hello without `trust_anchors`, a name of this engine only (a link may give `fp=edge159`); `edge` stays Edge 85, as Xray-core means `fp=edge`, because three of the 18 working REALITY servers of provider links tried on 2026-12-17, all given with `fp=edge`, refused any hello with the X25519MLKEM768 key share. `random` draws among Chrome 155, Firefox 162 and Safari 26.3. Chrome and Edge shuffle their extensions with every order equally likely, and the shuffle of uTLS (Xray-core and stock sing-box use it too) does not: the server name stayed first in 11.0 % of its hellos against 5.9 % with Chrome, which some 350 hellos tell apart; `chrome` and `edge159` now draw the order as BoringSSL does (6.2 % in 600 hellos of r34) and pad a hello of 256 to 511 bytes to 512, as BoringSSL does. The GREASE ECH key of a Firefox hello is 32 random bytes, as Firefox sends it: the X25519 key r33 put there never has the top bit of its last byte set, which real Firefox had in 11 of 20 hellos; a Firefox connection also skips a key pair, about 0.6 ms on a Filogic 820. The hellos were compared field by field with the recordings and tried against 18 builds of Xray-core from 1.8.1 to 26.11.9 (REALITY and TLS, with and without the fallback: the results of r33). Behind the Russian DPI, on four routers on four lines, bursts of 20 and 50 connections with the hello of Chrome 133 froze the servers in 23 of 23 clean bursts on three of the lines, after which the server took no ClientHello of any kind for 4.5–5 minutes; the hellos of Chrome 155, Edge 159, Firefox 148 and Firefox 162 froze them in none of 105. Limit: Chrome offers ML-DSA signatures that uTLS cannot verify, so a server with only an ML-DSA certificate fails the handshake; none was seen.
- **tls:** uTLS comes from a copy of the engine, podkop-net/utls `v1.9.0-alpha.1-pdk.2`: metacubex/utls v1.9.0-alpha.1, the version sing-box 1.14.10 takes, with two fixes. uTLS kept the private key of the first classical key share only, and `firefox`, which sends X25519MLKEM768, X25519 and P-256 shares, could not finish with a server that picks P-256 (`tls: invalid server key share`; one of the 55 sites of the study, with r33's Firefox 148 too); the fix is refraction-networking/utls 360383f89, not in a release of uTLS yet. And uTLS hashed the server's Certificate as it encodes the parsed message again, not as it was received, so a hello that asks for both OCSP and SCT failed against a server that sends them in BoringSSL's order and does not compress its certificate with an algorithm the hello offers (`tls: invalid signature by the server certificate`): `safari`, which offers zlib only, against one.one.one.one, with r33 too. With the copy every fingerprint completed with all 55 sites (275 of 275 handshakes, with the roots of Debian and with those of OpenWrt 24.10.8). REALITY is touched by neither: its server answers with an X25519 key and a Certificate in the order uTLS writes.
- **reality:** on a CPU without AES instructions (MIPS, 32-bit ARM, arm64 without the crypto extensions) a REALITY client of the Chrome family (`chrome`, `edge159`, `edge`) puts ChaCha20-Poly1305 first while the fingerprint fallback is on (off by default; podkop-exp turns it on), under the default `utls.cipher_order` `auto`; up to r33 `auto` did so for TLS only, because a REALITY server of Xray-core 25.4.30 or older refuses a connection whose target took ChaCha20-Poly1305. The fallback now ends with the hello such a server takes. Its candidates for `chrome` and `edge159` are the hello without the X25519MLKEM768 key share with ChaCha20-Poly1305 first (Xray-core 25.5.16 to 26.9.7), the hello as configured with ChaCha20-Poly1305 first (26.9.8 and newer), `firefox` with the key share (a path whose DPI freezes `chrome` with the key share), and last the hello without the key share with AES-GCM first (25.4.30 and older); for `edge` (Edge 85, no key share) its hello with ChaCha20-Poly1305 first, then the hello of r33, AES-GCM first, which the servers given with `fp=edge` take as a rule, then `firefox`. The order is the dial's: a dial the fallback does not follow (through a detour to a proxy outbound, a configuration for kernel TLS, gRPC's credentials) sends AES-GCM first under `auto`, as r33 did; `chacha20_first` asks for ChaCha20-Poly1305 in every hello. Real browsers send the same: Chrome 159 and Edge 159 on an emulated x86-64 CPU without AES-NI sent exactly the engine's ChaCha20-first hello, field for field, for TLS and for REALITY (desktop Linux builds; Chrome for Android was not recorded). That is the hello as configured; the fallback's first candidate, without the key share, is a hello no Chrome sends, with AES or without. On an MT7621 a REALITY download without flow came to 2.85 MB/s with ChaCha20-Poly1305 against 1.84 MB/s with AES-128-GCM, at 469 against 714 s of engine CPU a GB. On the engine's REALITY stand (Xray-core 24.11.21, 25.4.30, 25.5.16, 26.7.28, 26.9.9 and 26.11.9, each in front of a target with and one without X25519MLKEM768; a mipsle client under qemu, a CPU without AES) `chrome` and `edge` connect to every server r33 connects to, directly, through a detour and after an upgrade from r33's cache file, with ChaCha20-Poly1305 wherever the server takes it on a direct dial. Limits: a choice r33 stored in the cache file keeps its meaning, AES-GCM first, until its daily recheck, which moves a server of 25.5.16 to 26.9.7 to ChaCha20-Poly1305; a router that stored `firefox` for a server of Xray-core 26.9.8 or newer (with r33, or after a DPI episode) keeps `firefox` with AES-GCM in software, because the recheck tries only the first candidate and such a server refuses it; with `fp=edge` a server of 26.9.8 or newer sees one more refused hello on the first connection; and the cases that fail, fail with r33 the same way (through a detour, which has no fallback: `chrome` against 25.4.30 or older whose target takes X25519MLKEM768, `edge` against 26.9.8 or newer).
- **small routers:** ChaCha20 and Poly1305 are faster on 32-bit MIPS, from a copy of x/crypto, podkop-net/crypto `v0.57.0-pdk.3`, which changes only mips and mipsle; every other target builds x/crypto v0.57.0 as it is. Poly1305 runs on 26-bit limbs and ChaCha20 has a quarter round the compiler inlines (on an MT7621 Poly1305 alone 20.3 → 34.9 MB/s, ChaCha20 alone 10.1 → 24.4 MB/s); on mipsle both are the assembly of Go CL 585755 (ChaCha20-Poly1305 seals 35.1 MB/s against 13.4 with that Go code); big-endian MIPS keeps the Go code. ChaCha20 has two forms, with the rotate instruction of MIPS32 release 2 and without it, chosen once from the `isa` line of `/proc/cpuinfo`; `XCRYPTO_CHACHA20_MIPS=r1` or `go` takes the form every MIPS32 CPU runs or the Go code, and the rotate form cannot be forced, because a release-1 CPU runs it without a fault and makes a wrong key stream. It applies to what uTLS and QUIC encrypt with ChaCha20-Poly1305: REALITY, TLS with a uTLS fingerprint, Hysteria2, TUIC, XHTTP over HTTP/3. With the REALITY change above, an MT7621 against r33, in two runs on the same router with the same servers (downloads of REALITY and XHTTP as a range: the path was slower in the second run): REALITY without flow 1.84 → 2.60–3.99 MB/s down and 2.13 → 4.20 MB/s up at 70–75 % less engine CPU a GB, XHTTP 1.65 → 1.96–3.15 down and 1.97 → 3.49 up at 51–64 % less, Hysteria2 1.85 → 3.17 down and 1.93 → 2.75 up at 29–52 % less; Vision, which hands a download to a plain copy once it can, changed little. ARM and x86 are unchanged (on a GL-MT6000 r34's engine CPU a GB is r33's). x/crypto's own tests and the Wycheproof vectors pass on mips and mipsle under qemu-user in every form, and the fork's CI runs them.
- **urltest:** with `udp_test`, the silent UDP connections of a member whose UDP does not get through while its TCP works are closed. Up to r33 the group only passed over such a member for new UDP connections, and a flow kept open by a tunnel's keepalive (WireGuard, AmneziaWG) stayed on it for as long as the device sent. Now, once for each failed UDP test, the UDP connections through the member that have received nothing since the test began (15 s before its verdict) are closed, and the device's next datagram goes through the choice for UDP; a connection that still receives stays, TCP is untouched, and nothing is closed while the choice for UDP is itself a member whose UDP is down. On an x86-64 OpenWrt VM with two SOCKS5 servers (the change built on r33's code, which r34 carries unchanged) a lasting UDP flow stayed with r33 on the server whose UDP was cut, 215 datagrams unanswered over 430 s; with the change it was closed at the verdict and answered through the other server 26 s after the cut, while the TCP connection stayed. By design a false verdict now costs more: a server that fails the test while its other UDP works (DNS on 53/udp filtered at that exit, say) also has the UDP flows silent for those 15 s closed, an idle WireGuard tunnel that answers only at its next handshake or a call on hold among them, and they go on through another server, with another exit address.
- **clashapi:** a delay test keeps an `http://` URL that a URL test group holding the outbound, itself or through a group in it, tests with; the delay test of a group that is no URL test group (a selector) does so for each member. Since upstream 9d32fc9bd the Clash API replaces any `http://` URL with the engine's default (a dashboard asks with a plain-HTTP default of its own), so a hand test of a member measured www.gstatic.com instead of its group's own URL: a member that reaches the group's sites but not the default one was told down, and the group, which takes the result of a hand test, left it until its next round. Any other `http://` URL is still replaced. On an OpenWrt VM with podkop 0.8.27, the hand test of a server of a rule of two servers with its own `http://` check URL asked gstatic with r33, and with the r34 engine took 5 ms with the rule's URL.
- **embedding:** two more `replace` lines that a program building the fork repeats in its `go.mod`, because a replace counts only in the main module: `github.com/metacubex/utls => github.com/podkop-net/utls v1.9.0-alpha.1-pdk.2` (without it the program builds stock uTLS: `firefox` fails against a server that picks P-256) and `golang.org/x/crypto => github.com/podkop-net/crypto v0.57.0-pdk.3` (without it 32-bit MIPS keeps the stock code). The fork requires x/crypto v0.57.0 (was v0.55.0), with x/term v0.46.0, x/text v0.42.0, x/mod v0.41.0, x/sync v0.23.0 and x/tools v0.49.0. `XCRYPTO_CHACHA20_MIPS` (`r1`, `go`) is read by the copy once at start on mipsle; the form it took is not logged. `(*urltestgroup.URLTest).TestLinks() []string`, which the Clash API reads (see clashapi). The fingerprint `edge159`. The fallback names its ChaCha20-first candidates `… (ChaCha20-Poly1305 first)` in its log lines and in the cache file, a name without it is the AES-GCM-first hello (r33's meaning), the block detector is told the fingerprint without the order as before, and the refusal line of such a candidate names both causes (a server since Xray-core 26.9.8 without the key share, or one of 25.4.30 or older with ChaCha20-Poly1305 first). A group logs `outbound <tag>: UDP does not get through: closed <n> UDP connections through it that have received nothing since` at info. From upstream: `adapter.JudgeFlow` takes the `InboundContext` in place of the inbound's tag and type, `option.CCMServiceOptions` and `OCMServiceOptions` are gone with their services, and the rule actions refuse unknown fields (see upstream). Nothing else removed.

## r33 — 2026-12-16

sing-box 1.14.9

- **urltest:** what a group leaves behind is closed, the same way for every kind of member (a server, Directly, an interface, a row of several servers) and for TCP and UDP. When the group leaves a member that stopped answering, the connections through it that have received nothing since are closed and made again through the new choice; before, a direct member and a group were passed over, so a tunnel's UDP flow, kept open by its keepalive, stayed on a dead Directly for hours while the group was on its fallback. When the group comes back up its order, from the fallbacks to its main members or from one fallback to a better one, what is still open through the worse fallbacks is closed at the end of the next round, about one check interval later, so a tunnel moves back too; a member that comes back and falls again before that round moves nothing. Only the connections this group took through the member are closed, not those of other rules through the same outbound. A group whose only traffic is one lasting connection keeps testing its members. On a VM with a check interval of 30 s, both flows moved to the fallback 24–26 s after the main way was cut and back 42–45 s after it was freed, for each kind of member; with r32 the flows through Directly and an interface stayed on the dead way, and none came back from a fallback.
- **dns:** a DNS server given by name whose own name cannot be resolved counts as a server that failed, whatever the response code of that lookup. The error of the lookup carried its response code (NXDOMAIN from a resolver that does not know the name or blocks it, SERVFAIL, REFUSED), and the DNS client, the `group` and the fallback to the provider's DNS took that code for the server's answer to the question a device had asked: the next server was not tried, the provider's DNS was not asked, and every question of every device was answered NXDOMAIN within 1–3 ms for as long as the lookup kept failing that way. Upstream sing-box 1.14.9 does the same. Now a dial to a name that did not resolve fails with the same text (`lookup <name>: NXDOMAIN`) and without the code, so a group moves on to its next member and sets the server aside, and a single server falls back to the provider's DNS. On a closed stand (an OpenWrt container on arm64, not a router), with a resolver that answers NXDOMAIN for the name of the list's DoH server, 6 of 6 questions of a device were answered by the next server of the list, the first in 2 ms, and by the provider's DNS when the list held only the server by name; with r32 none of 6 in both cases, and none of 31 over a minute with a third, unstable server in the list. Not covered: a response code that reaches a DNS server from a lookup its dialer does not make (the lookup of an ECH configuration, and the protocols that resolve their peers themselves: a Hysteria2 realm, WireGuard, Tailscale, OpenVPN, OpenConnect).
- **dns:** a `group` asked by a caller that has little time left gives every step but its last one no more than half of that time. The name of a DNS server given by name is looked up inside one attempt of whoever asked that server (3 s in a group, 3.5 s before the fallback to the provider's DNS). When the lookup went to a group of its own (`domain_resolver`), that group's first attempt took the same 3 s, both ended together, and the group never reached its second member: with a silent first member the server by name failed twice, was set aside and came back with its probe 30 s later. Now a member that gives no answer in the shortened time counts as failed and the group moves on within the caller's time, the way the fallback of a single server already splits its time. A query of a device (10 s) keeps the timeouts it had. On the same stand, with the first member of the resolving group silent, the first question of a device was answered after 1.5 s by the server by name, and so were all 61 questions of two minutes, with three different lists; with r32 the first questions were lost or took 3.0–3.9 s, the server by name answered only 30–40 s after the start, and where the list had nothing else to ask, no question was answered for the first 25 s or so (8 failed: 4 unanswered, 4 SERVFAIL). A single server by name behind a silent first source took 1.77 s to its first answer, 3.02 s with r32. Limit: after a first member that gave no answer the remaining ones are asked together and the first reply is taken (since r25), so their order does not decide among them in that step.
- **tls:** a uTLS ClientHello no longer does public-key work that it throws away. For the 32 bytes of its GREASE ECH extension, every hello of the Chrome family and of Firefox ran a whole HPKE sender setup against a dummy key; Firefox made a second X25519 key that the key of its hybrid share then replaced; and the hello without X25519MLKEM768 (the fingerprint fallback) was first made with the group, keys and all, and then rebuilt without it. The hello on the wire keeps its form: from the same random source every field but the GREASE ECH extension is the same byte for byte, and that extension keeps its layout. Building a hello on an arm64 server (not a router) takes 22 % less time for Chrome (796 → 623 µs), 40 % less for Firefox (816 → 488 µs) and 52–53 % less for the fallback hellos (801 → 376 µs); on a Filogic 820 the GREASE setup alone was 1.2 ms of the 15.3 ms the engine spends on a REALITY connection. The REALITY servers of Xray-core 24.11.21 to 26.11.9 and a TLS server on OpenSSL 3.5 take the new hellos as they took r32's, the hello without X25519MLKEM768 included (the release gate, and handshakes by key exchange group with r32 beside r33).
- **dns:** the text of an answer's records for the log is built only when the line is logged. Every answer, a cached one too, had each of its records formatted for a line at info before the logger looked at the level; at `warn`, the level podkop runs the engine at, all of it was thrown away. One cached answer of five records (arm64 server): 5.75 µs and 57 allocations before, 0.70 µs and 13 allocations now. The logged lines keep their text.
- **embedding:** `trafficcontrol.Manager.CloseThrough(group, members, network, silentSince)` replaces `CloseSilent(outbound, since)`. The error of a dial to a name that did not resolve no longer unwraps to `dns.RcodeError`; its text is unchanged (`lookup <name>: <code>`), and an error that is not a response code (a deadline, a cancellation, `dns.ErrServerSilent`) is passed on as before. `dns.RcodeError.Rcode() int`. `dns.RecordLine` (a record formatted when it is logged), beside `dns.QuestionLine`.

## r32 — 2026-12-13

sing-box 1.14.9

- **upstream:** sing-box 1.14.9 (was 1.14.7): a UDP or QUIC sniff is bounded at 16 packets under one deadline and reassembles QUIC's CRYPTO frames by their offsets, a failed dial of the HTTP/2 and gRPC lite transports no longer leaks a goroutine, the TLS fragment also cuts a ClientHello sent again after a HelloRetryRequest, tproxy writes UDP back in batches, the files of local rule-sets are watched by one watcher, an external UI archive with an entry outside its directory is refused and one of root files no longer panics. Where 1.14.9 meets this engine's own changes, they are kept: the sniff's error at its bound, the cut of a server name with an empty label, the sockets tproxy keeps for other far ends. An external UI archive of a single file at its root, refused by r31, is now unpacked as it is, as upstream does.
- **go:** Go 1.26.12 (was 1.26.8). On big-endian MIPS (ath79, lantiq, realtek) Go before 1.26.11 turned every wait on a timer into a spin (golang/go#82147): on an emulated big-endian OpenWrt (malta, qemu) r31 used 30.4–30.8 % of a core at rest and made 111,851 futex calls a minute; r32 0.10–0.25 % and 20 (r31: the binary of its package; r32: the same tags, built without cgo). Little-endian MIPS, ARM and x86 were not affected.
- **size:** `podkop-engine` and `podkop-engine-full` no longer carry D-Bus (systemd-resolved, NetworkManager, iwd, ConnMan; the Wi-Fi state comes from wpa_supplicant), the power reports of the graphical clients, the translations and the zap logger of ACME. `podkop-engine` also leaves out what podkop never configures and refuses it when the configuration is loaded, with a pointer to `podkop-engine-full`, which keeps it: the neighbor resolver (`find_neighbor`, `source_mac_address`, `source_hostname`, `neighbor_domain`), DNS records written as text, kernel TLS (`kernel_tx`, `kernel_rx`) and the port mapping of a Hysteria2 realm. The arm64 binary of `podkop-engine` is 1.5 MB smaller (0.52 MB of gzip), 1.9 MB with the port mapping of sing-quic `v0.7.2-pdk.5`.
- **small routers:** the memory guard rests while the connections are quiet: after 10 s without a byte or a new connection it reads the memory every 10 s instead of every second, and the first byte or connection wakes it. podkop, which runs this engine, used 0.37 % of a core at rest on an emulated mipsel router against 0.83 % with r31's guard, and paused downloads started after a rest were still seen within 1–2 s; memory something else takes while every connection is quiet is seen up to 10 s later.
- **embedding:** `podkop_slim` without `podkop_full` refuses the options above at load (`Router.Initialize`, the reading of DNS records, `tls.NewClientWithOptions`/`NewServerWithOptions`, the Hysteria2 outbound); with `podkop_slim` the `local` DNS server no longer asks systemd-resolved, `powerreport.Manager.Start` fails and every locale is English; `common/tls/acme_logger.go` needs `with_acme` in every build. sing-quic `v0.7.2-pdk.5` (its realm's port mapping is a stub under the same tags). From upstream: `rule.NewRuleSetUpdater` (route/rule) takes a logger, and the files of local rule-sets are watched by the updater. Nothing else removed.

## r31 — 2026-12-07

sing-box 1.14.7

- **upstream:** sing-box 1.14.7 (was 1.14.6): DNS over TCP and TLS asks again on a new connection instead of waiting on one the server dropped, a group of thousands of members starts faster, Hysteria2's Brutal counts ACKs right. Where 1.14.7 would have hurt, r30's behaviour is kept: a proxy that accepts and answers nothing still ends after 15 s, the request after a failed REALITY verification runs in the background within 2 s, a failing DNS server is still logged once with a count.
- **urltest:** servers that fail quietly are left. A server that starts to freeze connections after some 16 KB is found by the connections that end that way and left (on the stand 31 of 36 downloads passed, none with r30), a throttled one is told by the download test, and the connections left on a server that went down are closed; an unreachable server rests 1, 3, then 7 rounds; a group on its fallback takes a server back as soon as one answers; `udp_test` judges each server's UDP apart from its TCP; the download test no longer holds up the choice; the records of connections name the server they went through. A long download through the server in use no longer makes the group switch within its first 5 minutes: the server in use is compared by its best delay of the last 5 minutes, the others by their delay now. On a VM at podkop's default cadence a download that filled the queue of the server's own egress switched the group 4 times in 15 minutes, the first after 4 minutes, and with the window 0 and 2 times in two runs, the first 9 minutes in; past the first 5 minutes the server stays only while its loaded delay is within the tolerance, and with a queue downstream of the server, which the median alone sat out, the window switched twice in one of two runs. This holds at check intervals of 1 minute or less; a server in use that really became slower is left about 7 minutes after its delay rose instead of about 3, one that stops answering at once.
- **dns:** a query that cannot be resolved is answered SERVFAIL at once, so dnsmasq no longer runs out of its 150 places during an outage (listed names: 30 of 30 resolved, 11 with r30); a DNS server with a `detour` follows an outbound replaced while the engine runs; a list of subnets only in a DNS rule matches nothing instead of failing the start; the provider's DNS as the fallback also answers the short lookups of DoH and DoT server names.
- **small routers:** the engine starts when its cache file cannot be opened (a read-only filesystem, jffs2): the cache moves to `/tmp` with what can be read of the old file, and moves the same way when the overlay fills up or turns read-only while the engine runs, so the lists still go through their rule and the FakeIP addresses and the choices made in the dashboard are kept until a reboot, over restarts too (on a VM with a full overlay 3052 FakeIP records came back after a restart, 96 without the move); when memory or socket memory runs short it closes the relayed connections idle longest, sparing a request still waiting for its answer and a connection that carried data in the last second, and resets the device's side so that a paused download's memory comes back at once (a 128 MB VM with paused downloads: the memory ran out for 10 s at most and the engine was not killed, where r30 ran out for up to 4 minutes and was killed; 3000 connections opened in steps did not get it killed, where r30 was killed with 1517 and 1588 open, but 3000 opened at once right after a start still did); one big list is parsed at a time; a list that failed to download is tried again after 5 s, doubling up to 30 minutes, and at once when the network changes; FakeIP begins at a random place when no table was saved.
- **hysteria2, tuic, xhttp/3:** a few downloads nobody reads no longer stop the server for every device (quic-go `v0.61.0-sing-box-mod.16-pdk.3`): the server gets credit as data arrives, and only while more is unread than the connection's window are the downloads unread longest, 30 s at least, cut. Against the Hysteria2 servers of apernet, Xray and sing-box, with 10 paused downloads new requests were answered in 35–39 ms, where nothing passed from the third; a slow but working download is kept. TUIC (against the servers of sing-box and Itsusinn/tuic) and XHTTP over HTTP/3 (against Xray: three QUIC connections with the Chrome profile) were measured the same way: with r30 TUIC stopped from the third to the sixth paused download and XHTTP's connections one by one from the sixth; with r31 nothing waited up to 30. UDP through Hysteria2 and TUIC keeps its order (sing-quic `v0.7.2-pdk.4`).
- **transports, tls:** XHTTP over HTTP/3 no longer grows with steady upload (3 MB an hour, 17 with r30) and its receive window follows the memory available; a download through gRPC costs a third of the CPU; tproxy UDP from many far ends to one socket costs what UDP from one does; a ClientHello dropped while the fingerprint fallback rests is sent again within a second instead of failing after 15 s; `utls.cipher_order` lets `chrome` and `edge` offer ChaCha20 first on CPUs without AES; the loss probes count again on big-endian MIPS.
- **embedding:** nothing removed. A cache file that cannot be opened or written moves to a file in the temporary directory, which every later box with the same path uses while it is there (`CacheFile.Moved`, `adapter.CacheFileMoved`: the path and the reason); only when that fails too does the box run without a file, which no longer fails `Start` (`CacheFile.StartError`, `adapter.CacheFileUnopened`); on Linux the box closes the relayed connections idle longest when the system's memory runs short; `trafficcontrol.DetectFlowSample.BandEnds`, `Manager.DetectFlowsOf`, `OnBandEnd`, `CloseSilent`, `TrackerMetadata.LastDownload`; a failed DNS exchange is answered SERVFAIL; `urltest.UDPTest`, `UDPResult` (`StoreUDPResult`, `LoadUDPResult`), `DownloadTestTail`, `DownloadResult.Elapsed`, `Tail`, `Rate`, `Slow`. A program that expected the first FakeIP addresses of a range (`198.18.0.x`) after a start without a cache file gets addresses from anywhere in the range.

## r30 — 2026-11-28

sing-box 1.14.6

- **upstream:** sing-box 1.14.6 (was 1.14.4): fixes of DNS, URL tests, rule sets, FakeIP, the v2ray transports, ECH and REALITY; REALITY now keeps the X25519MLKEM768 key share upstream too, which this engine had sent since Xray-core 26.9.8 required it. The forks of quic-go, sing-quic and sing-vmess moved to the versions 1.14.6 takes.
- **reality:** a client that fails the verification sends the target the request a browser would before it gives up (upstream 1.14.5; before, it never reached the server); here it takes 2 s at most, so the fingerprint fallback tries its next ClientHello at most 2 s later (www.microsoft.com, a common target, answered nothing in 20 s). Tested against Xray-core 24.11.21–26.11.9: the same results as r29, and with the fallback on every fingerprint, edge and ios included, connects to every server from 25.5.16.
- **finalmask:** two masks or more are chained as Xray chains them: the first one takes the writes first, the last one is next to the socket. r28 and r29 chained the list the other way round, so with a provider's list of two masks (tlshello, then 1-1) the ClientHello went out whole, and behind an ISP that drops whole hellos the server failed with "no TLS" where Xray connected. Checked on the wire against Xray-core 26.9.9 and 26.11.9: the same records with both orders of the list. A list of two masks written for r28 or r29 must be reversed.
- **dns:** a DNS connection that carries queries one after another holds 16 at most again under a burst (1.14.5 starts each on a goroutine of its own, and a burst passed the limit).
- **fakeip:** the store in memory sits on upstream's FakeIP server, put in by one line of the registry, so a new sing-box no longer conflicts with it; a name given out while the store is flushed keeps its record.
- **urltest:** a group naming an outbound or a fallback that does not exist fails when the box is created, as upstream's; a data race of a group that starts fixed.
- **embedding:** nothing removed; the metadata of a rule set no rule uses is kept when its rules are dropped (upstream drops both since 1.14.5); the masks of `finalmask` are chained in the other order (see finalmask).

## r29 — 2026-11-25

sing-box 1.14.4

- **urltest:** in the modes `loss` and `balance` the loss probes run only while a group carries connections. A group that is the fallback of another is still tested with it, but nothing is downloaded through its servers until the group above has fallen back on it, and no longer than its `idle_timeout` after its last connection. Measured: 0 bytes through an idle fallback, r28 probed it as often as one in use.
- **urltest:** a group that comes into use and has no count of its members' loss probes each of them once with 1 MiB, so loss decides within seconds of the switch to a fallback, not after four probes of 256 KiB (2 h). A balance that is not in use rests: its members are no longer download tested each time the best three change (up to 64 KiB a round). A switch waits for the loss probe that runs for it.
- **urltest:** a group that was idle tests its members at its first connection, as it was meant to. The round was skipped, and the first connections went by a choice as old as the idle time until the next one, an `interval` later.
- **inbounds:** when an inbound closes, the connections it still holds are closed with it. A kept-alive connection of an HTTP proxy used to answer one "502 Bad Gateway" after a restart.
- **embedding:** `tls.ErrRealityVerification` (the text stays), `adapter.DetectOutcomeKey`, `rule.RemoteStart` in the context of a box (`SING_BOX_RULE_SET_START_EMPTY` stays), `urltest.ContextWithTest` for a program's own probes through a group; `/proxies` has no `balance` for a group in mode balance that is not in use. Nothing was removed.

## r28 — 2026-11-21

sing-box 1.14.4

- **outbounds:** `finalmask`, Xray's fragment mask in the dialer: the ClientHello cut into small TLS records beneath TLS, REALITY and every transport. On two Russian ISPs that drop the ClientHello of some servers, records of 11–24 bytes in two TCP pieces got through 165 of 168 times, a whole hello never.
- **tls:** `certificate_sha256` of sing-box 1.15 pins the server's certificate (a self-signed one too) or, as Xray does, a CA of its chain; `certificate_server_name` verifies the certificate by other names than the one sent (Xray's `vcn`).
- **decode-link:** links give `fm` (`finalmask`; in Hysteria 2 links salamander, gecko and port hopping), `pcs` and `pinSHA256` (`certificate_sha256`), `vcn` (`certificate_server_name`): servers with self-signed certificates connect now. Hysteria's `realm` stays refused.
- **urltest, probesock, detector:** a balance holds 4096 devices at most; a test reads 64 KB of response headers at most; the prober no longer keeps replaced outbounds; a far end cannot hold a loss probe; a server's handshake outcome is written to the cache file at a bounded rate.
- **version:** the Features line adds `dialer.finalmask`, `tls.certificate_sha256` and `tls.certificate_server_name`.

## r27 — 2026-11-15

sing-box 1.14.4 · podkop-exp 0.8.16, 0.8.17

- **sniffing:** uTP is recognized only by its SYN, as in Xray, and DHT (BEP 5) is a new packet sniffer, so a rule `protocol: bittorrent` sees the sockets of qBittorrent, Transmission, aria2 and rTorrent. None of 200,000 random packets is taken for BitTorrent (the old check passed about one in 6400).
- **urltest:** in the modes `loss` and `balance`, the loss of hysteria2 and tuic members is counted from the packets of their QUIC connection, at a price measured for hysteria2 (forks podkop-net/quic-go and podkop-net/sing-quic). Before, such a member was chosen by its delay alone.

## r26 — 2026-11-14

sing-box 1.14.4 · podkop-exp 0.8.15

- **package:** the 1.13 line is no longer built; its last release is `v1.13.21-r18`. The engine for podkop 0.7.24 is `v1.14.4-r26` or newer.
- **lists:** an HTTP client of `http_clients` takes a list of ways, `outbounds`, instead of `detour`. A download starts with the way that brought the host's last file; the next way starts beside it when the first is silent or stalls, at most three at once. Stand with the first three rules dead and the direct way closed: the list in 12 s (r25: not in 180 s).
- **CPU:** the route of a new UDP session and its DNS exchange run on goroutines kept warm, and debug lines are built only when they are logged. Filogic 820: 12–21 % less CPU per query at 500 queries a second than r25; saturation at 1773 queries a second instead of 1285.
- **protocols:** hysteria2 without hardware AES: Chrome's QUIC ClientHello offers ChaCha20 first, as Chrome does (fork podkop-net/quic-go). MT7621, 32 MB downloads: 1.9 MB/s instead of 1.2, as on 1.13.21.
- **package:** `podkop-engine` no longer has the networkquality, STUN and schema tools: the binary is 328 KB smaller on aarch64 and 459 KB on mipsel.

## r25 — 2026-11-12

sing-box 1.14.4 · podkop-exp 0.8.14

- **DNS:** a server of the type `group` asks the rest of its servers at once after one gave no answer in time; before, each waited for its own timeout. Stand with four DoH servers dropped: the first answer in 6.0 s (r24: none).
- **lists:** an HTTP client may name `fallback` clients: a remote rule-set whose download fails or stalls repeats it through each of them in turn. Stand with the direct way to the list dropped: the list in 5 s through the server of a rule (r24: not in 121 s).
- **package:** the binary carries the GODEBUG defaults of upstream releases (`multipathtcp=0`, `tlssha1=1`), so listening sockets are no longer opened as MPTCP. The patch series is regrouped, one patch per feature in layers; the regrouping itself changes no code.

## r24 — 2026-11-12

sing-box 1.14.4 · podkop-exp 0.8.13

- **urltest:** the option `urls` takes several test URLs, one per round in turn, the same in every group; the delay of a member is the median of the last rounds, and a member that fails the URL of a round is tried again with a URL that answered through it before. One tester serves every group, and tests behind the same first server start 2 s apart.
- **urltest:** the option `mode`: `fastest` (the default, as before), `loss` (delays weighed by the loss a 256 KB probe counts from the packets of its own TCP connection) and `balance` (connections spread by source address over the best members).
- **REALITY, uTLS:** `fragment` and `record_fragment` act on a REALITY ClientHello, as on a uTLS one; before they were accepted and ignored. On a path that freezes connections by fingerprint: 15 of 15 connections with `record_fragment`, 0 of 15 without.
- **package:** the sing-box fork is exactly the upstream tag plus the patches of this repository, checked on every build.

## r22, r23 — not released

Built for podkop-exp only: 0.8.10 used r22, 0.8.11 and 0.8.12 used r23. Their changes (urltest with several URLs, the modes `loss` and `balance`) were first released in r24.

## r21 — 2026-11-03

sing-box 1.14.4 · podkop-exp 0.8.9

- **DNS:** new server types: `group` asks its servers in the order of the list, or the fastest by measured time first, and sets a failing one aside; `provider` asks the provider's DNS servers that netifd knows. A group of only local or private resolvers gets no provider fallback.
- **embedding:** for programs that embed sing-box (the Go backend of podkop-exp): per REALITY server, the cache file records whether ClientHellos went unanswered, the handshake failed or the first fingerprint candidate was refused; connections count their bytes and learn whether the remote side ended the stream; the URL test history keeps the last failure and the last download result.
- **urltest:** a failure cut short by the end of a round or by the caller no longer counts as a failure of the member.
- **Clash API:** `/proxies` names the `fallbacks` of a urltest group, so a client can tell a server that did not answer from a fallback that was not tested.
- **fixes:** a ws or httpupgrade dial ends with its context instead of waiting on a server that never answers the upgrade; `decode-link` accepts valid JSON with spaces and addresses in `extra` (a subscription of such XHTTP links was left without servers).

## r20 — 2026-10-30

sing-box 1.14.4 · podkop-exp 0.8.8

- **urltest:** a group may have `fallbacks` and no `outbounds`. A `block` fallback is never tested and refuses connections when nothing before it answers; while it is the choice, rounds come sooner than the interval (from 30 s, doubling), so the servers come back soon after the network that failed them.
- **urltest:** until a round has tested the members (a start, a replacement while running), no fallback is taken: the first member is the choice, as without fallbacks.
- **urltest:** at most four URL tests run at once in the whole process, whatever the number of groups. Stand with 120 servers on two rules: at most 6 test connections at once instead of 20.

## r19 — 2026-10-29

sing-box 1.14.4 · podkop-exp 0.8.7

- **embedding:** `Box.UpdateOutbounds` replaces outbounds of a running sing-box under their tags (used by the Go backend of podkop-exp): new connections take the new outbounds, open ones keep theirs, and a replaced outbound is closed once nothing uses it (after a day at most).
- **embedding:** a `detour` (the HTTP client of the lists, a DNS server, the download leg of XHTTP) finds the outbound of its tag at every dial, so a replacement reaches it.
- **protocols:** the `block` outbound is in `podkop-engine` too, not only in `podkop-engine-full`; a connection it refuses is logged at debug, as one the `reject` action refuses.

## r18 — 2026-10-27

sing-box 1.13.21, 1.14.4 · podkop-exp 0.8.5, 0.8.6 · the last release of the 1.13 line

- **package:** 1.14 moves to sing-box 1.14.4. Among upstream's changes: a repeated tag among the members of one group is a configuration error, the rule action `direct` is gone, and the Clash API on `0.0.0.0` listens on IPv4 only.
- **urltest:** sing-box 1.14.4 dials the member a URL test chose past the group; this build still dials through the group, so a member that fails or stays silent is tested out of turn and left at once (1.14).
- **lists:** the content of a remote rule-set lives in a file of its own beside cache.db, not inside it; lists of an earlier version are moved out and cache.db is compacted. 34 MB of lists: cache.db was 106 MB after the first update, now 32 KB plus the files. Lists of 1 MiB or more are updated one at a time.
- **transports:** xhttp closes the idle connections of its pool when sing-box closes those of an outbound nothing references, not after 5 minutes (1.14).
- **sniffing:** the first packet of a WireGuard tunnel is no longer taken for uTP, which made every such tunnel BitTorrent.
- **protocols:** hysteria, hysteria2 and tuic drop a uTLS fingerprint with a warning instead of failing every connection.

## r17 — 2026-10-25

sing-box 1.13.21, 1.14.3 · podkop-exp 0.8.4

- **REALITY, uTLS:** the fingerprint fallback tries the configured fingerprint without X25519MLKEM768 first, then `firefox` with it, then the configured one as is, and remembers the one that got an answer per server in cache.db for a day. On a path that freezes bursts of `chrome` ClientHellos (REALITY, bursts of 20): 18–20 of 20 instead of 0. The `fingerprints` list of the section is no longer read.
- **DNS:** with `ipv4_only` and the new option `dns.ipv6_if_no_ipv4`, an AAAA query goes out for a name that has no IPv4 address, so a site with IPv6 only opens; names with IPv4 and FakeIP names still get no AAAA.

## r16 — 2026-10-24

sing-box 1.13.21, 1.14.3

- **Clash API:** a dashboard update (`external_ui`) is unpacked into a directory of its own and replaces the old files only when complete: no space, a broken or an empty archive leaves the dashboard that was served, not an empty one.
- **lists:** an answer 304 "not modified" writes only the time of the check to cache.db, not the whole list again: one update of two big lists wrote 64 MB, now 141 KB.
- **lists:** a rule-set closed by a reload in the same process (`SIGHUP`, podkop-exp) stops reading its list instead of finishing beside the new instance; five reloads during reading peaked at 78 MB instead of 119–121 MB.
- **DNS:** when sing-box does not bind its sockets to a device (podkop-exp), the DNS fallback takes the provider's servers of every uplink and asks each through its own uplink. mwan3 with a broken wired provider: 8 of 8 answers instead of 0.

## r15 — 2026-10-19

sing-box 1.13.21, 1.14.3

- **package:** 1.14 moves to sing-box 1.14.3, which closes the idle connections of outbounds and DNS servers nothing references, such as unselected urltest members.
- **lists:** JSON rule-sets of domains and lists of subnets are built in one pass into compact structures, with the same result. aarch64 emulator with 256 MB: a JSON of 100,000 domains loads in 2 s at a 24 MB peak (r14: out of memory at 135 MB).
- **lists:** the rule-set format `text`: domains and addresses as plain text, one a line, local or remote; a list without a single entry (a block page) is an error (1.14).
- **protocols:** the `http` outbound is in `podkop-engine` too: a local HTTP proxy in "Outbound Config" is no longer refused.
- **embedding:** remote rule-sets can be updated on request and the start can go without lists on request; the command line is an importable package (1.14).
- **fixes:** xhttp: a write after the server ended the upload is the normal end of the connection, not an ERROR line, and a stream-up session whose upload answer is cut fails with a reason; sniffed packets go back to the pool when rule matching fails; a hung DoH connection is reset by its timeout again after the clock was set back.

## r14 — 2026-10-10

sing-box 1.13.21, 1.14.2

- **protocols:** VLESS Encryption of Xray for the vless outbound (option `encryption`), with Vision over it on any transport; `decode-link` passes the `encryption` of a link instead of refusing it.
- **DNS:** a DoH query in flight when the server closes the HTTP/2 connection without a GOAWAY (Quad9 does) is asked again on a new connection instead of failing with `unexpected EOF`. Every message of the DNS fallback is a warning, so podkop's default log level shows them.
- **sniffing:** a datagram that parses as DNS but is no query (DTLS, an NTP request) goes on to the other packet sniffers, so rules `protocol: dtls` and `protocol: ntp` match.
- **fixes:** input validation from upstream libraries: crafted UDP packets from one's own server could crash the Shadowsocks 2022, TUIC, Hysteria2 and Hysteria clients; Vision splits large padded records as 1.14 does (1.13).
- **package:** on OpenWrt 25.12, where apk keeps a foreign `/etc/init.d/sing-box`, the package puts its own script in place and keeps the old one in `/etc/sing-box/`; with the foreign script sing-box ran without the DNS fallback, the download check and 65536 descriptors. The init script passes on only a safe `memory_limit` (`off`, MiB or GiB) and a `urltest_download_url` without spaces.

## r13 — 2026-10-09

sing-box 1.13.21, 1.14.2

- **tools:** `sing-box tools decode-link` reads the links of every protocol of the build (vless, trojan, ss, socks, hysteria2, tuic; in `podkop-engine-full` also vmess, http, hysteria, anytls, naive) and prints only an outbound this sing-box accepts; an option without a link parameter is set as `sb.<path>=value`.
- **REALITY, uTLS:** the fingerprint fallback: a ClientHello that gets no acknowledgment is tried again with the next uTLS fingerprint; off by default, `experimental.utls_fallback` in config.json turns it on. The TLS option `spoof` of 1.14 is in 1.13 too and works with REALITY on both lines.
- **package:** a liveness probe: the failsafe service asks sing-box for podkop's test name every 20 s and kills a process that runs but has not answered for 49–72 s, so that procd starts it again (switch `liveness`); why the failsafe stopped podkop is kept in `/etc/sing-box/failsafe.last`.
- **urltest:** test results survive the loss of the default route (`ifdown wan` for 30 s no longer switches the group); a list download through a urltest group survives a switch of the group.
- **lists:** a local rule-set is not read while podkop replaces it; a remote one is refused before it is read when it is larger than 50 MB or is not a rule-set.
- **memory:** a connection with the `chrome` fingerprint holds 2.9 KB less after the handshake, with the other browser fingerprints 0.4–1.0 KB less.
- **fixes:** no crash on a REALITY `short_id` longer than 16 hex digits or on a server name with an empty label under `tls.fragment`; `tls.fragment` without `record_fragment` fragments on 1.13 too; VMess `auto` stays `auto` under TLS (Xray servers refused `zero`); a warning for a VLESS `flow` over a transport it does not work over; a data race in the connection list of the Clash API; the first DNS query of a UDP session could go unanswered when `hijack-dns` had no `sniff` before it.

## r12 — 2026-10-07

sing-box 1.13.21, 1.14.2

- **transports:** xhttp survives a network reset: in r11 an xhttp outbound stopped working until a restart after a change of the default interface or "close all connections" in the dashboard.
- **DNS:** the DNS fallback counts a failure of a server once per event and only for names the provider resolved, so one broken name or one DoH reset no longer moves the whole network to the provider's DNS; a network reset clears its state.
- **FakeIP:** new names get addresses from memory while the cache file cannot be written (no space, a read-only partition).
- **REALITY, uTLS:** `android` and `360` with REALITY are a configuration error; `edge`, `ios` and `qq` get a warning at start, since Xray-core 26.9.8+ servers refuse them.
- **package:** the failsafe service works whatever the order of installation and after an upgrade from r1–r3, with a switch `failsafe`; procd counts crashes less than 10 minutes apart, not an hour.
- **fixes:** an HTTP/2 frame of an unknown type from a DoH server or a proxy no longer crashes the process (1.13, golang.org/x/net updated); `sing-box check` refuses a bad xhttp `uplink_http_method` and a `download` without `server_port`.

## r11 — 2026-10-06

sing-box 1.13.21, 1.14.2

- **transports:** the client of Xray's XHTTP transport for VLESS and Trojan: modes packet-up, stream-up, stream-one and auto, HTTP/1.1, HTTP/2 and HTTP/3, TLS and REALITY, a separate download server, XMUX; option names as in sing-box-extended.
- **tools:** `sing-box tools decode-link` turns a `vless://` or `trojan://` share link into an outbound, with the `extra` of xhttp.
- **package:** `sing-box version` ends with a `Features:` line, by which podkop decides which options to write and to show.

## r10 — 2026-10-04

sing-box 1.13.21, 1.14.2

- **urltest:** `fallbacks`: outbounds the group takes, the first live one in their order, only while none of its `outbounds` answers; it returns as soon as one does. `download_url` per group: its own URL for the download check, `""` turns the check off for the group.
- **sniffing:** a crafted QUIC packet from the LAN no longer crashes sing-box (an upstream fix); a panicking sniffer fails its connection, not the process; a UDP sniff reads at most 16 packets.
- **Clash API:** log lines for `/logs` are formatted only while someone reads them; a busy `external_controller` address no longer fails the start, the listen is retried; the delay test of a group with a nested urltest does not wait for its download checks (1.14).
- **lists:** an unreachable remote rule-set logs its error once and then every 10 minutes with a count, not every 30 s.
- **fixes:** from upstream's stable branch: WebSocket and HTTPUpgrade clients lost bytes that came with the 101 answer, a repeated UDP sniff returned packets twice, a urltest switch closed connections under the lock of the group.
- **package:** the init script raises the descriptor limit to 65536 (4096 ran out at about 2000 connections, then DNS failed), gives sing-box 15 s to stop instead of 5 and keeps color codes out of the system log.

## r9 — 2026-10-04

sing-box 1.13.21, 1.14.2

- **package:** two packages, one installed: `podkop-engine` with what podkop uses (1.14 on x86_64: 24.3 MB instead of 29.2) and `podkop-engine-full` with every other outbound and, on 17 architectures, NaiveProxy.
- **memory:** the Go memory limit follows the memory the system can still give, so under load the collector runs before the OOM killer; `memory_limit` in `/etc/config/sing-box` sets a fixed limit or turns it off.
- **memory:** an idle connection no longer holds a 32 KiB buffer (5–30 KiB a connection instead of 37–63), the uTLS state is released after the handshake, and Vision in direct mode copies through splice (fork of sing-vmess).
- **DNS:** a timeout of one slow DoH query no longer resets the connection with the queries already answered (stand: 800 of 800 over one connection); a failing DNS server is logged once, then as a summary every 10 s.
- **urltest:** a connection that gets no answer for longer than usual for its server starts an out-of-turn test, and QUIC timeouts count as failures: a silent server is left in about 17 s instead of 41 s to 3 minutes.

## r8 — 2026-10-03

sing-box 1.13.21, 1.14.2

- **urltest:** before switching to a member, sing-box downloads 64 KiB through it and skips a member whose download stalls: a server behind a DPI that freezes connections after about 16 KB passes the usual probe. Switches `urltest_download_check` (on) and `urltest_download_url` in `/etc/config/sing-box`.
- **urltest:** each member is tested every interval, not every other one, and a member is left when its connections fail, not at the next test.
- **package:** without the resolved service and DNS transport the binary is about 15 % smaller; a config with `resolved` is refused as an unknown type.
- **fixes:** bounds on the CRYPTO frames of a QUIC Initial and on a remote rule-set download that stalls; plain UDP DNS queries are sent again while no answer has come; a direct dial back to the inbound a connection came in on is refused (a DNS loop); a failed HTTP/2 or gRPC-lite dial reports its error; 1.13 bounds the TLS handshake of a dial, as 1.14 does.

## r7 — 2026-10-02

sing-box 1.13.21, 1.14.2

- **FakeIP:** the address table lives in memory and cache.db is a copy written in the background, so neither a DNS answer nor a new connection waits for the file. A burst of 100 new names: the last answer in 2–5 ms wherever cache.db is (r6: about 125 ms on emulated router flash).
- **FakeIP:** an address unused for 24 hours is freed and cache.db stops growing; a new name never takes the address of a name in use. The cache.db of r6 is taken over as is.
- **FakeIP:** a connection to a FakeIP address without a record goes by the name the client sends (TLS SNI, HTTP Host, QUIC) instead of failing with `missing fakeip record`.
- **DNS:** the output queue of a UDP inbound holds 1024 packets instead of 64: bursts of 100 queries lost 0.2 % of the answers, and clients waited seconds for them.
- **fixes:** "Flush FakeIP" in the dashboard works; the Clash API answered it with an error 500 (1.13).

## r6 — 2026-09-30

sing-box 1.13.21, 1.14.2

- **FakeIP:** after a crash, an OOM kill or SIGKILL, addresses no longer start again from the beginning of the range, where devices with a cached address reached another site; a new name no longer waits 10 ms for a database write. GL-MT6000, a burst of 100 new names: all answers in 50–90 ms instead of about 1 s.
- **REALITY, uTLS:** the `randomized` fingerprint is consistent: X25519MLKEM768 is offered in the groups and the key shares together, and ALPN is always sent. In about half of the starts it gave `CurvePreferences includes unsupported curve`, failed REALITY on Xray 26.9.8+ or broke gRPC.
- **DNS:** queries from dnsmasq no longer wait behind one slow exchange (up to 1.6 s in a test) (1.14).
- **package:** at every crash of sing-box the failsafe logs the router's memory: MemTotal and MemAvailable, what sing-box took when the OOM killer took it, /tmp, cache.db and the largest processes.

## r5 — 2026-09-29

sing-box 1.13.21, 1.14.2 (1.14.2 goes from r2 to r5)

- **DNS:** the DNS fallback takes the provider's servers from netifd (ubus) for the interfaces on sing-box's output device, not from `resolv.conf.auto`, where OpenWrt also lists VPN tunnels, the LAN and backup modems; it asks all of them at once first, then the fastest, and reads them again when the uplink changes.
- **DNS:** 1.14 gets what 1.13 got in r4: a socket per UDP query, the DNS fallback and the failsafe service; a TCP or TLS connection carries at most 16 queries at once, others go over new connections (Yandex reset the connection under load).
- **memory:** queries dnsmasq forwards to sing-box no longer hold goroutines of their own: at 200 queries a second, about 20 goroutines instead of 3000 (1.14).
- **package:** on an upgrade from r1–r3 the switch `dns_fallback` (on) is added to `/etc/config/sing-box`; a value already set stays.

## r4 — 2026-09-29

sing-box 1.13.21 only (1.14.2 had no r3 and r4 releases)

- **DNS:** each UDP query to a server reached without a proxy goes from a socket of its own, as dnsmasq does: Yandex DNS (about 20 queries a second per socket) no longer loses answers under load.
- **DNS:** DoT connections idle for more than 8 s are closed before the server closes them silently, so queries after a pause no longer fail with EOF.
- **DNS:** the DNS fallback: when a server reached directly through the WAN does not answer, fails or answers SERVFAIL, the provider's DNS answers. Resolvers of podkop's VPN sections, local and private resolvers are never replaced; switch `dns_fallback` in `/etc/config/sing-box`.
- **package:** the failsafe service: when sing-box keeps crashing and procd stops restarting it, podkop is stopped, so dnsmasq returns to the regular servers and the network keeps internet and DNS.

## r3 — 2026-09-28

sing-box 1.13.21 only

- **lists:** in r2 a remote rule-set that kept answering 404, 403 or 5xx left an open connection behind at every retry, every 30 s; a failed download now closes its connection. 1.14 was not affected.

## r2 — 2026-09-28

sing-box 1.13.21, 1.14.2

- **lists:** when a remote rule-set cannot be downloaded at start (WAN not up yet, a wrong clock, the first urltest member dead), sing-box starts with an empty list instead of exiting, retries (5, 10, 20 s, then every 30 s) and, once the list comes, runs `podkop list_update` once.
- **urltest:** members are tested again when the default interface changes, as on 1.14, not after 3 minutes (1.13).
- **package:** `sing-box version` shows the package revision (`1.14.2-pdk-r2`).

## r1 — 2026-09-26

sing-box 1.12.25, 1.13.21, 1.14.2 · first release

- **REALITY, uTLS:** REALITY keeps the X25519MLKEM768 key share and announces client version 26.3.27, so it works with Xray-core 26.7+ and 26.9+ servers as the Xray client 26.9.9 does; a server on Xray 24.x–25.4 works only when its decoy site does not choose X25519MLKEM768. The uTLS fingerprints `firefox` and `safari` are Firefox 148 and Safari 26.3, as in Xray.
- **package:** the package `podkop-engine` installs as `sing-box` (`PROVIDES: sing-box`): ipk for OpenWrt 24.10 and older, apk for 25.12 and snapshot, 31 architectures per format. 1.14 is built without snell, the API service and `sing-box api`. 1.12.25 has only the REALITY and uTLS changes and was released only in r1.
