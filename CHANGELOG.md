# Changelog

[Русский](CHANGELOG.ru.md)

Releases are tagged `v<sing-box version>-r<N>`; one revision number covers every sing-box line built
in it (`v1.13.21-r18` and `v1.14.4-r18` are one release). Each entry lists what changed against the
previous release and what it means for a user; a line is named only where a change applied to one
line. What each patch does: [docs/PATCHES.md](docs/PATCHES.md); the options: [docs/FEATURES.md](docs/FEATURES.md);
full notes and packages: [GitHub releases](https://github.com/podkop-net/podkop-engine/releases).

## r31 — not released yet

sing-box 1.14.7

- **upstream:** sing-box 1.14.7 (was 1.14.6). DNS over TCP and TLS no longer waits on a connection the server dropped: an idle shared connection is closed, and a query is asked again on a new one. A group of thousands of members is checked for duplicate names without comparing each pair (the group of this engine too). The Brutal pacing of Hysteria 2 counts ACK-only packets. With `route.default_interface` the network is reset only when that interface changes.
- **socks, http:** a proxy that accepts the connection and answers nothing ends the dial after 15 s, as up to 1.14.6. sing-box 1.14.7 dropped that limit: a connection through such a proxy ended after 15.0 s with r30 and was still open after 60 s with plain 1.14.7.
- **reality:** after a failed verification the request a browser would make runs in the background (upstream 1.14.7), so the fingerprint fallback tries its next ClientHello at once and no longer up to 2 s later. Here the request has 2 s, not the 15 s of the handshake timeout. Tested against Xray-core 24.11.21–26.11.9: the same results as r30.
- **dns:** a failed exchange is still logged once per server, with a count. The line sing-box 1.14.7 writes for every failed query is left out for a failure that log has taken: 60 queries to a server that answers nothing give 1 line (61 with plain 1.14.7).
- **urltest:** a server that starts to freeze connections after some 16 KB while the group is on it is found and left. Three connections through it that end after 4–48 KB with no end from the server, in different 2 s, and none that carried more, bring a download test of it; a download that stops freezes it, and the group moves to the next server. Before, only a server the group was about to switch to was download tested, and one that froze in use stayed in use: 0 of 36 downloads of 1 MB in 6 minutes on an OpenWrt VM, with a healthy server beside it. Now the group leaves it 2 minutes after the freeze begins (the time one client takes to give up three downloads), and 31 of 31 downloads pass after that.
- **urltest:** the connections left open on a server the group has left as down are closed when they have received nothing since it stopped answering; one that still receives is left alone. Such a connection hung until its own timeout (a stream was still open and silent a minute after the switch).
- **urltest:** the download test no longer runs inside the selection. A server that stayed frozen took 15 s of it at every round, one such server after another, while the selection that leaves a server that just died waited behind them. The test runs on its own, gives up 5 s after the data stopped, and a server that stays frozen is tested after 1, 3, then 7 rounds.
- **urltest:** a download test whose connection stops before the answer began is a download that stopped. Through Shadowsocks, which delivers whole chunks of up to 16 KB, a connection frozen after 16 KB gave the test the TLS handshake and nothing after it; the test waited 15 s, said "could not run", and the server was not held back.
- **urltest:** a server that cannot be reached is tested once a round, not twice (the second URL is for a URL that does not answer through a server), and while another server answers it rests for 1, 3, then 7 rounds. Eight such servers held all four places of the tests for a whole round.
- **urltest, clash api:** the records of connections name the server a connection went through. In the mode `balance`, and for a moment after a server failed, they named the server the group showed as selected.
- **dns:** a query that could not be resolved is answered SERVFAIL; sing-box sent nothing, and dnsmasq kept each such query for 10 s, up to 150 at a time, after which it refused every new name. A server that failed two queries in a row is not waited for: queries to it fail at once until it answers again. With the DNS server silent and 40 queries a second of names it could not resolve, a name of the lists was answered 30 times of 30 (11 of 30 with r30).
- **dns:** a DNS server with a `detour` dials anew when the outbound of its detour is replaced while the engine runs (`UpdateOutbounds`). Its connection (DNS over HTTPS, TLS, TCP or UDP carries many queries) stayed on the outbound of before, which is retired and never ends it. On an OpenWrt VM a group on its direct fallback was replaced by a group without the fallback: the next 5 queries of that DNS server, over 40 s, still went out directly, with the group's server back and then silent; now none does, and the first query after the server is back goes through it.
- **dns, rule sets:** a list that holds only subnets, put into a DNS rule, matches nothing there and is told once in the log. sing-box refused it: a local list failed the start, a remote one was downloaded again every 30 s (44 times in 10 minutes; none now).
- **cache file:** a cache file that cannot be opened no longer fails the start: a read-only filesystem, or jffs2, where a new installation never started (`initialize cache-file: invalid argument`). The engine runs without the file and says so once: lists are downloaded at every start, FakeIP addresses start over. A start with nothing to clean up no longer writes to the file.
- **rule sets:** a list that could not be downloaded is tried again after 5 s, then twice as long each time up to 30 minutes, and at once when the network changes; one that never loaded was tried every 30 s for ever, one that had a copy waited a whole `update_interval`. The time of the next update follows the clock when it is set after the start (a router after a cold boot). A "not found" of the list's server ends the download without the other ways.
- **tls:** a ClientHello the path drops while the fingerprint fallback rests is seen within about a second and sent once more: 0.85 s where such a connection waited for the handshake timeout, 15 s, and failed.
- **xhttp:** over HTTP/3 a session with steady upload no longer grows with every packet: each uploaded packet left a function on the session until it ended. An OpenWrt VM uploading 1 MB/s for 30 minutes: 3 MB an hour, as over HTTP/2 (17 MB an hour with r30).
- **loss probes:** on big-endian MIPS (ath79) the probes of the modes `loss` and `balance` count again: 4 of 4 on a big-endian VM, where each had counted nothing.
- **urltest:** a group that is on a fallback because none of its servers answered leaves the fallback as soon as one answers. While connections still come to it, it tests the servers one at a time, the one it used last first, and takes the first that answers. Only the rounds tested them: 30 s after the fallback was chosen, 60 s later, then every interval, so after an outage of the line that the system does not report (the link is up, the network behind it is not) a `block` fallback went on refusing. On an OpenWrt VM with both servers silent for 33–213 s, the first request passed 0–2 s after they answered again in 7 runs of 7 (r30: 1, 1, 7, 8, 17, 19 and 29 s). The fallback itself is still taken: the engine cannot tell such an outage from servers that are all down.
- **urltest:** `udp_test`, a list of DNS servers (`host:port`): the UDP of each server is judged apart from its TCP. The servers are tested over TCP, so one whose TCP works and whose UDP does not get through went on carrying the UDP of the group (QUIC, calls, games). Now three packets written by flows that have had nothing back for a retransmission timeout of the server bring a UDP test of it, a DNS question to the servers of `udp_test` through it; a server that fails is passed over for UDP and keeps its TCP, and it is tested again after 1, 3, then 7 rounds. On an OpenWrt VM one of two servers dropped UDP only for 5 minutes, with a burst of UDP every 30 s: the first burst was lost and the nine after it got through whole (r30: all ten lost). Without `udp_test` nothing is tested.
- **urltest:** the download test tells a throttled server: one through which the 64 KiB came whole and took 2.2 s or more from the request, the bytes after the first 20 KiB at 20 KB/s or less (operators that do not freeze a connection slow it to 2–20 KB/s after its first 10–20 KB). Such a server is held as a frozen one is, but it is passed over only while another server is neither frozen nor throttled, and no fallback is taken in its place: it does carry connections. While the group is on a server the test holds, the servers that are down are tested at every round. On an OpenWrt VM, one of two servers behind a throttle (20 KB whole, then 16 KB/s), the other silent for a minute: the group was back on the good server 30 s after it answered again, a download of 256 KB then took under a second (r30: on the throttled server for the 8 minutes watched, 14–15 s a download). The server in use is download tested only on a suspicion of a freeze, so a throttle that begins on the server in use is not found by this.
- **fakeip:** a range that has no saved table (no cache file, a new or a replaced one, another range) begins at a place drawn at random, not at its first address. Begun at the first address again, the engine soon gave the addresses that clients still held from before to other domains, and such a client reached another site. Three starts of an OpenWrt VM without a cache file: 198.19.11.115, 198.18.214.44 and 198.19.254.156 for the first listed name (r30: 198.18.0.3 each time); a restart with the file kept its addresses.
- **tls:** `utls.cipher_order`: on a CPU without AES hardware (MT7621 and other MIPS, 32-bit ARM) the fingerprints `chrome` and `edge` offer ChaCha20-Poly1305 first, as Chrome itself does on such a device, so the server takes the cipher the router computes faster than AES-GCM in software (measured earlier on an MT7621, XHTTP over TLS: 1.8–2.0 MB/s with AES-GCM, 3.25 MB/s with ChaCha20; not measured again for r31). By default this applies to TLS servers only: with REALITY the target site picks the cipher, and the REALITY servers of Xray-core 25.4.30 and older refuse a connection that took ChaCha20 (the gate: chrome with ChaCha20 first fails against 24.11.21 and 25.4.30, passes from 25.5.16). `chacha20_first` asks for it with REALITY too, `aes_first` is the hello of before on every CPU.
- **dns:** the provider's DNS as the fallback also answers a query whose caller gives it 3.5 s or less: half of the time goes to the server, the rest to the provider. Such queries are the lookups of the names of DNS servers: a DoH or DoT server given by name, behind an uplink that drops port 53 to the bootstrap server, never got its address.
- **rule sets:** one list of a megabyte or more is parsed at a time, by the size of its text, at the start as well as at an update. Lists that held nothing yet (a start without a cache) and the lists read at the start were parsed five at a time. The parse is where the memory of big lists peaks (measured earlier: 72 MB at an update with 10 MB of lists); the gain was not measured for r31.
- **xhttp:** the receive window of a download follows the memory the system can still give. A download nobody reads (a paused one, a tab in the background, a phone on weak Wi-Fi) holds a full window in memory while it stays open: 4.3 MB each with the 4 MiB of the HTTP/2 library, so 20 of them took the engine from 34 to 119 MB on an OpenWrt VM (through Shadowsocks: 1.4 MB for the 20), more than a router with 128 MB has. The window of a connection is now taken when it opens: a 32nd of the memory available then, at least 1 MiB, at most the library's 4 MiB (an MT7621 with 128 MB: 1.7 MiB). The cost is speed on a long path, a window a round trip: with 100 ms added to the round trip a download ran at 36 MB/s with 4 MiB, 19 MB/s with 2 MiB and 9.8 MB/s with 1 MiB; an MT7621 relays 2–3 MB/s. No option; what downloads nobody reads hold when the memory runs short, the memory guard takes back.
- **memory guard:** when the memory the system can still give falls below half of the kernel's reserve (8 MB on OpenWrt from 128 MB on), or socket memory reaches the kernel's mark of pressure, the engine closes the relayed connections that carried nothing for longest, an eighth a second, until the memory is back. Nothing limited the connections before: on an OpenWrt VM with 128 MB some 1600 open at once made the kernel kill the engine, and the DNS of the LAN with it (r30 too). With the guard the same VM went through 3000 connection attempts without it, never stalled, and a download running beside them completed 136 transfers of 136. 20 downloads nobody reads through XHTTP: closed as the memory fell, new requests passed.
- **hysteria2, tuic:** UDP through them keeps its order (sing-quic `v0.7.2-pdk.4`). The clients handled every received datagram on a goroutine of its own, so on a router with two cores or more they passed one another: of 2000 numbered packets a second through an OpenWrt VM with 2 CPUs, 9030 of 18896 came back out of order through Hysteria2 and 9210 of 18848 through TUIC (Shadowsocks: none), which a QUIC connection carried inside (HTTP/3 of a browser) takes for loss. Now none, and less delay (median 1.07 → 0.84 ms, p99 3.2 → 1.3 ms at 2000 packets a second).
- **hysteria2, tuic:** a few downloads nobody reads no longer stop the server for every device (quic-go `v0.61.0-sing-box-mod.16-pdk.2`). Hysteria2 and TUIC carry every connection of the LAN in one QUIC connection to their server, and with the windows of the Chrome profile (6 MiB a stream, 15 MiB the connection) the third paused download (a paused browser download, a tab in the background) used up the connection's credit: from then on no request passed, against the Hysteria2 servers of apernet, Xray and sing-box alike, until the paused downloads were closed. The engine now gives the server credit as data arrives, and while more is unread than the connection's window it cuts the downloads nobody has read for longest, and only those unread for 10 s at least: a download that is read, even slowly, is kept. With 10 paused downloads new requests were answered in 35–39 ms on all three servers and the engine held 90–93 MiB. The handshake is unchanged and a server sees only ordinary QUIC frames. A cut download fails on the device when it resumes (a browser offers to resume it). TUIC and XHTTP over HTTP/3 use the same QUIC code; they were not measured separately. A stream the engine stops reading also lets go of its buffered data at once (up to 6 MB, held until the device closed its connection).
- **grpc:** a download through a gRPC server costs a third of the CPU: 3.0–3.2 s a GB at 421–458 MB/s on an OpenWrt VM, where it was 8.9–10.3 s at 138–155 MB/s (XHTTP: 6.0–6.8 s). The client delivered each 8 KiB message of the server in two pieces of 4 KiB, a write to the device for each; now a read delivers what the stream has, across the messages. An idle connection holds a few bytes of read buffer where it held 4 KiB.
- **tproxy:** UDP that comes back from many far ends to one socket of a device (the uTP and DHT of a BitTorrent client, WebRTC, a game) costs what UDP from one far end does: 194–205 µs of CPU a packet on an OpenWrt VM, where it was 241–255 µs (one far end: 198–220 µs). The inbound made, bound and closed a socket for every such packet; it keeps up to 512 of them now.
- **embedding:** nothing removed. A cache file that cannot be opened no longer fails `Start` (`CacheFile.StartError` tells why, `adapter.CacheFileUnopened`); `trafficcontrol.DetectFlowSample.BandEnds`, `Manager.DetectFlowsOf`, `OnBandEnd`, `CloseSilent`, `TrackerMetadata.LastDownload`; a failed DNS exchange is answered SERVFAIL; `urltest.UDPTest`, `UDPResult` (`StoreUDPResult`, `LoadUDPResult`), `DownloadTestTail`, `DownloadResult.Elapsed`, `Tail`, `Rate`, `Slow`. A program that expected the first FakeIP addresses of a range (`198.18.0.x`) after a start without a cache file gets addresses from anywhere in the range.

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
