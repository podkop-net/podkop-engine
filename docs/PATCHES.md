# podkop-engine patches

podkop-engine is upstream sing-box at a release tag plus the patches in `patches/v<line>/`, and
nothing else. The 1.14 line is `v1.14.12` plus the 126 patches of `patches/v1.14`: the commit
`e01bbc4d12e0e84a89e486af01033bfa1334aa63` of podkop-net/sing-box (`SB_1_14_FORK_COMMIT` in
`versions.env`; r36). podkop-experimental pins the commit of a release in its
`go.mod`. `scripts/check-fork.sh [-C <sing-box clone>]` applies the patches to the tag in a
scratch index and compares the tree with that commit (CI runs it before every build). The 1.12
line is `v1.12.25` plus 2 patches, with no fork commit. By hand, in a clone of SagerNet/sing-box:
`git checkout -b pe-1.14 v1.14.12 && git am -3 <podkop-engine>/patches/v1.14/*.patch`; the OpenWrt
package applies the same files with quilt. Each entry below says what a patch changes; the patch
has the code, its header the reasons and the measurements. "since rN" is the podkop-engine release
in which the feature first shipped, on any line (r22 and r23 were never released; their changes
first shipped in r24).

## How the series is organized

Since r25 the 1.14 series is one patch per feature, cut by layer. The number of a patch is its name:
it stays when the patches around it go, and a number that went out is not used again
([Retired numbers](#retired-numbers)). The first two digits are the layer the patch was cut in; new
features take the next free number from 1001 on, without a layer of their own for each release.

The series was cut again after r34: 18 patches went into the patch of their feature, and lines that
sat in the patch of another feature moved home. That step changed no byte of what the series gives:
`scripts/check-fork.sh` compared the 76 patches with the fork commit of r34. After it one
patch went, a test of upstream's code alone, 0423 got a warning, 0212 a test, 0002 one more
library (cronet-go), and 27 new features and corrections came, from 1001 to 1032. No release has a
patch 1008, 1020, 1021, 1024 or 1029: these numbers are left out. r36 adds 1033 to 1035 and 1039 to 1059 at the
end. They were made on sing-box 1.14.11, and the whole series then moved to 1.14.12, so the branch of the fork begins anew at that
tag. The move changed six patches of r35: 1026 and 0902 take a new meaning from upstream, 0412 and 0410 have a test more, 0418
lost an import, 0002 has other lines around it. The new versions of the copied libraries stayed a patch of their own (1039).
1036 to 1038 are left out, too. The next new patch is 1060.

| Layer | Patches | What it holds |
|---|---|---|
| 00 | 0001–0002 | build: what a build registers (tags `podkop_slim`, `podkop_full`); 0002: every library taken from a copy of ours, in `go.mod` |
| 01 | 0102 | upstream changes carried back to the tag: sing-box 1.15's certificate pin (since r28) |
| 02 | 0201–0215 | hooks: the few lines of upstream files that a module of layer 03 needs, one patch per module; four small features whole (0203, 0207, 0210, 0212) |
| 03 | 0301–0317 | own modules: new files only; 0306 also has its window by the memory (r31) |
| 04 | 0401–0424 | behaviour changes in upstream files, with new files beside them |
| 05 | 0501, 0504, 0506 | added in r26: CPU and size (log lines, goroutine stacks, what podkop never configures left out of the slim build); upstream lines and new files in one patch |
| 06 | 0601, 0603 | added in r27: the BitTorrent sniffers and the loss of members over QUIC; same form as 05 |
| 07 | 0701–0702 | added in r28: Xray's finalmask fragment and Xray's verification of the certificate; same form as 05 |
| 08 | 0801–0802 | added in r29: the connections an inbound still holds, and a test of what embedding programs use; same form as 05 |
| 09 | 0901–0907, 0909–0912, 0915, 0920 | added in r31: a failed DNS exchange answered, a rule-set of addresses in a DNS rule, a cache file that cannot be opened, the cipher order of the Chrome fingerprints, a verdict of the UDP of a group's members, the write-back sockets of tproxy, the reader of gRPC, the memory guard, the least delay of the member in use; since r33: 0911 a name that is not resolved is a failure to connect, 0912 a uTLS ClientHello without discarded key work; since r34: 0915 the hellos of Chrome 155, Firefox 162 and Edge 159, 0920 the Clash API keeps a group's http:// URL; same form as 05 |
| 10 | 1001–1007, 1009–1019, 1022, 1023, 1025–1028, 1030–1035, 1039–1059 | new features since r35, in the order they came: the cipher and the hello of TLS and REALITY (1001, 1013, 1022), TCP_NODELAY after a cut hello (1023), AnyTLS (1002, 1003), SSH (1004–1007), Tor (1011, 1012), NaiveProxy (1014, 1015), VMess links (1009), URL test groups (1010, 1016–1019), an idle connection to a DNS server (1025), the asked name of a FakeIP address in the rules (1026), the ETag of a rule-set (1027), a loop to tproxy or redirect (1028), the cache file and the binary rule-sets checked to their end (1030, 1031), the size of a DNS answer over HTTPS (1032); since r36: the devices of a balance told apart again and spread evenly (1033, 1034), their UDP past a server that passes none (1035), new versions of four copied libraries (1039), less work for each MB over TLS, WebSocket, XHTTP (1040, 1041, 1054–1057) and Hysteria2 (1051–1053), TLS as the browser of the hello (1042, 1044, 1045), UDP and its counts (1046, 1048–1050), a reload (1047), devices with one processor (1058), the answer of a server that refuses an upload (1059); same form as 05 |

Every patch ends with four trailers: `Pdk-Feature:` (the feature; a module of layer 03 and its hooks
in layer 02 share it), `Pdk-Zone:` (`core`, `protocols`, `groups`, `tools`, `build`, `other`),
`Pdk-Layer:` and `Pdk-Patch:`, its number, which `scripts/export-patches.sh` names the file by. A
patch that others went into keeps their texts under "NNNN of r34". The patches cut in r25 also list
the commits of the earlier series they were made of (branch `archive/r25-1.14-commits` of
podkop-net/sing-box).

Rules (`docs/RELEASE.md`): a fix of a feature goes into its patch (`git commit --fixup`, `git rebase
--autosquash`); a new feature is a new patch with the next number from 1001 on; the files come from
`scripts/export-patches.sh` (`git format-patch --no-renames`: quilt reads no git renames). A move to
a new tag is `git rebase --onto <tag> <previous tag>`, checked with `git range-diff`; layer 03 adds
only new files, so conflicts come from the patches that edit upstream files. Only the whole series
is checked: patches use names a later one defines (0306 needs 0409, 0307 needs 0415), and a few
lines of one feature still sit in the patch of another (noted below), so the trees up to 0419 do not
build; a bisect takes the branch of the separate commits. Since r28, 0701 and 0702 also hold the
lines of the link decoder (0307) and of the Features line (0207) for what they add.

What a program that embeds the engine relies on (podkop-exp: the Go API of the fork, the options it
writes, the environment, the formats and error texts it reads) is listed with its patch in
[EMBEDDING.md](EMBEDDING.md). A patch that changes any of it changes that page in the same commit
and is named under **embedding:** in the changelog entry of the release.

## 1.14.12 — 126 patches

### Layer 00: build

#### 0001 include: the podkop_slim and podkop_full sets of protocols and services
`build-slim` · since r1 (`podkop_full` since r9) · [patch](../patches/v1.14/0001-include-the-podkop_slim-and-podkop_full-sets-of-prot.patch)
- `podkop_slim` (package `podkop-engine`) registers what podkop uses: inbounds `tproxy`, `direct`,
  `mixed`; outbounds `direct`, `block` (since r19), `selector`, `urltest`, `socks`, `shadowsocks`,
  `trojan`, `vless`, `http` (since r15), `hysteria2`, `tuic`; no QUIC DNS servers, no services
  `api`, `ssm-api`, Hysteria2 realm, OOM killer, no Cloudflare Origin CA provider.
- A type left out is a stub: a configuration that names it fails with "… is not included in this
  build (podkop_slim)", for an outbound of the full set naming `podkop-engine-full`.
- `podkop_full` (package `podkop-engine-full`) adds back `vmess`, `snell`, `naive` (with
  `with_naive_outbound`), `tor`, `ssh`, `shadowtls`, `anytls`, `hysteria`.
- Every build loses the `resolved` service (here) and DNS server (in 0214). The call of
  `urltestgroup.RegisterURLTest` is here, its import in 0410.
- r34: sing-box 1.14.10 removed the CCM and OCM services, which were among the services outside
  podkop's sets; the OOM killer stays there.

#### 0002 go.mod: the podkop-engine forks of sing-vmess, quic-go, sing-quic, uTLS and x/crypto
`gomod` · since r9 · [patch](../patches/v1.14/0002-go.mod-the-podkop-engine-forks-of-sing-vmess-quic-go.patch)
- Every library sing-box takes from a copy of ours: the `replace` lines of `go.mod`, what the version
  of x/crypto brings with it, and `go.sum`. Until r34 each copy had a patch of its own. A program that
  embeds the fork repeats the replaces ([EMBEDDING.md](EMBEDDING.md)): a replace counts only in the
  main module. `scripts/check-fork.sh` checks that a copy is based on the version the fork requires.
- r35: `test/go.mod`, the module of the end-to-end tests, has the same `replace` lines: without them the
  tests of naive, hysteria2 and tuic do not compile. `go mod tidy` in `test/` writes the rest of it.

The versions below are those that this patch names: the ones of r35, and for x/crypto the one of r36. Four other copies have
a newer one since r36: 1039.

**sing-vmess** (since r9)
- `replace github.com/sagernet/sing-vmess => github.com/FiyeroT/sing-vmess v0.2.9-pdk.5`: under
  Vision in direct mode the copy loop reads the connection itself (splice, no buffer while idle;
  since r9). Each tag puts that commit on the version of sing-vmess the sing-box of its release
  takes: `pdk.4` (r31 to r34) on upstream f97239c, which sing-box 1.14.7 to 1.14.10 take, `pdk.5` (since
  r35) on 389585b06e6f, which 1.14.11 and 1.14.12 take. Upstream's commits between them write zeros into the
  padding of Vision and of the VMess header, which was old memory of the engine before (pieces of other
  connections, sent to the server), end the read of a mux session whose client is gone, and send no
  VMess request whose header could not be made.

**quic-go** (since r26: Chrome's QUIC suites in the order of the CPU)
- quic-go of podkop-net `v0.61.0-sing-box-mod.12-pdk.1`: the Chrome QUIC ClientHello (hysteria2,
  xhttp over HTTP/3) puts ChaCha20 first without AES hardware, as Chrome. Before, hysteria2 on an
  MT7621 moved a third less and cost 40 % more CPU a GB than on 1.13.

**quic-go and sing-quic** (since r27: the statistics of a QUIC connection)
- quic-go `pdk.2` adds `ConnectionStats` (the peer's 1-RTT packets that came, the numbers that did
  not); sing-quic of podkop-net `v0.7.2-pdk.1` is upstream 7e0a5869a5f4 plus
  `Client.ConnectionStats` for the hysteria2 and tuic clients.
- r31: sing-quic `v0.7.2-pdk.4` (upstream ffca1ff8aeb0): the hysteria2 and tuic clients also handle
  the datagrams they receive in the loop that receives them, as the servers do. A goroutine for
  each datagram let them pass one another on a system with two processors or more: of the echoes
  of 2000 numbered packets a second through an OpenWrt VM with 2 CPUs, 9030 of 18896 came after
  one sent later through Hysteria2 and 9210 of 18848 through TUIC (Shadowsocks: none); with pdk.4,
  none through either.
- r31: quic-go `v0.61.0-sing-box-mod.16-pdk.3`: a client connection is no longer blocked by streams
  nobody reads. The credit of the connection follows the data as it arrives (not as it is read),
  each stream stays bounded by its own window, and while more is unread than the connection's
  window, the streams unread longest are cut (STOP_SENDING), only those unread for 30 s at least. A
  slow device's relay reads its stream once every 1.1-1.3 MB divided by the device's rate (what half
  of the router's send buffer towards it holds: on a VM with the TCP settings of a Filogic 820, 20 s
  at 64 KB/s, 9 s at 128 KB/s), so 30 s keeps devices down to about 45 KB/s out of reach; a paused
  download never reads. With the windows of the Chrome profile the third paused download had
  stopped a Hysteria2 server for every device, against the servers of apernet (app/v2.14.0), Xray
  (v26.11.9) and sing-box (v1.14.7). TUIC, whose windows grow to the same 6 and 15 MiB without the
  profile, stopped from the third to the sixth against the servers of sing-box and Itsusinn/tuic
  (v2.1.0, on Quinn), and XHTTP over HTTP/3, which spreads its sessions over three QUIC connections
  with the Chrome profile, lost them one after another from the sixth against Xray. With pdk.3 none
  blocked up to 30 paused downloads, a slow reader and a player-like one among them were kept, and
  each server let a cut stream go within a second. Server connections are unchanged. `CancelRead`
  also lets go of the data already buffered for the stream, which a relay blocked on the device's
  side held before.
- r32: sing-quic `v0.7.2-pdk.5`: the two commits of `pdk.4` on upstream a512d1004402, the version
  sing-box 1.14.9 takes (the wrapping of QUIC errors and of the close of a stream, a lost read error
  of a Hysteria TCP request). Its third commit leaves the port mapping of a Hysteria2 realm (UPnP
  IGD and NAT-PMP through `github.com/libp2p/go-nat`, with goupnp, go-nat-pmp, go-ssdp, go-netroute
  and `encoding/xml`) out of a build with `podkop_slim` and without `podkop_full`: a stub of the
  same API whose `NewPortMapper` fails with `ErrPortMappingNotIncluded` (see 0506). quic-go stays
  at `pdk.3`: sing-box 1.14.9 still takes `mod.16`.
- r34: sing-box 1.14.10 takes the same quic-go (`mod.16`) and sing-quic (a512d1004402); the copies
  stay at `pdk.3` and `pdk.5`.
- r35: sing-quic `v0.7.2-pdk.6` on upstream 4e091c605615, which sing-box 1.14.11 takes: repairs of BBR (the
  phase that measures the delay, the credit for acknowledgements that come in lumps) and zeros in the padding of a
  Hysteria2 server. Two commits of ours are left in it, `Client.ConnectionStats` and the port mapping. The
  third, the datagrams handled in the loop that receives them (r31, `pdk.4`), is upstream's own now
  (1a2916e), for Hysteria too. quic-go stays at `pdk.3`: sing-box 1.14.11 still takes `mod.16`.
- r36: sing-box 1.14.12 takes sing-quic bde8d2c8158b, and `v0.7.2-pdk.7` stands on it (1039); quic-go is still `mod.16`.

**uTLS** (since r34)
- `replace github.com/metacubex/utls => github.com/podkop-net/utls v1.9.0-alpha.1-pdk.2`:
  metacubex/utls v1.9.0-alpha.1, the version sing-box 1.14.9 to 1.14.12 take, with two commits
  (branch `pdk-1.14.9` of podkop-net/utls).
- A private key for every classical key share. uTLS made a key for each classical share of a hello
  and kept the private key of the first one only. Firefox sends three shares, X25519MLKEM768,
  X25519 and P-256; a server that picked the P-256 one (one that prefers P-256, or offers nothing
  else) got a hello the client could not finish: `tls: invalid server key share`. On 2026-12-17
  `firefox` (Firefox 148) and the hello of Firefox 162 failed so against one of the 55 sites of the
  fingerprint study, the only failures of its 330 handshakes. The commit is
  refraction-networking/utls 360383f89 (2026-11-18; in no tag of refraction-networking/utls yet,
  not in metacubex/utls): the keys of the later classical shares are kept in `AdditionalEcdhe`, and
  the key exchange takes the key of the group the server picked. Its change to the ML-KEM-1024 key
  exchange is left out: this module has none.
- The server's Certificate hashed as received. uTLS wrote the Certificate into the transcript as it
  marshals the parsed message again: `status_request` before `signed_certificate_timestamp` in the
  leaf's entry, the extensions of intermediates and unknown ones dropped. BoringSSL sends
  `signed_certificate_timestamp` first. A hello that asked for both, against a server that stapled
  both in that order and did not compress its certificate with an algorithm the hello offers,
  failed with `tls: invalid signature by the server certificate`: `safari` (Safari 26.3, which
  offers zlib only) against one.one.one.one, with r33 too; `chrome`, `firefox` and `edge` passed
  because that server compresses with brotli, and a compressed certificate was hashed as
  received. The copy holds the Certificate as received and writes it to the transcript once it is
  known not to be a CompressedCertificate (refraction-networking/utls master has the same code).
- REALITY is touched by neither: the REALITY server of Xray-core answers with an X25519 key whatever
  group its target picked, and its Certificate is made by Go's TLS, in the order uTLS marshals.
- Tests: the copy's own
  `TestServerCertificateTranscript` (five cases: OCSP before SCT, SCT before OCSP, an unknown
  extension in the leaf, an extension on an intermediate, SCT first after a CertificateRequest;
  each with and without zlib offered) fails in 8 of its 10 subtests without the fix; uTLS's whole suite passes with it.
  Against the 55 sites, every fingerprint, with the roots of Debian and with those of OpenWrt
  24.10.8: 275 of 275 handshakes with each, where r33 failed the two cases above.

**cronet-go** (since r35, NaiveProxy)
- `replace github.com/sagernet/cronet-go => github.com/podkop-net/cronet-go v0.0.0-pdk.1`: upstream's
  main c5c3f24f with two commits (branch `pdk-r35` of podkop-net/cronet-go). One adds the headers
  Chromium generates, which upstream publishes on another branch only. The other gives the
  `NaiveClient` the receive windows of a stream and of the connection apart (`StreamReceiveWindow`,
  `ConnectionReceiveWindow`), for 1015; the names are those of upstream's branch `dev`. Upstream's main
  also has a repair of the padding of NaiveProxy that the version of sing-box 1.14.10 to 1.14.12 lacks.
- `cronet-go/all` and the `cronet-go/lib/…` modules (Chromium itself) stay upstream's. Only a build with
  `with_naive_outbound` compiles the library: without the line such a build stops with
  `unknown field StreamReceiveWindow`, and every other build does not need it. The tag is a `v0.x.y`:
  Go takes only `v0` and `v1` for a module without a major version in its path.

**x/crypto** (since r34, 32-bit MIPS)
- `replace golang.org/x/crypto => github.com/podkop-net/crypto v0.57.0-pdk.4` (r34 and r35: `pdk.3`): golang.org/x/crypto
  v0.57.0 with eight commits that change only mips and mipsle with the gc compiler and without
  `purego` (branch `pdk-v0.57.0` of podkop-net/crypto); every other target builds v0.57.0 as it is.
  The requirement of x/crypto goes from v0.55.0 to v0.57.0, the version the copy is of; `go mod
  tidy` takes with it x/term v0.46.0, x/text v0.42.0, x/mod v0.41.0, x/sync v0.23.0 and x/tools
  v0.49.0, the versions podkop-exp's backend already builds with.
- `internal/poly1305` on five 26-bit limbs (the method of poly1305-donna-32): each product is one
  32 × 32 → 64-bit multiply, which MIPS32 has; the generic code multiplies 64-bit limbs, which a
  32-bit CPU builds from several multiplies and carries. On an MT7621: Poly1305 alone 20.3 → 34.9
  MB/s.
- `chacha20` with a quarter round the compiler inlines: on MIPS `math/bits.RotateLeft32` is no
  intrinsic, its masked shift put `quarterRound` over the inlining budget, and every 64-byte block
  made 80 calls with their arguments on the stack. The rotations are written as two shifts and an
  OR, which is what `RotateLeft32` compiles to there; the arithmetic is the same. On an MT7621:
  ChaCha20 alone 10.1 → 24.4 MB/s.
- On mipsle, the assembly of Go CL 585755 for both (ChaCha20 from Linux's chacha-core.S, Poly1305
  from WireGuard's poly1305-mips.S; in r36 both are newer, see below). ChaCha20 has two forms, one with the rotate instruction of
  MIPS32 release 2 and one without, chosen once from the `isa` line of `/proc/cpuinfo`: the rotate
  form only for release 2 or later, because an emulated 4Kc decodes ROTR as a shift and gives a
  wrong key stream without a fault, so the CPU's own word decides. `XCRYPTO_CHACHA20_MIPS=r1` or
  `go` takes the form every MIPS32 CPU runs or the generic Go code (a CPU whose kernel names its
  release wrongly, and checks); the rotate form cannot be forced. The form taken is not logged
  (x/crypto has no logger). On an MT7621 (1004Kc, the rotate form): the AEAD seals 13.4 MB/s with
  the Go code above and 35.1 MB/s with the assembly, Poly1305 alone 31.8 → 144.5 MB/s. Big-endian
  MIPS keeps the Go code. `NOTICE.mipsle` carries the MIT text under which the copy takes the two
  assembly files ("GPL-2.0 OR MIT"; Poly1305 since `pdk.4` under BSD-3-Clause, whose text is there too).
- r36, `pdk.4`, on mipsle: the same bytes in fewer instructions. Poly1305 is the block function of the Linux kernel of
  today (`poly1305-mips.pl`, v6.12) in place of WireGuard's older one. ChaCha20 loads and stores whole words when both
  sides are aligned, no instruction uses a word that the one before it has loaded, and the part of the first round that
  does not depend on the counter is made once for a packet. `Seal` and `Open` put what is shorter than a block together in
  whole blocks. Counted under qemu-user (24Kc, the rotate form), a `Seal` of 1,290 bytes takes 7.0 % fewer instructions
  when the memory is not aligned to a word and 8.8 % fewer when it is; one of 16,385 bytes 5.0 and 7.2 % fewer, one of
  64 bytes about 15 %. On an MT7621 (1004Kc, the rotate form, 30 December 2026) the cipher alone is 8.6 % faster with
  memory that is not aligned, the usual case in the engine (2 to 12 % in twelve cells: `Seal` and `Open`, 1,290 to 16,385
  bytes, one thread and four), and 11.4 % with aligned memory; 40,000 random cases gave the bytes of the generic code. By
  calculation that is about 1 to 3 % of the engine's processor time; the transfers of r36 in
  [BENCHMARKS.md](BENCHMARKS.md#r36-against-r35-on-three-routers-december-2026) have it, its own share was not measured. More tests come
  with it: every length up to 1,100 bytes at each offset, Poly1305 against `math/big`, the end of the counter, and `Seal`
  and `Open` against the generic ones.
- What gains: what uTLS (REALITY, TLS with a fingerprint) and quic-go (Hysteria2, TUIC, XHTTP over
  HTTP/3) encrypt with ChaCha20-Poly1305 on such a CPU. With the REALITY order of 0904 an MT7621
  router downloaded through VLESS REALITY 71–95 % faster at 53–63 % less engine CPU a GB than with
  r33 (the Go code); the assembly took another 14–37 % off the engine's CPU a GB of REALITY, XHTTP,
  Hysteria2 and Vision and gave 5–31 % more speed. On a GL-MT6000 (arm64, AES in hardware, Go's own
  ChaCha20 assembly) r34's engine CPU a GB equals r33's within 4 %, but for XHTTP uploads (−11 %).
- Tests: each change comes with a test against the generic code; x/crypto's own tests of chacha20,
  chacha20poly1305, internal/poly1305, poly1305 and nacl pass on mips and mipsle under qemu-user
  (soft and hard float, both forms of the assembly, the rotate form also taken by the package itself
  from a `/proc/cpuinfo` of release 2, release-1 CPU models with the release-1 form) and with
  `purego`, and so do the Wycheproof vectors of ChaCha20-Poly1305 and XChaCha20-Poly1305 in each
  form; a test on every target holds the layout the Poly1305 assembly reads. The control, the
  rotate form on a release-1 CPU model, fails with "the key streams differ". The fork's CI
  (`fork.yml`) runs x/crypto's ChaCha20 and Poly1305 tests for 32-bit MIPS under qemu-user, and
  `scripts/check-fork.sh` checks that each copy in the fork's `go.mod` (`replace A => B
  <base>-pdk.N`) is based on the version of A the fork requires.

### Layer 01: upstream fixes

#### 0102 tls: certificate_sha256, a pin of the whole server certificate
`backport-certificate-sha256` · since r28 · [patch](../patches/v1.14/0102-tls-certificate_sha256-a-pin-of-the-whole-server-cer.patch)
- Upstream e7ad8a875 of sing-box 1.15.0-alpha.13, carried back as it is: the outbound TLS option
  `certificate_sha256`, the SHA-256 of the server's whole certificate (base64, a list), and the
  inbound `client_certificate_sha256`. A pinned server is taken without the roots, a self-signed
  one too; with `certificate` or `certificate_path` it is refused.
- Upstream pins the leaf; 0702 takes a pinned CA of the chain as well, as Xray does.
- r34: sing-box 1.14.10 simplified the transports of its HTTP client; the pin sits in the new
  darwin transport (`common/httpclient/apple_transport_darwin.go`, code no CI of this repository
  compiles), and the white-box test of the region upstream deleted went with it.
- r35: `client_certificate_sha256` alone makes an inbound ask for the certificate, as upstream's three options do
  since 1.14.9 (b56c82600); up to r34 an inbound with it and without `client_authentication` served every client.
  Beside `client_certificate` or `client_certificate_path`, and for a REALITY server, the configuration is
  refused. Upstream has the same on its branch testing (54b3041d6).

### Layer 02: hooks in upstream files

Each patch holds the call sites of one layer-03 module; the module's entry says what it does. Four
small features are whole in this layer and follow the list.

- **0201** `dns-udp` → 0301: `dns/transport/udp.go`. [patch](../patches/v1.14/0201-dns-udp-hooks-in-upstream-files-a-socket-per-query-a.patch)
- **0202** `dns-nat` → 0302: `route/dns.go`; also the `dns.IsLoggedFailure` checks of 0304. [patch](../patches/v1.14/0202-route-hooks-in-upstream-files-the-DNS-of-a-NAT-sessi.patch)
- **0204** `dns-log` → 0304: `dns/client.go`, `dns/router.go` (since r31 also the two lines sing-box
  1.14.7 writes for a failed exchange of the rules mode); also the `ipv6IfNoIPv4` field of
  0310. [patch](../patches/v1.14/0204-dns-hooks-in-upstream-files-a-failed-exchange-logged.patch)
- **0205** `box-memory` → 0305: `box.go`; also `Box.StartWithoutClose` (since r16), a Go API: a box
  whose start failed is left to the caller to close (and to bound how long that takes); `Start`
  closes as before. [patch](../patches/v1.14/0205-box-hooks-in-upstream-files-the-Go-memory-limit-and-.patch)
- **0206** `xhttp` → 0306: `constant/v2ray.go`, `go.mod`, `option/v2ray_transport.go`,
  `transport/v2ray/transport.go` (type `xhttp`, client only). [patch](../patches/v1.14/0206-xhttp-hooks-in-upstream-files-the-client-of-Xray-s-X.patch)
- **0208** `ruletext` → 0309: `constant/rule.go`, `route/rule/rule_set_local.go`,
  `rule_set_remote.go`; also the switch of local binary sets to `srs.ReadSets` of 0419. [patch](../patches/v1.14/0208-rule-set-hooks-in-upstream-files-the-format-text.patch)
- **0209** `dns-ipv6` → 0310: `dns/client.go`, `dns/router.go`, `option/dns.go`. [patch](../patches/v1.14/0209-dns-hooks-in-upstream-files-ipv6_if_no_ipv4.patch)
- **0211** `cachefile-files` → 0312: `experimental/cachefile/cache.go`. [patch](../patches/v1.14/0211-cachefile-hooks-in-upstream-files-the-content-of-a-r.patch)
- **0213** `hot-swap` → 0314: `box.go`, `common/dialer/detour.go`. [patch](../patches/v1.14/0213-box-hooks-in-upstream-files-outbounds-replaced-while.patch)
- **0214** `dns-group` → 0316: `constant/dns.go`, `dns/router.go`, `include/registry.go` (types
  `group`, `provider`; the `resolved` DNS server leaves the registry). [patch](../patches/v1.14/0214-dns-hooks-in-upstream-files-the-transports-group-and.patch)
- **0215** `probesock` → 0317: `common/dialer/default.go`, `common/dialer/resolve.go`. [patch](../patches/v1.14/0215-probesock-hooks-in-upstream-files-the-TCP-of-a-probe.patch)

#### 0203 listener: an output queue of 1024 UDP packets
`listener-udp` · since r7 · [patch](../patches/v1.14/0203-listener-an-output-queue-of-1024-UDP-packets.patch)
- The output queue of a UDP listener holds 1024 packets instead of 64 (a burst of 70 DNS answers
  lost some): `udpOutputQueueSize` in `common/listener/listener.go`, `listener_udp.go`, and its test.

#### 0207 version: list the features of this build
`version` · since r11 · [patch](../patches/v1.14/0207-version-list-the-features-of-this-build.patch)
- `sing-box version` ends with
  `Features: urltest.fallbacks,urltest.download_url,transport.xhttp,tools.decode-link,tls.utls-fallback`;
  a name is never removed or given another meaning. r35 adds none.

#### 0210 hysteria, hysteria2, tuic: a uTLS fingerprint is dropped with a warning
`hysteria-utls` · since r18 · [patch](../patches/v1.14/0210-hysteria-hysteria2-tuic-a-uTLS-fingerprint-is-droppe.patch)
- On `hysteria`, `hysteria2` and `tuic` a uTLS fingerprint is dropped with a warning: quic-go
  builds the ClientHello, and every connection failed (`unsupported usage for uTLS`).
- The line of `protocol/hysteria/outbound.go` and the test; hysteria2 and tuic get the line in 0409,
  the function is `tls.QUICClientOptions` of 0306.

#### 0212 route: a chain with a URL test is dialed through the URL test
`route-chain` · since r18 · [patch](../patches/v1.14/0212-route-a-chain-with-a-URL-test-is-dialed-through-the-.patch)
- sing-box (still 1.14.12) dials the member a group selected, past the group; here a chain is dialed
  through its first URL test group (`dialTarget`, `route/route.go`), which judges the dials of its
  members itself. Until r34 the two calls of it sat in 0406; since r35 they have a test of their own
  (`TestRoutedConnectionDialedThroughTheURLTest`).
- r31: `route/choice.go`, `resolveConnection`: the chain of a routed connection asks a group that
  chooses the outbound of each connection itself (`adapter.OutboundChooser`, the URL test of 0410)
  for its choice, and the context carries the choice to the dial through the group; the chain is
  what the records of the connection are made of (`route/route.go`, `adapter/experimental.go`).
- A dial error of a `block` outbound is logged at debug, as the `reject` action is (since r19).

### Layer 03: own modules

#### 0301 dns/udp: a socket per query, a query sent again while no answer came
`dns-udp` · since r4 · hooks: 0201 · [patch](../patches/v1.14/0301-dns-udp-a-socket-per-query-a-query-sent-again-while-.patch)
- A plain UDP DNS server reached without a proxy (no `detour`, or a detour to `direct`) gets a
  socket of its own for each query, random port and ID, at most 256 at once; through a proxy the
  shared session stays.
- While no answer has come, the same datagram is sent again 1 s and 3 s after the first; the
  caller's deadline cuts the schedule short.

#### 0302 route: the DNS of a NAT session answered off the reading loop
`dns-nat` · since r5 · hooks: 0202 · [patch](../patches/v1.14/0302-route-the-DNS-of-a-NAT-session-answered-off-the-read.patch)
- DNS hijacked from a UDP session of an inbound's NAT table (`direct`, `mixed`, `socks`) is
  answered by a packet handler of the session, as in sing-box 1.13, not by a loop per session that
  kept three goroutines, a timer and buffers for 10 s after each answer; the exchange runs off the
  loop that reads the inbound.
- Without a `sniff` action before `hijack-dns`, the opening packet is read before the handler is
  set and the queue 20 ms more, so that no query is left without an answer.

#### 0304 dns: a failed exchange logged once per server, with a count
`dns-log` · since r9 · hooks: 0204 · [patch](../patches/v1.14/0304-dns-a-failed-exchange-logged-once-per-server-with-a-.patch)
- The first failure of a server is logged at once with its query; while it goes on failing, one
  line every 10 s counts the failures and shows the last one. A query its caller gave up is no
  failure; callers do not log a failure again.

#### 0305 box: the Go memory limit follows the memory the system can still give
`box-memory` · since r9 · hooks: 0205 · [patch](../patches/v1.14/0305-box-the-Go-memory-limit-follows-the-memory-the-syste.patch)
- The soft memory limit of Go is set to the memory of Go now plus what the system can still give
  (`MemAvailable` or the room under the cgroup limit, the smaller) minus the most pages of the
  binary ever resident; computed again after every garbage collection, never below what cannot be
  freed plus the smallest heap goal (4 MiB at GOGC=100).
- `GOMEMLIMIT` or `experimental.debug.memory_limit` switch it off. Linux only, not Android.

#### 0306 xhttp: the client of Xray's XHTTP transport
`xhttp` · since r11 · hooks: 0206 · [patch](../patches/v1.14/0306-xhttp-the-client-of-Xray-s-XHTTP-transport.patch)
- V2Ray transport `xhttp`, client side, as Xray-core v26.9.9 puts it on the wire: `mode` `auto`
  (default), `packet-up`, `stream-up`, `stream-one`; HTTP/1.1, HTTP/2, HTTP/3 (BBR, Chrome QUIC
  profile); TLS and REALITY. Option names as in sing-box-extended.
- Options: `host`, `path`, `headers`, the `x_padding_*`, `session_*`, `seq_*`, `uplink_*` fields,
  `sc_*` limits, `download` (the download leg via another server), `xmux` (`max_concurrency`,
  `max_connections`, `c_max_reuse_times`, `h_max_request_times`, `h_max_reusable_secs`,
  `h_keep_alive_period`); server fields are read and ignored; what Xray refuses fails `sing-box check`.
- Browser-like request headers: Chrome's, unless `User-Agent` names `firefox`, `safari`, `edge`,
  `curl` or `golang`.
- `Close` is a reset; idle pooled connections close with those of an unreferenced outbound (since
  r18). Also defines `tls.QUICClientOptions` of 0210. An error XHTTP hides still tells
  `tls.ErrRealityVerification` (since r29).
- r31: over HTTP/3 a finished request takes its release off the context of the request. The packets
  a session uploads are requests under one context, the session's, which kept a function for each
  until the session ended: 17 MB an hour at 1 MB/s of upload on an OpenWrt VM
  (`TestXHTTPHTTP3RequestLeavesNothingOnContext`).
- The receive window of a stream (r31, a patch of its own until r34):
  - A download is a stream, and the server may send a window of it before this side has read it; a
    device that stops reading (a paused download, a phone on weak Wi-Fi) leaves that much in memory
    while the stream is open. The HTTP/2 client's window is 4 MiB a stream with 1 GiB a connection:
    20 paused downloads took the process from 34 to 119 MB on an OpenWrt VM (through Shadowsocks:
    1.4 MB for the 20).
  - The window of a connection is taken when the connection is opened, by the memory the system can
    still give then (sing's `memory.Available`): a 32nd of it, at least 1 MiB, at most the library's
    4 MiB. An MT7621 with 128 MB gets 1.7 MiB, an x86 VM with 128 MB 1 MiB. HTTP/3 takes it as the
    most the window of a stream grows to; with the Chrome profile the windows announced stay
    Chrome's. No option: what a download left unread holds when memory runs short is 0909's to take.
  - r35: with nothing left (`MemAvailable` at 0) the window is 1 MiB. Until r34 that was taken for "not
    known", and the connection got the library's window, the largest.
  - The cost is speed on a long path, a window a round trip: with 50, 100 and 200 ms added to the
    round trip a download ran at 70, 36, 18 MB/s with 4 MiB, 37, 19, 9.7 MB/s with 2 MiB, 19, 9.8,
    5.0 MB/s with 1 MiB, 9.7, 5.0, 2.5 MB/s with 512 KiB.

#### 0307 tools decode-link: share links to outbounds
`decode-link` · since r11 · [patch](../patches/v1.14/0307-tools-decode-link-share-links-to-outbounds.patch)
- `sing-box tools decode-link [link]` (or stdin) prints the outbound of a share link as JSON
  (`--compact`): `vless`, `trojan`, `ss`, `socks`, `hysteria2`/`hy2`, `tuic`, `http`/`https`; with
  every outbound built in also `vmess`, `hysteria`, `anytls`, `naive+https`/`naive+quic`.
- The outbound is built as `sing-box check` builds it, so this binary accepts what is printed.
  Exit 0 printed (warnings on stderr), 2 the link cannot be used, 1 anything else; messages never
  repeat the link.
- `sb.<option path>` sets an option a link has no parameter for (`sb.tls.fragment=1`); the `extra`
  of XHTTP links and the `encryption` of VLESS links are read. Link keys: `docs/LINKS.md`.
- Since r28 links also give `finalmask` (`fm`), `certificate_sha256` (`pcs`, `pinSHA256`) and
  `certificate_server_name` (`vcn`); those lines are in 0701 and 0702.
- r35: a VMess link that names no packet encoding gives `packet_encoding: "xudp"` (1009), and
  `insecure-concurrency` of a NaiveProxy link is 4 at most, with a warning (1014).

#### 0309 rule-set: the format text
`ruletext` · since r15 · hooks: 0208 · [patch](../patches/v1.14/0309-rule-set-the-format-text.patch)
- `"format": "text"`, remote or local: a domain or IP/CIDR a line, `#` and `//` comments. A domain
  (also `.x` or `+.x`) matches itself and its subdomains, an address by destination.
- Other lines are left out with one warning; a list without a single item (a block page) is an
  error. Names go into the trie of 0418, addresses into a `cidrset` (0419).

#### 0310 dns: ipv6_if_no_ipv4
`dns-ipv6` · since r17 · hooks: 0209 · [patch](../patches/v1.14/0310-dns-ipv6_if_no_ipv4.patch)
- `dns.ipv6_if_no_ipv4` (default off): under `ipv4_only` an AAAA question goes out when the A
  question of the name, through the same server, got no A record; a lookup of such a name takes
  its IPv6 addresses. FakeIP servers are left out; A and AAAA share one exchange through the cache.

#### 0312 cachefile: the content of a remote rule-set in a file of its own
`cachefile-files` · since r18 · hooks: 0211 · [patch](../patches/v1.14/0312-cachefile-the-content-of-a-remote-rule-set-in-a-file.patch)
- The content of a remote rule-set lives in `<cache file>.rule-sets/<tag>-<hash>`, the bucket
  `rule_set_file` keeps the rest (in bbolt a list took three times its size). Written as `.new`,
  synced, renamed, then recorded: a file whose size differs from its record is downloaded again.
- Lists of an earlier version are moved into files at start and the database compacted; an
  earlier version finds no record and downloads the list.

#### 0314 box: outbounds replaced while the box runs
`hot-swap` · since r19 · hooks: 0213 · [patch](../patches/v1.14/0314-box-outbounds-replaced-while-the-box-runs.patch)
- Go API `Box.UpdateOutbounds`: builds and starts outbounds and puts them in place of those of
  their tags, adds and removes tags. Connections routed later use the new objects, earlier ones
  keep their chain.
- A replaced outbound closes when no listed connection uses it, after 2 minutes at least and
  24 hours at most; a replaced urltest group hands its choice to its successor.
- A `detour` finds the outbound of its tag at every dial. An update that leaves an outbound
  depending on one replaced or removed, or over the limit of kept outbounds (`ErrTooManyKept`), is
  refused; a refused or failed update changes nothing.
- Since r28 a `balance` group gets its balancer back when the update that replaced it is undone
  (a later start stage failed); before, it balanced no more.
- Since r31 a DNS server whose `detour` is an outbound the update replaces or removes is reset
  (`Box.resetDNSServersThrough`, by the `References` of the transport): the connections it dialed
  through the outbound of before are closed, and its next query dials through the outbound that
  has the tag now. Such a connection (DNS over HTTPS, TLS, TCP, UDP) carries many queries, and
  the replaced outbound is retired, so nothing ended it: the server kept asking through a group
  that no longer tests or chooses, on the member it was on at the time of the update. The servers
  without a detour, or through an outbound that stays, keep their connections.

#### 0316 dns: the transports group and provider
`dns-group` · since r21 · hooks: 0214 · [patch](../patches/v1.14/0316-dns-the-transports-group-and-provider.patch)
- DNS server `group`: `servers` (tags), `strategy` `order` (default) or `fastest` (smoothed answer
  time). NOERROR and NXDOMAIN are answers, another rcode moves on, an error or timeout is a
  failure; an attempt waits 4 × the smoothed time, 1.5–3 s.
- After a timeout with more than one candidate left, the rest are asked together (since r25). A
  member that fails twice is set aside and probed after 30 s, up to every 5 minutes.
- With `SING_BOX_DNS_FALLBACK`, a query every member failed goes to the provider's servers.
- DNS server `provider` (no options): the provider's servers netifd knows, as 0404 reads them. Both
  types expose their state to an embedding program (`adapter.DNSGroupTransport`,
  `adapter.DNSProviderTransport`).
- r33: a step that is not the group's last one (an attempt with another member or the provider's
  servers after it, and the members asked together when the provider's servers follow) takes no
  more than half of the time its caller has left (`stepTimeout`); a caller without a deadline and
  a caller with more than twice the attempt's time change nothing, so a query of a device (10 s)
  keeps its timeouts. A member that gives no answer in the shortened time is counted as failed, as
  0404 counts a server that used up its half (`primaryTimeoutWithin`); a member cut by the
  caller's own deadline before its time is still counted for nothing. The case: the name of a DNS
  server is looked up inside one attempt of whoever asks that server (3 s in a group, 3.5 s in
  0404), and a group that resolves such names (`domain_resolver`) gave its first member the same
  3 s, so both ended together and its second member was never asked; after two such failures the
  server by name was set aside for 30 s. On a closed stand (an OpenWrt container on arm64) with
  the first member of the resolving group silent: the first device question answered in 1.51–1.52 s
  by the server by name and 61 of 61 over two minutes, for three lists; with r32 the first
  questions lost or 3.0–3.9 s, the server by name from 30–40 s, and no answer for about 25 s (8
  questions) where nothing else was left (`lab/runs/2026-12-16-bootstrap-matrix`, m4 and m4c).
- Limit (since r25, more visible with r33): the members asked together after a timeout are raced,
  the first reply is taken and their order does not decide. On the stand the last member of three
  answered before the provider's servers, which first read netifd over ubus.

#### 0317 probesock: the TCP of a probe connection, for the loss of a member
`probesock` · since r24 · hooks: 0215 · [patch](../patches/v1.14/0317-probesock-the-TCP-of-a-probe-connection-for-the-loss.patch)
- A loss probe (urltest `loss`, `balance`) dials its TCP connection with a capture: a packet socket
  with a BPF filter for that connection (headers only; needs CAP_NET_RAW), counting
  retransmissions and reordering (told by the least RTT). Linux only.
- Its receive window is held small during the probe, then let grow to the system maximum; DNS
  lookups of a probe dial do not inherit the probe.
- Since r28 the far end cannot hold the probe or grow its memory: the counter keeps a bounded
  number of holes and fills (past either the probe is not counted), and the drain after the stop
  ends at the first packet stamped after it, at a limit at the latest.
- r31: the protocol of the capture socket is in the byte order of the network on a big-endian
  processor too. `htons` swapped the bytes whatever the processor: on MIPS of ath79 the socket was
  bound to a protocol no packet has, and the capture of every probe counted nothing.

### Layer 04: behaviour changes in upstream files

#### 0401 tls: uTLS and REALITY clients as Xray and the browsers do
`utls-reality` · since r1 · [patch](../patches/v1.14/0401-tls-uTLS-and-REALITY-clients-as-Xray-and-the-browser.patch)
- REALITY keeps the X25519MLKEM768 key share (Xray-core v26.9.8+ servers reject a ClientHello
  without it) and announces client version 26.3.27. sing-box 1.14.5 keeps the key share too but
  announces 1.8.2, which Xray-core v26.7.11–v26.9.7 refuse by default; the version here stays.
  Taken from 1.14.5: the configured clock and roots in the verification and the session ID.
- `firefox` = Firefox 148 (up to r33), `safari` = Safari 26.3 (Xray-core's specs from
  refraction-networking/utls@aa6edf4); `random` picks chrome, firefox or safari; `randomized`
  offers X25519MLKEM768 with its key share and always sends ALPN; chrome, edge, ios, qq, 360 and
  android are built from their specification. Since r34 (0915) `chrome` is Chrome 155, `firefox`
  Firefox 162 and the new `edge159` Edge 159; `safari` stays Safari 26.3.
- After the handshake the ClientHello, the key-share private keys and the extensions are released;
  TLS dialer connections get the badtls read waiter (no buffer while idle), which reads a pending
  alert after data as crypto/tls does.
- With REALITY, `android` and `360` are an error (TLS 1.2 hellos), `edge`, `ios`, `qq` a warning
  (since r35 only where the fingerprint fallback does not go on to another hello: 1001);
  a `short_id` over 16 hex digits is an error; `alpn` applies only to `randomized`.

#### 0402 rule-set: the download, the start and the update of remote rule-sets
`rule-set` · since r2 · [patch](../patches/v1.14/0402-rule-set-the-download-the-start-and-the-update-of-re.patch)
- A remote rule-set whose first download fails starts empty, retried after 5, 10, 20 s, then every
  30 s; then `SING_BOX_RULESET_RECOVERED_HOOK` runs once (tags in `SING_BOX_RULESET_TAGS`). With
  `SING_BOX_RULE_SET_START_EMPTY`, a set with nothing cached starts empty at once.
- A fetch is cut after 30 s without data; the start waits 30 s at most. A declared length over
  50 MiB or a binary set without the `.srs` magic is refused before it is read, naming size,
  `Content-Type` and first bytes.
- An answer 304 writes only the time (bucket `rule_set_checked`); the download is an external
  connection, which a URL test switching members does not cut.
- Updates run 5 at a time, lists of 1 MiB and more one at a time; a failing set logs once, then a
  count every 10 minutes. `Router.UpdateRuleSets` (Go API) updates every remote set now; a set
  closed while it reads stops.
- `rule.RemoteStart` in the context of a box tells the empty start over the environment (since r29).
- Since r30 on upstream's atomic content of a set (sing-box 1.14.5, which fixed the same race): a
  match, the metadata and the content for rule-set items read without a lock or an allocation; a set
  closed while its new content is stored holds none. The rules of a set no rule uses are dropped and
  its metadata kept (upstream drops both): a program reads what a list holds also of a rule that is
  off.
- r31: the times of the updates (`rule_set_updater.go`). A set is due by the clock of the wall, read
  again within an hour: a router that starts with an old clock and sets it later kept the wait it
  counted at the start. A failed update is tried again after 5 s, doubling to 30 min and never above
  `update_interval`: a set with a list waited a whole interval, one without was tried every 30 s for
  ever, through every way of its download. A network reset tries what failed at once
  (`RuleSetUpdater.ResetNetwork`, called by `Router.ResetNetwork`).
- r31: the code of this patch is in files of its own (`rule_set_remote_load.go`,
  `rule_set_remote_fetch.go`, `rule_set_updater_loop.go`, `rule_set_heavy.go`). Upstream's
  `rule_set_remote.go` and `rule_set_updater.go` keep their declarations with the hooks, 43 and 12
  added lines where there were 466 and 214; the functions written anew here (`loadBytes`,
  `updateOnce`, `fetch`, `loopUpdate`, `waitUntilNext`) are deleted there, so a change of upstream
  to one of them is a conflict of the patch and not a quiet merge, as one was at 1.14.5.
- r31: one list of 1 MiB or more is parsed at a time, by the size of the text that is parsed
  (`parseTurn`): a remote list and a file, at the start and at an update. The turn went by what a
  set held, so sets that held nothing (a start without a cache) and the lists the start reads were
  parsed five at a time.
- r32: sing-box 1.14.8 watches the files of local rule-sets with one watcher of the updater
  instead of one in each set, and reloads a set through its `updateOnce`; this patch's updater
  carries that watcher beside its own fields. A set closed while a reload runs still keeps no
  rules, and the file is parsed in its turn (`parseTurn`). An updater that holds local rule-sets
  alone runs no loop: `UpdateNow` returns an empty summary at once instead of waiting for a loop
  that never answers.

#### 0403 dns: the TCP, TLS and HTTPS transports under loss
`dns-transport` · since r5 · [patch](../patches/v1.14/0403-dns-the-TCP-TLS-and-HTTPS-transports-under-loss.patch)
- A pipelined TCP or TLS connection carries at most 16 queries in flight, more get a connection of
  their own (Yandex DNS over TLS resets one with about 20). Since r30 a query takes its place when it
  is dispatched: sing-box 1.14.5 starts each exchange on a goroutine, and a burst counted by the
  queries already registered passed the limit.
- DoH resets its transport on a timeout only when no later query was answered (by the monotonic
  clock), and asks a query again once when the server closed HTTP/2 without a GOAWAY.

#### 0404 dns: the provider's DNS as the fallback of a server reached through the WAN
`dns-provider` · since r4 · [patch](../patches/v1.14/0404-dns-the-provider-s-DNS-as-the-fallback-of-a-server-r.patch)
- With `SING_BOX_DNS_FALLBACK` (the init script sets it when podkop is installed), a query a
  directly reached server fails (timeout, refused or reset, TLS or HTTP error; SERVFAIL retried
  but not counted) goes to the provider's DNS servers.
- Only a plain socket to a public address or name qualifies: no detour other than `direct`, no
  `bind_interface`, `routing_mark`, bind address or netns. Proxied, VPN and private resolvers
  behave as without the patch; members of a `group` (0316) have no fallback of their own.
- Provider servers come from netifd over ubus: of the device sing-box binds to, or of every
  uplink, each asked through its uplink, the fastest first; read again at most once in 30 s.
- The server gets 3.5 s, the provider 3 s, provider answers live 60 s at most. Two failures in a
  row (only for names the provider resolved) set the server aside, probed after 30 s up to every
  5 minutes. Every message is a warning.
- r31: a query whose caller gives it no more than those 3.5 s is split, half for the server and
  the rest for the provider (`primaryTimeoutWithin`), and the failure of the server is counted. The
  deadline of the caller ended the server's turn: the provider was never asked. Such callers are
  the lookups of the names of DNS servers (a DoH or DoT server given by name resolves it inside
  its own turn): behind an uplink that drops port 53 to the bootstrap server such a server never
  got its address, though the provider would have given it.

#### 0405 fakeip: a store that answers from memory and saves in the background
`fakeip` · since r6 (the store in memory since r7) · [patch](../patches/v1.14/0405-fakeip-a-store-that-answers-from-memory-and-saves-in.patch)
- Upstream's FakeIP server with `TableStore` in place of its store: the whole table in memory, saved
  to the cache file in the background. Since r30 all of it is new files and one line of
  `include/registry.go`: `RegisterTableTransport` registers `NewTableTransport`, which builds the
  server with upstream's `NewTransport` (its checks of the options) and puts the store in; the methods
  of the cache file are in a file of their own, a reset of the file told by its database.
- New names are answered while the file cannot be written; after a crash or kill, addresses that
  may have been given out are held back (the saved position runs 1024 ahead).
- A record unused for 24 h is removed; at most 65536 records a range. `Peek` tells an address
  without giving one; the Clash API FakeIP flush resets the store in memory too (upstream's flush,
  since 1.14.6 for every FakeIP server). A name given out while a reset resets the file keeps its
  record, and the reserve is saved again before the next new name (r30).
- r31: a range with neither a saved position nor a saved address (no storage, a new or a replaced
  cache file, another range) begins at a place of its ring drawn at random (`startAnywhere`), not
  at its first address: the table of before is lost then, clients may still hold its addresses,
  and those very addresses went to other domains at once. A range with a saved position goes on
  from it; a flush keeps the position, as before.

#### 0406 route: a FakeIP address without a record goes by the sniffed domain
`fakeip-route` · since r7 · [patch](../patches/v1.14/0406-route-a-FakeIP-address-without-a-record-goes-by-the-.patch)
- A connection to a FakeIP address whose record is gone goes by the domain a `sniff` rule finds
  (TLS, HTTP, QUIC); without one it is refused after the rules, with a warning that says why.

#### 0407 sniff: bounded, panic-safe, buffers given back
`sniff` · since r8 · [patch](../patches/v1.14/0407-sniff-bounded-panic-safe-buffers-given-back.patch)
- The CRYPTO frames of a QUIC Initial are bounded (65535 bytes); a UDP sniff reads 16 packets at
  most; the TLS sniffer stops the server handshake once the ClientHello is parsed.
- A panicking sniffer fails its connection, not the process; its stack is logged once a minute.
- A datagram that is no DNS query goes on to the other sniffers (DTLS, NTP); sniffed buffers go back
  when matching the rules fails.
- r32: sing-box 1.14.9 bounds a UDP sniff itself, at 16 packets under one deadline for the whole
  sniff, and reassembles the CRYPTO frames of a QUIC Initial by their offsets. This patch keeps
  its own error when the bound is reached (`no sniff result in 16 packets`), which a later sniff
  does not resume from as it does from `ErrNeedMoreData`, and its bound of 65535 bytes on the
  reassembled data.
- r35: two checks of a CRYPTO frame are gone, its length against the packet (upstream has the same one
  since 1.14.3) and the empty frame (upstream's reassembly by offsets takes it since 1.14.9). The tests
  of such crafted packets stay.

#### 0408 route: no direct dial back to the inbound a connection came in on
`route-loop` · since r8 · [patch](../patches/v1.14/0408-route-no-direct-dial-back-to-the-inbound-a-connectio.patch)
- A `direct` inbound without an override hands out its own listen address; when no rule hijacks
  the connection, a `direct` dial back to that same inbound is refused instead of looping.
- Refusals are counted per inbound: the first logged, then one line every 10 s.

#### 0409 transports: the dial and the close of v2ray transports
`transport` · since r8 · [patch](../patches/v1.14/0409-transports-the-dial-and-the-close-of-v2ray-transport.patch)
- A failed HTTP/2 dial (`http`, gRPC lite) frees the write waiting for the handshake, with its
  error; QUIC streams and gRPC lite wait for data without a buffer (`common/readwait`).
- The end of the dial context ends the upgrade of `ws` and `httpupgrade`: this patch from r21, upstream
  since 1.14.5; the tests of it, upstream's code alone by then, went with r35.
- `Close` of a client transport is a reset (stated and tested). Also has the hysteria2 and tuic
  lines of 0210.
- r32: sing-box 1.14.9 closes the request-body pipe of a failed HTTP/2 or gRPC lite dial itself,
  for a status other than 200 too; this patch's line for it is gone, its cancel of the request
  stays.

#### 0410 urltest: the group of this fork, in a package of its own
`urltest` · since r8 · [patch](../patches/v1.14/0410-urltest-the-group-of-this-fork-in-a-package-of-its-o.patch)
- `protocol/group/urltestgroup` serves the type `urltest` in place of upstream's group (whose file
  stays as it is), for the Clash API and the daemon too.
- Members are tested every interval; one tester for all groups, at most 4 URL tests at once.
  `urls` (since r24): one URL a round in turn, the delay a median of the last rounds.
- A member is left when its connections fail or get no answer (tested out of turn); failures of
  the router's own network do not count against members.
- A download of 64 KiB through a member before a switch (since r8; the option `download_url`
  since r10); absent =
  `SING_BOX_URLTEST_DOWNLOAD_URL`, `""` = off. `fallbacks` (since r10): used in order while none
  of `outbounds` passes; fallbacks only and `block` as one since r20.
- `mode` (since r24): `fastest` (default); `loss`, delays weighed by the loss of probes through
  `loss_url` every `loss_interval` (30m; 256 KiB, 1 MiB before a switch); `balance`, connections
  spread by source over at most `balance_size` (3, max 16) best members under `loss_threshold`
  (1 %); a device may move after `balance_idle` (5m) without connections.
- Since r28: a balance holds 4096 devices at most (past that the idle ones go, and a new device
  goes by the member its address falls on); a test, a download check or a loss probe reads 64 KB
  of response headers at most (net/http: 10 MB); the prober drops the times of first servers
  that have passed, so replaced outbounds are not kept.
- Since r29 the loss probes (periodic and before a switch) run only while the group is in use: from
  a connection dialed through it or attached by the router, until `idle_timeout` without another;
  the dials of tests (marked in their context, `urltest.ContextWithTest`) are no use. A fallback is
  not probed before a switch to it. In the first `loss_interval` of a use a member without a count
  to decide by (700 segments) is probed with 1 MiB, one at a time, at most once a `loss_interval`;
  a selection follows each. A selection waits for a probe before a switch that runs, 65 s at most.
- Since r30 (sing-box 1.14.5 references): `References` reports what the group dials through now (its
  choice, the members of a balance in use; no DNS server), its outbounds and fallbacks are its
  dependencies, so a missing one fails when the box is created; upstream's `UpdateURLTestHistory`
  keeps the history of a member as the group writes it. Not taken from upstream's group: a switch away
  from a failed member while no member has a result, one history write a round.
- Since r29 a group in mode `balance` that is not in use has no balance: it keeps its plain choice,
  and makes the balance from the delays and the kept counts at the first connection, download
  testing its members from then (not those that passed within the `loss_interval`). A group that
  was idle begins with a round at its first connection (the router touches the group twice for a
  connection, attached and dialed; the round was skipped).
- r31: the member of a connection is chosen once (`urltest_choice.go`): `ChooseOutbound`
  (`adapter.OutboundChooser`) for the router, and the dial takes the choice of its context. In the
  mode `balance`, and while the test of the selected member was pending, the records of a connection
  named another member than it went through. A balance counts a connection when it is dialed.
- r31: the download test runs on its own (`startDownloadTest`), not in the selection and under its
  lock, where each member that stayed frozen took the 15 s of the test's limit while every other
  selection waited. The selection keeps the member in use and is made again when the test is done.
  The test gives up 5 s after its connection, having brought something, stopped bringing more, and
  that is a download that stopped whatever came before: part of the body, the headers, or only the
  TLS handshake with the server of the link. Through a protocol that delivers whole frames (a
  Shadowsocks chunk holds up to 16 KB) a connection frozen after 16 KB ends there, and the test
  waited for its limit and said "could not run", which holds a member back from nothing. A
  connection that brought nothing at all is still the test's own failure. A member that stays frozen
  is tested after 1, 3, then 7 rounds; the test before a switch is made once for a test result of
  the member.
- r31: a member whose own server was not reached (`urltest.DialError` through a protocol whose dial
  contacts only its server) is not tested with a second URL; one that stays down rests from the
  periodic rounds for 1, 3, then 7 rounds while another outbound answers (`urltest_dead.go`).
- r31: what the connections of the members in use tell (`urltest_stalled.go`, with the records of
  0421): three connections that ended after 4–48 KB with no end from the server, in different 2 s,
  and none that carried more since, bring a download test of the member in use; a download that stops
  freezes it, and the selection leaves it. Before, a member that began to freeze connections while in
  use stayed in use. After a test that passed, or could not run, the next one waits an interval, then
  twice as long each time, up to 8 intervals. And the connections left open on a member the group has
  left as down, with nothing received since, are closed; one that still receives is left alone.
- r31: what the group keeps of a member is one record by its real tag (`urltest_member.go`,
  `memberState`), where it was a table for each of twelve things, each locked its own way; that a
  member does not answer, or answers, is written in one place (`memberDown`, `memberUp`: the test of
  a round, a failed dial, the test of a suspicion). Nothing changes in what the group does.
- r31: a group that fell back (`urltest_fallen.go`). While the choice is a fallback because no
  outbound answers, and connections still come, the outbounds are tested one at a time, the one
  the group used last first; the first that answers is taken at once and a round of all follows.
  Two tests begin 2 s apart at least (the spacing of 0410's tests to one server), twice as much
  after each test that failed sooner, up to 15 s; without a connection since the last test they
  stop. The rounds alone found a server that came back: 30 s after a block fallback was chosen,
  then twice as late up to the interval, so after an outage of the line the network monitor does
  not see the group went on refusing for up to an interval. The fallback is not taken away:
  nothing the group sees tells the line from the servers.
- r31: a download that is throttled. The test tells how long its 64 KiB took from the request
  (`urltest.DownloadTestTail`; `DownloadResult.Elapsed`, `Tail`, `Rate`, `Slow`). A member whose
  download came whole with the bytes after the first 20 KiB at 20 KB/s or less over that time,
  2.2 s or more (operators throttle to 2–20 KB/s after the first 10–20 KB), is held as a frozen one
  is, for 1, 3, then 7 rounds, but it is passed over only while another outbound is neither frozen
  nor throttled, and no fallback is taken in its place: it carries connections. The time is taken
  from the request and not from the moment the first 20 KiB are in: the bytes come in whole pieces
  of up to 16 KiB (a Shadowsocks chunk), that moment is seen up to a piece late, and a download
  throttled to 16 KB/s measured 20 KB/s on the stand and was not held. The member in use is tested
  as before: on a suspicion, or taken frozen.
- r33: what the group closes (`urltest_close.go`), the same for every kind of member (a server, a
  direct outbound, a group) and for TCP and UDP; block and DNS members are passed over. The
  connections are found by their chain in the records of 0421: the member is the outbound right
  before the group (`Manager.CloseThrough`), so those of a member that is a group are found and those
  other groups took through the same outbound are left. A member the group left after its test
  failed: what is open through it and has received nothing since 15 s before the failure is closed
  (`closeSilent`, which r31 ran for servers only: direct members and groups were passed over, and it
  went by the outbound a connection went out through). A move of the choice up the order of the group
  (the outbounds, then the fallbacks in list order), back to an outbound or to a fallback before the
  one it was on: what is open through the fallbacks after the new choice, of the network that moved,
  is closed at the end of the round after (the first round that began half an interval after the
  move at least, not while it runs), unless the choice went down again (`closeReturned`). A group
  with a connection of its own open is not idle (`loopCheck`, `retryBlock`): a lasting connection
  alone let the rounds stop `idle_timeout` after it was made.
- r35: patches of layer 10 change this group. 1016: the member in use is not left for one with a
  result of another time. 1017: a member that passed any test no longer rests from the rounds. 1018: a
  member tested out of turn. 1010 changes a log line of 0905. After an outage the group does by itself
  what it did in r34, with one difference, 1017. A program that tests members out of turn during the outage
  makes another one (1018), and a client of the Clash API that does so (1019).
- r36: sing-box 1.14.12 repairs its own group, which left out every other round: the result of a round was a little younger than
  the interval when the next one came. It begins the interval anew at the end of a round. This group never had the fault and
  keeps the beat of its rounds, by which they are numbered; it takes a result for fresh only for the interval less the 15 s a
  test may take. `TestRoundsNeitherSkippedNorDoubled`: 20 rounds, members that answer after 0, 0.3, 5 and 14 s, one group
  and two groups with the same members, each member tested once in each interval.

#### 0411 log: entries for the Clash API formatted only while read; a platform writer's level
`log` · since r10 · [patch](../patches/v1.14/0411-log-entries-for-the-Clash-API-formatted-only-while-r.patch)
- With the Clash API on, entries are formatted for `/logs` only while someone reads them (it cost
  each log call some ten times the call). A platform log writer may name its level and ask for no
  colours.

#### 0412 clashapi, trafficcontrol: a failed listen, a failed UI, records of connections
`clashapi` · since r10 · [patch](../patches/v1.14/0412-clashapi-trafficcontrol-a-failed-listen-a-failed-UI-.patch)
- A failed listen of `external_controller` does not fail the start; it is retried after 5 s,
  doubling up to a minute.
- `external_ui` is unpacked into `.external-ui-update` and replaces the served files only when
  complete; a failed unpack leaves the old UI.
- r32: sing-box 1.14.9 refuses an archive entry outside the directory of the UI, and an archive of
  files at its root no longer panics; the unpack into the staging directory keeps its own check of
  the paths. An archive of a single file at its root, refused before, is now unpacked as it is, as
  upstream does.
- The close time goes into the kept copy, not the record `/connections` reads (a data race); a
  tracker drops the sniffer state and DNS answers. Also has lines of 0421 in `tracker.go`.
- r36: sing-box 1.14.12 refuses a WebSocket to a page that `access_control_allow_origin` does not name; it is taken as it is.
  `server_origin_test.go` keeps what has to go on, on `/connections`, `/traffic`, `/logs` and `/memory`: the dashboard that the
  API serves itself, by its address and by a name; a dashboard at another address that is in the list; programs, which send no
  `Origin`; every page when there is no list. Another page, one of the router at another port and `null` are refused.

#### 0413 tlsspoof: the forged ClientHello the way the connection goes, REALITY takes it
`tlsspoof` · since r13 · [patch](../patches/v1.14/0413-tlsspoof-the-forged-ClientHello-the-way-the-connecti.patch)
- The forged ClientHello of `tls.spoof` goes out on a raw socket with the mark, device, source
  address and TTL of the connection, so it follows `routing_mark`, `bind_interface`,
  `auto_detect_interface`.
- A connection that has carried data (a tunnel) or is no TCP connection of its own
  (`tcp_fast_open`, a multiplexed transport) gets an error that says so.
- REALITY takes `spoof` and `spoof_method`; it authenticates by the real hello.

#### 0414 tls: the fingerprint fallback
`tls-fp-fallback` · since r13 · [patch](../patches/v1.14/0414-tls-the-fingerprint-fallback.patch)
- Off by default; on with `experimental.utls_fallback.enabled` or, without that section, any value
  of `SING_BOX_UTLS_FALLBACK`. `fingerprints` is read and ignored (since r17).
- A uTLS client tries its fingerprint without the X25519MLKEM768 key share, then `firefox`, then the
  fingerprint as it is (order since r17), and keeps the first the server takes and the path passes.
  Since r35 only `safari`, a `random` that has drawn Safari, and `randomized` have this order: the others begin
  with the fingerprint as it is (1013).
- An unacknowledged ClientHello (Linux: the socket is watched) gives the connection up; a REALITY
  server answering as to a stranger moves on at once; 4 handshakes a dial at most.
- The choice is kept per local address and in the cache file for 24 h; one dial probes, the others
  wait 5 s at most; when the cause is not the hello, it rests 30 s, doubling to 10 minutes.
- A failed verification of REALITY is `tls.ErrRealityVerification` to `errors.Is` (since r29); the
  text "reality verification failed" is as before.
- Also refuses `tls.spoof` through a detour to a proxy outbound, and records for the detector (0421)
  what the search itself meets; both are lines of the dial loop.
- Since sing-box 1.14.5 a client that fails the REALITY verification sends the target the request a
  browser would before the error returns; here it is bounded at 2 s, so the fallback tries its next
  candidate at most 2 s later (common targets answer their first page within 1.34 s of the
  handshake; www.microsoft.com answered nothing in 20 s). An ECH rejection is retried with the
  server's ECH configuration (upstream's `DialTLSContext`), not taken for a failure of the
  fingerprint (r30).
- r31: the dial loop is in `dial_fallback.go`, and upstream's `dialContext` is one line. The
  ClientHello is watched whether the search follows the attempt or rests, and one that goes
  unanswered while it rests is sent once more over a new connection; before, such a dial waited for
  the handshake timeout, 15 s (`TestIntegrationHelloWatchedWhileTheFallbackRests`: 0.85 s).
- r34: with REALITY on a CPU without AES hardware a fingerprint of the Chrome family has other
  candidates (0904). r35 replaces them (1001): Firefox and `randomized` have such candidates too, a
  hello with ChaCha20-Poly1305 first is also tried with its session ID sealed with it, and a choice
  that r33 or r34 stored on such a CPU names no candidate any more, so the server is searched again,
  once.
- r35: a search of its own, smaller, runs with the option off as well: a REALITY client on a CPU
  without AES hardware that puts ChaCha20-Poly1305 first (1001). A dial that began before the fallback
  rests makes its connection again (1022).

#### 0415 vless: VLESS Encryption of Xray for the outbound; a flow where it cannot work
`vless` · since r13 (encryption since r14) · [patch](../patches/v1.14/0415-vless-VLESS-Encryption-of-Xray-for-the-outbound-a-fl.patch)
- `encryption` of the `vless` outbound: Xray's VLESS Encryption, client side, written as Xray does
  (`mlkem768x25519plus.<mode>.<1rtt|0rtt>[.<padding>].<key>`; empty or `none`: plain VLESS); code
  derived from Xray-core v26.9.30 (MPL-2.0). Vision works over it with any transport.
- Without it, `flow` over `ws`, `grpc`, `http`, `quic` or `httpupgrade` is a warning, over `xhttp`
  an error.

#### 0416 vmess: the security auto is not zero under TLS
`vmess` · since r13 · [patch](../patches/v1.14/0416-vmess-the-security-auto-is-not-zero-under-TLS.patch)
- `security: "auto"` stays AES-128-GCM or ChaCha20-Poly1305 under TLS; upstream sent `zero`, which
  Xray-core refuses. Only in `podkop-engine-full`.

#### 0417 tlsfragment: fragment and record_fragment, also on the ClientHello of REALITY
`record-fragment` · since r13 (REALITY since r24) · [patch](../patches/v1.14/0417-tlsfragment-fragment-and-record_fragment-also-on-the.patch)
- `fragment` and `record_fragment` act on the REALITY ClientHello too (upstream ignored them there).
- The wait for a fragment's acknowledgment ends when the connection closes; a server name with an
  empty label (`.example.org`) is cut where the label stands.
- r32: sing-box 1.14.8 fragments the ClientHello sent again after a HelloRetryRequest
  (`writeClientHello`); the two cases of a name with an empty label are carried into that writer:
  the cut of an empty label is made where it stands, and an empty piece (a name that ends the
  ClientHello, or two dots) is written neither as an empty record nor as an empty packet.

#### 0418 domainset: the names of rule-sets in a compact trie
`domainset` · since r15 · [patch](../patches/v1.14/0418-domainset-the-names-of-rule-sets-in-a-compact-trie.patch)
- `domain` and `domain_suffix` of rule-sets go into a compact trie (`common/domainset`) with the
  answers of sing's matcher and a fraction of its memory, also on 32-bit.
- The source format is read in one pass, names not copied; the build stops when the set closes.
  Compiling `.srs` writes what `domain.NewMatcher(...).Write` writes.

#### 0419 cidrset: the CIDR lists of rule-sets as ranges
`cidrset` · since r15 · [patch](../patches/v1.14/0419-cidrset-the-CIDR-lists-of-rule-sets-as-ranges.patch)
- `ip_cidr` and `source_ip_cidr` of rule-sets are sorted, merged ranges (`common/cidrset`): 8 bytes
  an IPv4 range, 32 an IPv6 one (netipx: 48). `srs.ReadSets` reads `.srs` lists into them.

#### 0421 detector: what a block detector reads of each server
`detector` · since r21 · [patch](../patches/v1.14/0421-detector-what-a-block-detector-reads-of-each-server.patch)
- The cache file keeps for each REALITY server flags of what its handshakes met (`DetectNoAnswer`,
  `DetectRefused`: a server since Xray-core v26.9.8, `DetectFailed`), with fingerprint and time,
  written only on a change.
- Routed connections count bytes both ways and learn whether the remote side ended the stream
  (`adapter.RemoteEOFMarker`). The download results come from the URL test history of 0410.
- `adapter/experimental.go` here also declares cache methods of 0402 and 0414. `adapter.DetectOutcomeKey`
  makes the key of a server (since r29).
- Since r28 the outcome of one server is written four times at once, then once in ten seconds
  (the latest state): a path that let some handshakes through and not others wrote the cache
  file, on flash, for every connection.
- r31: `DetectFlowSample.BandEnds` keeps every connection that ended in the band with no end from
  the server, whether its client was waiting or not (a download writes nothing while it waits and
  leaves no cut), and `Manager.OnBandEnd` tells who listens; `DetectFlowsOf`; `CloseSilent` and
  `TrackerMetadata.LastDownload` (a packet connection too), for a group that has left an outbound.
  Since r33 `CloseThrough(group, members, network, silentSince)` replaces `CloseSilent`: it finds the
  connections a group took through some of its members by their chain, of one network or both, and,
  with a time, only those that have received nothing since.
  A connection whose client ended the stream first and whose server's end did not follow within 3 s
  is kept there as given up (`adapter.LocalEOFMarker`, a hook in `route/conn.go`): through a server
  that cuts connections on the way it stays open for minutes, and its close told nothing in time.

#### 0422 http client: fallback clients, through which a remote rule-set repeats a failed download
`http-client-fallback` · since r25 · [patch](../patches/v1.14/0422-http-client-fallback-clients-through-which-a-remote-.patch)
- `fallback` of a client in `http_clients`: other shared clients. A remote rule-set whose download
  fails (error, status, stall, not a rule-set) repeats it through each in turn; fallbacks of a
  fallback are not followed, other users of the client do not fall back.
- **Deprecated since r35**: `outbounds` (0423) does this with one client, and more: it begins with the way
  that brought the last file and starts the next beside a slow one, where `fallback` keeps its order and
  waits for each to fail. The option works as before, and each client that has it is named in the log at
  the start (the lines are in 0423); a later release removes it.

#### 0423 http client: outbounds, the ways a downloader takes in the order of what it knows of them
`http-client-downloader` · since r26 · [patch](../patches/v1.14/0423-http-client-outbounds-the-ways-a-downloader-takes-in.patch)
- `outbounds` of a client in `http_clients` (not with `detour` or `fallback`): the ways its
  downloads may take; users that do not know the downloader take the first.
- For a host: the way that brought its last file, the first of the list, ways that brought other
  hosts' files (fastest first), ways the URL tests passed (lowest delay first), unknown ways, ways
  that failed for the host.
- The next way starts beside the others after 4 s without progress or a body paused 1 s (3 s after
  1 MiB), three at once at most; the first list that parses wins.
- What was learned (`DownloadMemory`) lives with the box, or longer when the embedding program
  keeps it.
- r31: `adapter.HTTPDownloadFinal`: the answer of the server itself that the file is not there (404
  or 410 over HTTPS) ends the download of a rule-set: no other way and no fallback client is tried,
  and the way that brought the answer is not held to have failed.
- r35: a warning at the start for each client that still has `fallback` (0422), and for one written
  inline where it is used. It names a client of `http_clients` with `outbounds`: on an inline client
  `outbounds` is refused at the start.

#### 0424 socks, http: a proxy that accepts and answers nothing ends the dial after the TCP timeout
`proxy-handshake-timeout` · since r31 · [patch](../patches/v1.14/0424-socks-http-a-proxy-that-accepts-and-answers-nothing-.patch)
- sing-box 1.14.7 dropped the 15 s the SOCKS and HTTP clients gave the handshake with the proxy: it
  waits as long as the caller's context, and the context of a routed connection has no end. Through
  a proxy that accepts the connection and answers nothing a connection ended after 15.0 s with
  1.14.6 and was still open after 60 s with 1.14.7.
- The `socks` and `http` outbounds dial through `dialer.NewHandshakeTimeout`
  (`common/dialer/handshake_timeout.go`): every dial of the client ends after `C.TCPTimeout` (15 s),
  the connection to the proxy included. The connection a dial returns outlives the bound.

### Layer 05: CPU and size (r26)

#### 0501 route, dns: the debug lines of a matched rule, of a question and of an answer's records built only when they are logged
`rule-match-log` · since r26 · [patch](../patches/v1.14/0501-route-dns-the-debug-lines-of-a-matched-rule-of-a-que.patch)
- `Rule.String` of a matched rule was built on every connection and DNS query at any log level;
  now a `MatchLine` is formatted only when the entry is kept. The text is unchanged.
- `exchange <question>` (since r26) is formatted only when logged (`dns.QuestionLine`): it took 3.3
  % of the CPU at DNS saturation on a Cortex-A53; a dropped line allocates 2 times instead of 7.
- r33: the records of an answer. Every answer is logged record by record at info: cached,
  optimistic, exchanged, refreshed and rejected ones (`dns/client_log.go`). The text of each record
  was built (the record as a string, then `FormatQuestion` over it) before the logger saw the level,
  so a level above info paid for it on every answer and dropped it, on cache hits too.
- `dns.RecordLine` (`dns/question_line.go`) holds the record and formats it when a logger does, as
  `QuestionLine` does for the question. The lines keep their text (`TestRecordLine`).
- One cached answer of five records at warn (aarch64, `BenchmarkCachedAnswerLog`): 5.75 µs, 1784
  bytes and 57 allocations before; 0.70 µs, 368 bytes and 13 allocations after.

#### 0504 warm: the deep paths of a new UDP session and of its DNS exchange on goroutines kept warm
`warm-goroutines` · since r26 · [patch](../patches/v1.14/0504-warm-the-deep-paths-of-a-new-UDP-session-and-of-its-.patch)
- `common/warm` keeps a goroutine that ran a function for 10 s and hands it the next one with its
  grown stack; none waiting, a new goroutine starts. Used by new `direct` sessions, 0302, 0301
  and the A question of 0310.
- arm64 at DNS saturation: 32 % more queries a second, 24 % less CPU a query; at most 8 workers.

#### 0506 podkop_slim: code podkop never configures left out of the build
`slim-size` · since r32 · [patch](../patches/v1.14/0506-podkop_slim-code-podkop-never-configures-left-out-of.patch)
- Group A, left out of both packages (`podkop_slim`; nothing configures it, nothing is refused):
  - **D-Bus:** the `local` DNS server takes the stub of its systemd-resolved client, as on other
    systems, and the Wi-Fi state is asked of wpa_supplicant alone (over its control socket); the
    monitors of NetworkManager, iwd and ConnMan go, with `github.com/godbus/dbus/v5`. The
    `wifi_ssid` and `wifi_bssid` rules of a router in client mode keep working.
  - **Power reports:** `service/powerreport` keeps its API with nothing behind it. Only the graphical
    clients put its manager into the context; `sing-box run` linked the recorder and never ran it.
  - **Locales:** English only; the matcher of `golang.org/x/text/language`, built at every start,
    and the translations go. `sing-box run` never sets a locale.
  - **zap:** `common/tls/acme_logger.go` is built only with `with_acme`, as its two users are; it
    linked `go.uber.org/zap` into every build without ACME. This holds for any such build.
- Group B, left out of `podkop-engine` only (`podkop_slim` without `podkop_full`): a hand-written
  configuration or a pasted outbound can ask for these, so it is refused when it is loaded
  (`sing-box check` and the start), with "… is not included in this build (podkop_slim), install
  podkop-engine-full or rebuild with -tags podkop_full":
  - **The neighbor resolver** of Linux (the neighbor table over `jsimonetti/rtnetlink`, the watch
    of the DHCP lease files): refused in `Router.Initialize` when `route.find_neighbor` is set, when
    a rule or a DNS rule (also inside a logical one) has `source_mac_address` or `source_hostname`,
    or when a `local` DNS server has `neighbor_domain`. The stub of other systems only logs, and a
    MAC rule would then never match without a word. `dhcp_lease_files` alone is not refused: no
    build uses it without one of those.
  - **DNS records as text** (the `answer`, `ns` and `extra` of a `predefined` action, and
    `response_answer`, `response_ns`, `response_extra`), read by the zone file parser of
    `miekg/dns`, which nothing else uses. A record written as base64 of its wire format is read as
    before; podkop writes answers as an rcode only.
  - **Kernel TLS** (`kernel_tx`, `kernel_rx`): refused where every TLS client and server is made,
    so at check and not at each handshake; also on an outbound over QUIC, where the other builds
    take the option and never use it.
  - **The port mapping of a Hysteria2 realm** (UPnP IGD and NAT-PMP through `libp2p/go-nat`, with
    goupnp, go-nat-pmp, go-ssdp and go-netroute): sing-quic `v0.7.2-pdk.5` leaves it out (0002),
    and the outbound refuses `realm.port_mapping` when it is created; a realm without it works.
    The file refers to `realm.ErrPortMappingNotIncluded`, so the tree of this patch builds only
    with the sing-quic of 0002.
- The `mdns` DNS server was looked at and kept: the `local` server resolves `.local` names through
  the same package, so leaving the server type out saved nothing.
- The arm64 binary of `podkop-engine` (`./cmd/sing-box`, `-s -w`, Go 1.26.12) lost 1,507,328 bytes
  stripped, 522,325 of gzip -9 (mipsle: 1,769,472 and 502,779), each item measured against the tree
  before it: D-Bus 393 KB, power reports 131 KB, locales 262 KB, zap 197 KB, the neighbor resolver
  262 KB, text records 197 KB, kernel TLS 66 KB (stripped sizes move in steps of 64 KiB; the patch
  has gzip and xz too). The port mapping sing-quic `pdk.5` leaves out is another 393,216 bytes
  (144,212 of gzip). `podkop-engine-full` loses group A only.
- CLI tools (since r26): `schema`, `tools networkquality` and `tools stun` build only with
  `!podkop_slim || podkop_full`; podkop runs none. 328 KB less of the arm64 binary, 459 KB of the
  mipsle one.

### Layer 06: BitTorrent and the loss over QUIC (r27)

#### 0601 sniff: uTP only at the start of a connection, and the DHT of BitTorrent
`sniff-bittorrent` · since r27 · [patch](../patches/v1.14/0601-sniff-uTP-only-at-the-start-of-a-connection-and-the-.patch)
- uTP is taken only from a SYN (version 1, timestamp difference 0, extensions ending with the
  packet), as Xray does; about one random packet in 6,400 passed the old check.
- DHT (KRPC, BEP 5), a new packet sniffer before uTP, reports `bittorrent`: a client's socket,
  whose first packet is a DHT query, is now sniffed.
- r34: sing-box 1.14.10 checks for a WireGuard handshake in the uTP sniffer (83a544a40); the
  SYN-only check stays beside it and already refused such a packet.

#### 0603 urltest: the loss of members over QUIC (hysteria2, tuic)
`urltest-quic-loss` · since r27 · [patch](../patches/v1.14/0603-urltest-the-loss-of-members-over-QUIC-hysteria2-tuic.patch)
- `hysteria2` and `tuic` members tell the counts of their QUIC connection
  (`adapter.QUICStatsOutbound`); before, they were chosen by delay alone.
- The probe downloads `loss_url` in windows of 20 KiB (its `bytes` parameter or ranges) and counts
  only on an unchanged connection, after the reorder wait of RFC 9002, with no UDP receive drops
  on the host.
- Over QUIC 1 % of loss costs ×1.03 at 20 ms and ×1.44 at 100 ms (TCP: ×2.85, ×1.57); on a netem
  stand the count was within 0.5 points for 0.5–5 % loss, a new connection on a clean path reads
  about 0.2 %.

### Layer 07: Xray's finalmask and certificate verification (r28)

#### 0701 finalmask: Xray's fragment mask on the TCP connections of an outbound; fm and pcs in links
`finalmask` · since r28 · [patch](../patches/v1.14/0701-finalmask-Xray-s-fragment-mask-on-the-TCP-connection.patch)
- The dial option `finalmask` `{"tcp": [{"type": "fragment", …}]}`: Xray's fragment mask on every
  TCP connection the outbound opens itself, beneath TLS, REALITY and every transport. `packets`
  `tlshello` (the ClientHello cut into TLS records), `N-M` or empty, `length`/`lengths`,
  `delay`/`delays`, `max_split`; masks in a list are chained as in Xray, the last one next to the
  socket (since r30; r28 and r29 put the first one there, so two masks went in the reverse of
  Xray's order). Ranges are drawn as Xray draws them. A pause ends at close and at the write deadline; through `detour` it does nothing.
  Feature name `dialer.finalmask`.
- Measured on routers of three ISPs (podkop-exp `lab/runs/2026-11-21-fmcheck*`): where the
  ClientHello of the servers is dropped, records of 11–24 bytes written in two TCP pieces (the
  first of 100–200 bytes) passed 165 of 168 times over edge, ios, qq, chrome, firefox and safari;
  in one write a 508-byte hello (edge, ios) fits one packet and was dropped (0 of 28). REALITY
  servers (the engine's own, Xray 26.3.27) take the cut hello.
- The link decoder: `fm` fragment masks become `finalmask` (delays dropped; a `tlshello` with
  delays still goes a record a write); in Hysteria 2 links salamander becomes `obfs` (gecko with a
  `packetSize`), `udphop` and `quicParams.udpHop` the port hopping; `realm` is refused
  (`hysteria-realm`). `pcs` and `pinSHA256` become `certificate_sha256`.

#### 0702 tls: the server's certificate verified as Xray verifies it: other names, a pinned CA
`certificate-server-name` · since r28 · [patch](../patches/v1.14/0702-tls-the-server-s-certificate-verified-as-Xray-verifi.patch)
- `tls.certificate_server_name` (a list): the certificate is verified for any of these names in
  place of `server_name`, which is still sent (Xray's `verifyPeerCertByName`, `vcn` of links).
  Refused with `insecure`; not with REALITY, naive, or the apple and windows engines.
- `certificate_sha256` (0102) also takes a pinned CA of the chain above the leaf, the chain then
  verified to it by the names (Xray's `pinnedPeerCertSha256`); a pinned leaf is taken by itself.
  With a pin or names `disable_sni` no longer also verifies the server name against the roots.
- The decoder keeps a pin with `insecure`, maps `vcn`, reads both in the XHTTP download, and gives
  naive neither. Feature names `tls.certificate_sha256`, `tls.certificate_server_name`.

### Layer 08: the connections an inbound holds, and what embedding programs use (r29)

#### 0801 listener: the connections an inbound still holds end with it
`listener-held` · since r29 · [patch](../patches/v1.14/0801-listener-the-connections-an-inbound-still-holds-end-.patch)
- A TCP connection whose inbound has not returned from its handler (a handshake that does not come, an
  HTTP proxy connection kept alive between two requests) is closed when the listener closes; one the
  router has is not touched. New file `common/listener/listener_accepted.go`, hooks in `listener.go`
  and `listener_tcp.go`. Before, a kept-alive connection answered one "502 Bad Gateway" after a restart.

#### 0802 box: a test of what a program that embeds this sing-box relies on
`embedder-test` · since r29 · [patch](../patches/v1.14/0802-box-a-test-of-what-a-program-that-embeds-this-sing-b.patch)
- `embedder_test.go`: a configuration and a box as podkop-experimental makes them, with everything
  of [EMBEDDING.md](EMBEDDING.md).

### Layer 09: answers where there were none, a cache that moves to RAM, the hello of Chrome on this CPU, UDP judged apart, connections closed when memory runs short, the member in use by its least delay (r31)

#### 0901 dns: a failed exchange is answered SERVFAIL, a server that stopped answering is not waited for
`dns-failure-answer` · since r31 · [patch](../patches/v1.14/0901-dns-a-failed-exchange-is-answered-SERVFAIL-a-server-.patch)
- The callers that answer askers (hijack-dns of a NAT session, of a packet and of a connection:
  `route/dns.go`, `route/dns_nat.go`, `protocol/dns/handle.go`) send SERVFAIL for an exchange that
  failed (`dns.FailureResponse`); sing-box sent nothing, the asker waited for its own timeout, and
  dnsmasq kept each such query for 10 s among the 150 it forwards at a time. A query that a rule
  dropped still gets nothing.
- `dns/client_silent.go`: a server that failed two queries in a row (counted as 0404 counts them) is
  taken for silent: a query to it fails at once (`dns.ErrServerSilent`) and still goes out in the
  background, 16 at a time at most; the first response ends the state, and a network reset does. An
  exchange fails only when the timeout of the client ends, 10 s, which is as long as dnsmasq keeps
  the query: SERVFAIL alone came too late. A transport that answers from what it holds (FakeIP,
  hosts) is never taken for silent: its error is about the question.

#### 0902 dns: a rule-set of addresses only in a rule matched before the response is taken and matches nothing
`dns-address-only-set` · since r31 · [patch](../patches/v1.14/0902-dns-a-rule-set-of-addresses-only-in-a-rule-matched-b.patch)
- A rule-set that holds only destination addresses, in a DNS rule without `match_response`, can
  match no query. sing-box 1.14 refuses it as a use of the legacy address filter: the box does not
  start (an inline or a local set, a remote one from the cache file), or the remote set is
  downloaded, refused and downloaded again every 30 s. `dns/address_only_rule_set.go`,
  `dns/router.go`: the set is taken, matches nothing in that rule, and a warning tells it once per
  set.
- r36: the warning no longer comes for a rule with `rule_set_ip_cidr_match_source`. There the addresses are compared with the
  device that asks, so the rule does match; from r31 to r35 the log said that it matches nothing. sing-box 1.14.12 no longer
  refuses such a rule either.

#### 0903 cachefile: a cache file that cannot be opened does not fail the start, and the cache moves to the temporary directory when its storage cannot take writes; a start with nothing to clean writes nothing
`cachefile-start` · since r31 · [patch](../patches/v1.14/0903-cachefile-a-cache-file-that-cannot-be-opened-does-no.patch)
- `experimental/cachefile/runtime_file.go`: when its storage cannot take writes the cache keeps
  its database in the temporary directory (`filemanager.TempPath`, `/tmp` on OpenWrt), as
  systemd-journald keeps its journal in `/run` then (homeproxy and podkop 0.7 keep the cache in
  RAM always); unlike journald it does not move back and nothing caps its size. The runtime path
  is `sing-box-cache-<euid>/<8 hex digits of the sha256 of the absolute path>-<base name>` there,
  in a directory made 0700 and checked to be the user's. At the start a runtime file that is
  there is opened (the cache moved earlier; the file holds what was saved since, and it is used
  even when the configured file was written again); else the configured file, and when that
  cannot be opened (a read-only filesystem; jffs2, where bbolt cannot map the file: "invalid
  argument"; permissions; not a file held by another program) it is copied to the runtime path
  whole, with the files of its rule-sets up to the first that cannot be read, and the cache opens
  there. During the run a write the storage refuses (EROFS, ENOSPC, EIO), to the database or to
  the file of a rule-set, moves the cache once: the database is copied in a read transaction
  (`Tx.CopyFile`, which bbolt takes after a failed commit), the rule-sets with it, and the write
  is made again there, as is a write made in the old database meanwhile. One warning tells it
  ("the cache moved to <runtime path> (temporary directory): …"); `CacheFile.Moved()`
  (`adapter.CacheFileMoved`) tells the path and the reason. A box that replaces this one in the
  same boot finds the file with everything saved. Before (r30, upstream) such storage failed the
  start, or every save during the run.
- The cache does not move when the configured file's filesystem is full or failing and the
  temporary directory is on it (one `st_dev`), as with a cache in `/var/run`, which is `/tmp/run`
  on OpenWrt: on the VM such a move took 40 kB of the 124 kB a full `/tmp` had left and the save
  failed again. Such a cache does not move later in that run. A read-only refusal still moves (it
  is one of a mount).
- What a move costs: tmpfs pages, which MemAvailable does not count and an OOM kill does not
  free, up to the size the database has grown to, free pages included (the whole configured file
  at the start; what bbolt has used of it during the run; with podkop's lists 32 KB at a start and
  24 KB during the run; a cache that moved during a flood of 3000 FakeIP names grew to 512 KB,
  some 300 KB of it in memory). Nothing saved after the move survives a restart of the system. Once the cache has moved, two programs configured with the same path are not
  kept apart (bbolt locks a file, not a path).
- `experimental/cachefile/start_error.go`: when the runtime path cannot be opened either, the
  failure is an error in the log and `CacheFile.StartError()`, and the box starts without a file:
  remote rule-sets are downloaded at every start, FakeIP addresses start over, what a group chose
  is forgotten (also by a selector replaced during the run), and with `store_dns` or `store_rdrc`
  the DNS client caches nothing and warns at each save. Before, the start failed, and every
  restart after it. The FakeIP store and the remote rule-sets do without such a file with one line
  (`adapter.CacheFileUnopened`).
- On the x86-64 OpenWrt VM, with a read-only overlay, a full one and a read-only bind mount over
  the cache's directory, the lists stayed in podkop's firewall and went through their rule; a
  server chosen by hand survived a swap of the selector; after a refused commit of bbolt the next
  box read 3052 FakeIP records, 96 without the move.
- The transaction that deletes unknown buckets is made only when there is one: it was a write to
  the file at every start.

#### 0904 tls: the fingerprints chrome and edge order their ciphers as the browser does on this CPU
`utls-cipher-order` · since r31 · [patch](../patches/v1.14/0904-tls-the-fingerprints-chrome-and-edge-order-their-cip.patch)
- `common/tls/utls_cipher_order.go`: on a CPU without AES hardware (the rule of crypto/tls and
  uTLS: no AES and carry-less multiplication instructions; every MIPS and 32-bit ARM) the Client
  Hello of the fingerprints `chrome` and `edge` is the one BoringSSL writes there. It decides three
  things by `EVP_has_aes_hardware`, and all three go together: the TLS 1.3 suites ChaCha20-Poly1305,
  AES-128-GCM, AES-256-GCM; the two ECDHE ChaCha20-Poly1305 suites of TLS 1.2 before the four
  AES-GCM; ChaCha20-Poly1305 as the AEAD of the GREASE ECH extension. The suites keep their places
  in the list, so the hello keeps its length and every other extension.
- Why: a server takes the first suite of the client it supports, uTLS has the hello of a desktop
  (AES-GCM first), and AES-GCM in software runs at about half the speed of ChaCha20-Poly1305. On an
  MT7621, XHTTP over TLS carried 1.8–2.0 MB/s with the fingerprint chrome and 3.25 MB/s with
  ChaCha20.
- `utls.cipher_order`: `auto` (the default: by the CPU; for REALITY since r34 while the fingerprint
  fallback is on, since r35 always: 1001),
  `aes_first` (the order of uTLS whatever the CPU), `chacha20_first` (the other one whatever the
  CPU and the protocol). The hello is a genuine one of Chrome, and a rarer one: Chrome on a device
  without AES hardware.
- With REALITY the cipher is the one the target site takes of the hello, and the server has to go
  on with it. The gate (`lab/gate.sh`, its third pass): chrome with ChaCha20 first failed against
  24.11.21 and 25.4.30 with the target they pass with in the order of uTLS (Debian bookworm), and
  passed against 25.5.16 and later. So `auto` left REALITY as it was. This entry took the cipher of
  the target for the cause; the cause is the session ID, which those servers open with
  ChaCha20-Poly1305 when the client puts it first (found for r35: 1001).
- `safari` has one order on every CPU, and up to r34 `firefox` had (1001); `360`, `qq`, `ios`,
  `android` stay as uTLS has them. The option is in the list of options a link may set
  (`sb.tls.utls.cipher_order`).
- **r35: 1001 replaces what the r34 part below says about REALITY**: the lists of candidates, their
  names, the dials that keep AES-GCM first and the limits. The code of this patch by itself is still
  what is written there.
- r34: `edge159` (0915) is of the Chrome family and gets the same order. With the fingerprint
  fallback on, `auto` puts ChaCha20-Poly1305 first for REALITY too, in the hellos the fallback
  sends, which end with one the servers of 25.4.30 and older take (below).
- r34: REALITY with ChaCha20-Poly1305 first while the fingerprint fallback is on:
  - `utls.cipher_order` `auto` (the default) put ChaCha20-Poly1305 first only for TLS: a
    REALITY hello kept the AES-GCM-first order of uTLS, because the REALITY servers of Xray-core
    25.4.30 and older refuse a connection whose target took ChaCha20-Poly1305. With the fingerprint
    fallback on, the fallback can end with the hello such a server takes, so `auto` now puts
    ChaCha20-Poly1305 first for REALITY too on a CPU without AES hardware, in the hellos the fallback
    sends (`chachaFirstOf(order, fallback)`). The other fingerprints and TLS are as in r33.
  - Why: on an MT7621 (MIPS, no AES instructions) a REALITY download without flow came to 2.85 MB/s
    with ChaCha20-Poly1305 against 1.84 MB/s with AES-128-GCM, and the engine spent 469 s of CPU a GB
    against 714 (XHTTP: 2.73 against 1.88 MB/s). It is the browser's own hello there: on an emulated
    x86-64 CPU without AES-NI and PCLMULQDQ (qemu-user, CPU model Nehalem; the control Westmere, which
    has both) Chrome 159.0.8154.112 and Edge 159.0.4402.72 send exactly the hello of `chrome` and
    `edge159` with `chacha20_first`, field for field, for TLS and for REALITY; their hellos with and
    without AES differ only in the three things above. Desktop Linux builds only; Chrome for
    Android was not recorded.
  - The order is decided by the dial. A dial the fallback follows sends the hellos of its candidates,
    each with its own order (`utlsFallbackCandidate.chachaFirst`). A dial it does not follow (through a
    detour to a proxy outbound, a configuration wrapped for kernel TLS, the credentials of gRPC) has
    nothing to go on to, so it sends the hello of a client without the fallback: AES-GCM first under
    `auto`, as up to r33. `chacha20_first` asks for ChaCha20-Poly1305 first in every hello.
  - The candidates of the fallback for a fingerprint of the Chrome family with the key share
    (`chrome`, `edge159`):
    1. the configured fingerprint without its X25519MLKEM768 key share, ChaCha20-Poly1305 first
       (Xray-core v25.5.16 to v26.9.7 take it);
    2. the configured fingerprint as it is, ChaCha20-Poly1305 first (since v26.9.8);
    3. `firefox` with the key share (a path whose DPI freezes `chrome` with the key share);
    4. the configured fingerprint without its key share, AES-GCM first: the first candidate of a CPU
       with AES hardware, which v25.4.30 and older take. With a target that takes X25519MLKEM768
       those servers refuse `firefox` too.

    For one without the key share (`edge`, Edge 85):
    1. the configured fingerprint, ChaCha20-Poly1305 first (v25.5.16 to v26.9.7);
    2. the configured fingerprint, AES-GCM first, the hello of r33 (v25.4.30 and older, the servers
       given with `fp=edge` as a rule; it comes before `firefox`, which they refuse with a target that
       takes X25519MLKEM768);
    3. `firefox` with the key share (since v26.9.8).
  - The cache file keeps the choice for a server by the candidate's name. A name without the order is
    the hello it named up to r33, AES-GCM first under REALITY; the ChaCha20-first candidates are named
    `… (ChaCha20-Poly1305 first)`, so a choice r33 kept goes on meaning the hello it meant (loaded as
    the ChaCha20-first hello of the same name, an upgraded router walked three refused handshakes
    against such a server, and `fp=edge` failed). The block detector is told the fingerprint without
    the order. A hello without the key share that completes after a refused one no longer marks the
    server as one since v26.9.8, nor does `firefox` completing after a hello with the key share failed
    its verification: such a server refused ChaCha20-Poly1305, not a missing key share. The refusal
    line of a ChaCha20-first candidate names both causes.
  - Tests: `TestUTLSFallbackCandidatesWithoutAES`, `TestUTLSFallbackCipherOrderOption`,
    `TestUTLSFallbackChoiceOfR33` (r33's names load as the AES-GCM-first hellos),
    `TestUTLSFallbackOlderServerWithoutAES` (the walk for `chrome` with and without an ML-KEM target,
    and for `edge`; the refusal line; the detector's flags, and the fingerprint named without the
    order), `TestRealityOrderThroughDetour` (the first cipher of the hello sent through a proxy detour
    and directly; `chrome`, `edge`, `edge159`; `auto` and `chacha20_first`). On the engine's REALITY
    stand (Xray-core 24.11.21, 25.4.30, 25.5.16, 26.7.28, 26.9.9 and 26.11.9 in front of a target with
    and one without X25519MLKEM768; a mipsle client under qemu, a CPU without AES) `chrome` and `edge`
    connect to every server the client of r33 connects to, directly, through a detour and after an
    upgrade from r33's cache file, and with ChaCha20-Poly1305 wherever the server takes it on a direct
    dial. The release gate (`lab/gate.sh`) gains a fourth pass: `chrome` and `edge` with ChaCha20
    first and the fallback must connect to every Xray server with either target.
  - Limits: the cases that fail, fail with r33 the same way (a detour has no fallback: `chrome`
    against v25.4.30 or older whose target takes X25519MLKEM768, `edge` against v26.9.8 or newer).
    Under `auto` a REALITY outbound through a detour stays AES-GCM first, also against servers that
    would take ChaCha20-Poly1305. A router that took `firefox` from a server since v26.9.8 (with r33,
    or after a DPI episode) keeps it, AES-GCM first: the daily recheck of the choice tries only the
    first candidate, which such a server refuses. A choice r33 stored for a server of v25.5.16 to
    v26.9.7 is kept, AES-GCM first, until its daily recheck moves it to the first candidate. With
    `fp=edge` a server since v26.9.8 sees one more refused hello on the first connection. The first
    candidate (without the key share) is a hello no Chrome 155 or later sends on any CPU, as on a CPU
    with AES hardware. The unit tests that assume a CPU with AES hardware do not pin it: they pass on
    the CI's amd64 and arm64 hosts and would fail on a host without AES.

#### 0905 urltest: a verdict of the UDP of each member, and a choice for UDP that passes over a member whose UDP does not get through
`urltest-udp` · since r31 · [patch](../patches/v1.14/0905-urltest-a-verdict-of-the-UDP-of-each-member-and-a-ch.patch)
- The members are tested over TCP, and the choice for UDP was the choice for TCP: a member whose TCP
  works and whose UDP does not get through went on carrying the UDP of the group. With `udp_test`
  (DNS servers, `host:port`) the group keeps a verdict of the UDP of each member
  (`urltest_udp.go`); without the option nothing changes.
- A suspicion: the group wraps the packet connections it dials; three packets written by flows
  that have had no packet back for one retransmission timeout of the member (the one its TCP
  connections give), after the last packet that came back through the member. Whatever their
  destinations: a game or a call is one socket to one server.
- The test (`common/urltest/udp.go`, `UDPTest`): a DNS question over UDP through the member to every
  server of the list, again every retransmission timeout, for the time limit of a URL test; any DNS
  answer passes. After a test that passed the next waits two retransmission timeouts, then twice as
  long each time up to an interval: traffic that is never answered (the peers of BitTorrent) comes
  to cost one question an interval.
- A member that failed is passed over by the choice for UDP, and by the UDP of a balance, while
  another outbound's UDP gets through; its TCP is untouched. When that leaves no outbound, UDP goes
  by the choice for TCP as before. It is tested again after a round, then 1, 3 and 7 rounds later
  each time it fails, while the group carries UDP.
- The verdict is in the history of the process (`urltest.UDPResult`, `HistoryStorage.LoadUDPResult`,
  `StoreUDPResult`) and goes when the member fails a URL test.
- r34: the UDP connections of a member found down for UDP that have received nothing since its
  test began are closed (below).
- r35: the line about a member whose UDP does not get through says where the UDP of the group goes
  (1010); it said "by the other outbounds" also when none was left.
- r34: the silent UDP connections of a member whose UDP is down are closed:
  - The UDP test of the group (`udp_test`, 0905) passes over a member whose UDP does not get through
    in the choice for UDP, and leaves its TCP alone. The member keeps its URL test result, so
    `closeSilent` (0410, r33) never looks at it: a UDP connection open through it stayed there for as
    long as the device sent, and the keepalive of a WireGuard or AmneziaWG tunnel makes that forever.
  - `closeUDPDown` (`protocol/group/urltestgroup/urltest_close.go`) runs after every selection, beside
    `closeSilent` and `closeReturned`. Once for each failed UDP test of a member that is up by its URL
    test, it closes the member's UDP connections (only UDP, only those this group took through it)
    that have received nothing since the test began, taken as the result's time less the test's time
    limit (15 s, `C.TCPTimeout`). A connection that still receives stays: the test asks DNS servers,
    and a member may fail it while UDP to other hosts gets through. Nothing is closed while the choice
    for UDP is itself a member whose UDP is down, as when every outbound is so; a member down
    altogether is `closeSilent`'s. A close is logged at info: `outbound <tag>: UDP does not get
    through: closed <n> UDP connections through it that have received nothing since`.
  - Tests: `TestCloseUDPDownSilentOnes`, `TestCloseUDPDownAgainAtTheNextTest`,
    `TestCloseUDPDownEverywhereKeeps`. Five mutations (the rule not called, every UDP connection of the
    member closed, TCP closed too, a close with no better way, the window of `silentMargin` in place of
    the test's time limit) each fail at least one of them.
  - On an x86-64 OpenWrt VM (podkop 0.8.27's backend built on the change over r33's code; two
    sing-box SOCKS5 servers with UDP; a lasting UDP flow sending every 2 s, as a tunnel's keepalive,
    and a lasting TCP connection): when the server that carried them dropped the router's UDP, the
    group found it UDP-down 25 s after the cut and closed the lasting flow with the new UDP flows made
    before the test began; the flow's next datagram was answered through the other server 26 s after
    the cut, and the TCP connection stayed, answered, on the first server. With r33 the flow stayed:
    215 datagrams unanswered over 430 s.
  - Limits: a false verdict (DNS on 53/udp filtered at one exit while its other UDP works) now also
    closes that server's UDP flows silent since the test began, an idle WireGuard tunnel that answers
    only at its next handshake or a call on hold among them; they go on through another server, with
    another exit address. By design. A connection younger than the test that judged it is closed only
    at the next failed test (on the VM, flows made 1–13 s before a test that failed after 4 s were
    closed at the retest a minute later). Not checked on a router device, with WireGuard or AmneziaWG
    themselves, or with members other than SOCKS5. The VM check ran on sing-box 1.14.9: the code of
    the patch is the same in r34, and 1.14.10 changes the sing library under the stand's SOCKS5
    members (the addresses of the UDP relay, deadline timers).

#### 0906 tproxy: the sockets UDP is written back through are kept
`tproxy-writeback` · since r31 · [patch](../patches/v1.14/0906-tproxy-the-sockets-UDP-is-written-back-through-are-k.patch)
- A UDP session of a tproxy inbound is one per socket of the device, and what comes for the device
  is written back from a transparent socket bound to the address it came from. Upstream keeps one
  such socket a session, for the destination it began with, and for a packet from any other far end
  makes a socket, binds it, writes and closes it: every packet but those of the first far end, for
  a device that talks to many from one socket (uTP and DHT of BitTorrent, WebRTC, a game).
- The inbound keeps those sockets (`protocol/redirect/tproxy_writeback.go`): at most 512 in all
  (the connections a BitTorrent client holds by default: qBittorrent 500, Transmission 200), the
  one written through longest ago closed first, those of a session closed with it, one whose write
  failed not kept. They are not connected, so nothing comes in through them.
- An OpenWrt VM, numbered packets from one socket to UDP echoes through a Shadowsocks server, 2000
  a second: the CPU of the process for a packet echoed was 198–220 µs with one far end and
  241–255 µs with eight; with the sockets kept 191–202 µs and 194–205 µs.
- r32: sing-box 1.14.8 writes the packets for the far end a session began with in batches
  (`tproxyPacketBatchWriter`); a batch hands each packet of another far end to `WritePacket`, so
  those still go one by one through the sockets kept here.

#### 0907 grpc: a read delivers what the stream has, across the messages
`grpc-read` · since r31 · [patch](../patches/v1.14/0907-grpc-a-read-delivers-what-the-stream-has-across-the-.patch)
- The gRPC client (gun-lite, `transport/v2raygrpclite/conn.go`) read a stream through a buffer of
  4 KiB and delivered one message a read in two steps, so the 8 KiB messages of an Xray server
  reached the device in pieces of 4 KiB, a write for each.
- A read delivers what the stream has, across the messages, as much as the buffer of the caller
  takes. What is read ahead sits in a buffer of the pool, given back when it is empty: 32 KiB while
  a download runs, a header's worth while the connection waits (4 KiB stayed with every connection
  before). A message as long as the caller's buffer is read straight into it.
- An OpenWrt VM, 256 MB through one Xray server (VLESS over TLS): 8.9–10.3 s of the process's CPU a
  GB at 138–155 MB/s before, 3.0–3.2 s at 421–458 MB/s now (XHTTP there 6.0–6.8 s, no transport
  1.6–2.3 s).
- r34: the reader carries the fix of sing-box 1.14.10 (ce80d4615): a message whose gRPC length is
  0 is a whole message of 5 bytes, and the stream is read on after it
  (`TestGunReadPassesEmptyMessages`).

#### 0909 route: the connections idle longest closed when the system runs short of memory
`memory-guard` · since r31 · [patch](../patches/v1.14/0909-route-the-connections-idle-longest-closed-when-the-s.patch)
- Nothing limited the connections relayed. On an OpenWrt VM with 128 MB (17.4 MB available idle),
  930 held connections left 5.8 MB available; at 1352 the figure swung between 0 and 2.6 MB and
  the system was thrashing; at some 1600 the kernel killed the process, and the DNS of the LAN with
  it (r30 and r31 alike, `with_low_memory` too). TCP socket memory stayed below the kernel's mark.
- A guard of the connection manager (`route/conn_guard.go`) reads, once a second while it is awake
  (since r32 it sleeps while the connections are quiet: below), MemAvailable,
  telling a real 0 from a failed read (sing's `memory.Available` returns 0 for both, and in the
  bursts on the stand MemAvailable sat at 0 kB for 14–176 s, where a guard on sing's figure saw
  nothing), and the memory of TCP and UDP sockets against `tcp_mem` and `udp_mem`. Below the
  floor, half of `vm.min_free_kbytes` (8 MB on OpenWrt from 128 MB on), or past a mark, an episode
  begins; it ends when the memory is back above the floor by half of it again.
- At the first tick of an episode it closes an eighth of the relayed connections (one while there
  are fewer than 16), those that carried nothing for longest. It passes over a connection that
  carried bytes since the previous tick, and one that has given the device nothing yet in its
  first 10 s (the first byte of 732 fresh requests through proxies came at p99 5.8 s, at most
  7.0 s). After a closing tick it closes again only while the memory is below half the floor
  (4 MB), or after it fell 2 MB below the best since: the re-arm of upstream's OOM killer
  (1.14.5), for partial closes. At a steady state the reading moved 2 MB in a second 7 times in
  3147 s; paused downloads and floods of new connections moved it that much in 1–7 s. Near 0 the
  memory thrashes and a reading whose best is under 2 MB cannot fall 2 MB, so below half the floor
  the guard does not wait: with a mark of 0 it waited there and the memory sat at 0 kB for 8–21 s.
- A closed TCP connection is reset on the device side (`SO_LINGER` 0 on the socket found with
  `common.Cast`): a plain close left a paused download's socket as an orphan in FIN_WAIT1 holding
  0.7–0.86 MB for 4–6 minutes, and those orphans kept episodes open for minutes.
- Each relayed connection writes the second of its last bytes on its inbound end (a load, and a
  store once a second at most), and sets a flag once at its first byte to the device.
- The same VM with the guard: in the runs of 5, 10 and 20 paused downloads and a burst of six, over
  XHTTP/3 and Hysteria2, the memory did not reach 0 kB (the least reading 548 kB), and in a repeat
  with the code as released it sat at 0 kB for 6 and 10 s; no process was killed in any of them,
  where r30 spent 241 and 91 s at 0 kB and was killed three times, and the downloads nobody read
  were closed. With 1000, 2000 and 3000 held connections opened in steps no kill, 2.7 MB available
  at the least (2.8 MB in the repeat), and a download beside them completed 108 transfers of 108
  (109 of 109) (`lab/runs/2026-12-06-guard/g2f`, `lab/runs/2026-12-07-final`).
- Limits: the guard does not force the Go runtime to give memory back (a forced collection at every
  closing tick had an unmeasured cost on slow routers), so an episode outlasts the shortage by tens
  of seconds (after a burst the guard closed three more connections in that tail, two of them test
  downloads still running); a shortage closing cannot cure, such as a file in a tmpfs, has
  connections closed for as long as it lasts (107 in 180 s on the stand, against 36 for a guard that
  waited for a fall only; 8–10 in 10 s while the reading sat under half the floor); a reader that
  keeps carrying bytes is never closed, however much it holds (XHTTP over HTTP/3 at 256 KB/s and
  more, about 7 MB), and a slower one can be closed in a gap of 2 s; small idle connections go
  first, and paused downloads behind them wait for the next fall; a burst of paused XHTTP/3
  downloads on a fast path fills the memory within a second; the reset drops what a slow device had
  not read yet; plain HTTP through the http or mixed inbound gets no reset; the guard reads the
  memory of the whole system and does not act on a container's limit (the room under a cgroup's
  limit counts the cache of files as used); its clock is wall time; 3000 held connections opened at
  once 15 s after the start still got the process killed after 8.5 minutes, where the same 3000
  opened 5 minutes after the start, after steps of 1000 and 2000, did not: the guard closed five
  times in its first 30 s and then, while the system thrashed, closed nothing that showed for 7
  minutes, for a reason not found (its log lines were lost).
- r32: the guard sleeps while the connections under it are quiet (`route/conn_guard_sleep.go`).
  Once none has carried a byte, and none has come, for 10 s while no episode is open, it reads the
  memory every 10 s instead of every second, and the first byte or connection wakes it with a
  reading at once. The two files of `/proc` are kept open and read again with `pread`. At rest on
  an OpenWrt VM (mipsel, 128 MB, Go 1.26.12) the process used 0.37 % of a core and made 846 system
  calls a minute, against 0.83 % and 5379 with a reading every second and 0.40 % and 577 without
  the guard; with a keep-alive of a byte a minute, 0.51 % against 0.82 %. On big-endian MIPS the
  same rest cost 0.16–0.67 % and 859 calls against 0.56–0.95 % and 6702. Eight paused downloads
  started at once after a minute at rest on the 128 MB x86 VM took the memory below the floor 1–4 s
  after their start, and the sleeping guard read the shortage 1–2 s after the start, as the guard
  that never sleeps did (three rounds each, no process killed). Memory taken by something else
  while every connection is quiet is seen up to 10 s later, as by upstream's OOM killer at rest
  (`lab/runs/2026-12-13-guard-idle`).

#### 0910 urltest: the member in use compared by the least of its recent delays
`urltest-least` · since r31 · [patch](../patches/v1.14/0910-urltest-the-member-in-use-compared-by-the-least-of-i.patch)
- The URL test of the member a group uses waits in the queue that the group's own traffic fills,
  and the tests of the other members do not: the member in use looks slower than it is, the group
  switches, the queue drains, and the group switches back, round after round for as long as a
  download runs (10 switches in the 20 rounds of a 10-minute download on the stand, at 30 s).
- A selection compares the member in use by the least of the medians its rounds stored within
  the last 5 minutes (`urltest.LeastWindow`; `HistoryStorage.LoadURLTestLeast`), or by its last
  one when that is less; every other member by its last median, as before, with the same
  tolerance. The windowed minimum of the base delay of a path, as Linux keeps the least RTT of a
  TCP connection over 300 s, LEDBAT the base delay (RFC 6817) and Tailscale the best DERP latency
  of 5 minutes. Only the member in use gets it: a candidate that became slower would otherwise be
  compared by its old delay. A member whose test fails has no window and is left at once.
- On the stand at podkop's cadence (a round a minute, five URLs, the median of five rounds), a
  download of 15 minutes through a member whose own egress was shaped switched the group 4 times
  without the rule (the first after 237 s), and with it not once in one run and twice in another on
  the final build (the first after 537 s); with a shaper downstream the median alone kept the group
  still, and the rule switched it twice in one of two cases: past the first 5 minutes the member
  stays only while its loaded delay is within the tolerance (in those runs 1–3 ms past it). A member whose delay rose by about
  100 ms was left 415 s after the rise, 175 s without the rule (`lab/runs/2026-12-06-f98min`).
- Limits: the window holds at test intervals of a minute or less; at 3 minutes it keeps one
  loaded round of two, at 5 minutes none. A member that really became slower is kept up to the
  window after its last faster round, plus the lag of the median.

#### 0911 dialer: a name that is not resolved is a failure to connect, without the response code of its lookup
`dialer-unresolved` · since r33 · [patch](../patches/v1.14/0911-dialer-a-name-that-is-not-resolved-is-a-failure-to-c.patch)
- `dns.Router.Lookup` fails with `lookup <name>: <code>`, an error that wraps `dns.RcodeError`, and
  the resolving dialer (`common/dialer/resolve.go`) returned it as the error of the dial. A DNS
  transport dials its server through that dialer, so the error became the error of the exchange,
  and the places that turn a response-code error into a reply with that code took it for the
  server's answer to the query: `dns/client.go` (`exchangeToTransport`, upstream lines, the same in
  v1.14.9 to v1.14.12), the group of 0316 (`groupResult`), the fallback of 0404 and the silent
  state of 0901. A resolver that answers NXDOMAIN for the name of a DoH or DoT server made every query to that
  server an NXDOMAIN reply: a group did not move on to its next member, the fallback did not ask
  the provider's servers.
- The dialer returns a new error with the text of the lookup's error and without its chain
  (`notResolved`), at its four lookups (`DialContext`, `ListenPacket`, the parallel dials). Only an
  error that carries a response code is replaced, found through the method `Rcode() int`, which
  `dns.RcodeError` gets (package dns imports the dialer, so the dialer cannot name the type); a
  deadline, a cancellation, `dns.ErrServerSilent` and a logged failure are passed on as they are.
  The text is kept because an embedding program reads it (EMBEDDING.md, `lookup `).
- Tests: the dialer over a serial and a parallel inner dialer for NXDOMAIN, SERVFAIL and REFUSED
  and for the errors passed on; a real router, client and resolving dialer in `dns` for a single
  server (the reply is SERVFAIL, and a server that itself answers NXDOMAIN is still an NXDOMAIN
  reply), for a group (the next member answers, the server is set aside) and for the fallback (the
  provider's servers answer).
- On a closed stand (an OpenWrt container on arm64) with a resolver that answers NXDOMAIN for the
  name of the list's DoH server: 6 of 6 device questions answered by the list's next server (first
  2 ms) or, with nothing else in the list, by the provider's servers (first 4 ms); 31 of 31 over a
  minute with an unstable third server; with r32 0 of 6, 0 of 6 and 0 of 31
  (`lab/runs/2026-12-16-bootstrap-matrix`, m4 and m4c).
- Not covered: a response code that reaches a transport from a lookup the resolving dialer does
  not make: the lookup of an ECH configuration (`common/tls/ech.go`) and the protocols that resolve
  their peers themselves (a Hysteria2 realm, WireGuard, Tailscale, OpenVPN, OpenConnect).

#### 0912 tls: a uTLS ClientHello without public-key work that is thrown away
`utls-hello-keys` · since r33 · [patch](../patches/v1.14/0912-tls-a-uTLS-ClientHello-without-public-key-work-that-.patch)
- Three pieces of public-key work a uTLS hello did on every connection and discarded. The GREASE
  ECH extension (the Chrome family, Firefox 148) took its encapsulated key from a whole HPKE sender
  setup against a dummy public key: a key pair, a key exchange and the key schedule, for the 32
  bytes of the sender's public key. Firefox 148's preset made an X25519 key for the X25519 key
  share, and the key of the hybrid share replaced it after. The hello without X25519MLKEM768 (the
  fingerprint fallback of 0414) was made with the group first, keys and all, and rebuilt without it.
- `common/tls/utls_spec.go`: the GREASE key comes from a key generation alone, set before uTLS
  fills the extension in, as BoringSSL makes its GREASE key; Firefox's specification carries uTLS's
  reuse mark (`ReuseHybridAndClassicalKeyShares`), so one key is made for both shares; the group and
  its key share leave the specification before the keys are made.
- The hello on the wire keeps its form. From the same random source every field but the GREASE ECH
  extension is the same byte for byte as the hello uTLS itself makes (`TestNewUClientHelloUnchanged`),
  and that extension keeps its layout with a fresh curve point as the key
  (`TestGREASEECHKeyFilled`); Firefox's X25519 share is the X25519 half of its hybrid share
  (`TestFirefoxKeyShareReuse`); the fallback hello has no ML-KEM group and no ML-KEM key was made
  (`TestNewUClientWithoutMLKEM`); the rebuilt hellos complete a TLS 1.3 handshake against the
  standard library's server with the keys they announce, for Chrome, Firefox, Safari and Edge, with
  the hybrid share, with X25519 alone and as the fallback hello (`TestNewUClientHandshake`).
- Measured, the building of a hello on an aarch64 server (one CPU, 6 runs of 3000 hellos; not a
  router, the ratio is the result): Chrome 796 → 623 µs, Firefox 816 → 488 µs, the fallback hellos
  of Chrome and Firefox 801 → 376 µs and 822 → 396 µs. On a Filogic 820 the GREASE setup alone was
  1.2 ms of the 15.3 ms the engine spends on a REALITY connection.
- On a stand (x86_64, containers; the `sing-box` of the r33 `podkop-engine` package with r32's
  beside it as the control): the release gate, the REALITY servers of thirteen Xray-core versions
  from 24.11.21 to 26.11.9 in front of two targets, gives r33 what it gives r32 (442 checks). With
  the fingerprint fallback on, where Xray-core 24.11.21 and 25.4.30 stand in front of a target
  that prefers X25519MLKEM768 and the configured hello cannot pass, the candidate that passes is
  the hello without the group, for chrome, firefox and safari, as with r32 (the engine's log:
  `chrome without X25519MLKEM768 is answered; it is used`). Against nginx with OpenSSL 3.5 told to
  take one key exchange group only, 24 cases of four fingerprints, r33 does what r32 does: the
  hybrid share is taken (X25519MLKEM768), the X25519 share is taken (Firefox's is the key it
  shares with the hybrid one), and a server that takes only P-256 gets a new key after its
  HelloRetryRequest. One case fails with both engines and is not of this patch: Firefox's hello
  carries a P-256 key share, uTLS keeps the private key of the first classical share only, and a
  server that chooses P-256 ends in `tls: invalid server key share` (fixed in r34 by the uTLS copy
  of 0002).
- r34: a server that takes P-256 only, in `TestNewUClientHandshake`; with metacubex/utls (the
  control) only `firefox/p256` fails, with `tls: invalid server key share`, and the other
  fingerprints reach P-256 through a HelloRetryRequest with either uTLS. The uTLS copy of 0002 has
  the key.
- r34: the GREASE ECH key of a Firefox hello is random bytes:
  - Since r33 the engine fills the encapsulated key of the GREASE ECH extension itself, with the
    public key of a fresh X25519 key pair (`fillGREASEECHKey`), for every fingerprint: BoringSSL makes
    the key of its GREASE so. Firefox sends random bytes there. An X25519 key is a number below 2^255
    written from the low byte, so the top bit of its last byte is never set; in the hellos recorded
    on 2026-12-17 it was set in 11 of 20 of Firefox 162.0.1 and 148.0, in none of the 37 Firefox
    hellos of uTLS (podkop-engine r33 and Xray-core 26.11.9 alike) and in none of the 35 of Chrome 159
    and Edge 159. An observer that reads the bit tells the `firefox` of uTLS from Firefox after a few
    hellos.
  - The hellos of Firefox get 32 random bytes; the others keep the X25519 key. A Firefox connection is
    spared the scalar multiplication of the key pair, about 0.6 ms on a Filogic 820; building a
    Firefox hello on an arm64 server (Neoverse N1) took 329 µs against 485 µs with r33's Firefox 148.
  - Test: `TestGREASEECHKeyOfFirefoxIsRandom`, 64 hellos of each: the bit set in some `firefox` keys
    and clear in others, never set in the keys of `chrome`, `edge159` and `chrome_pq`; with the X25519
    key for `firefox` (the control) it fails. In the built binary the bit was set in 307 of 600
    `firefox` hellos and in none of 600 `chrome` hellos.

#### 0915 tls: chrome is the hello of Chrome 155 to 159, firefox the one of Firefox 162, edge159 the one of Edge 159
`utls-browsers` · since r34 · [patch](../patches/v1.14/0915-tls-chrome-is-the-hello-of-Chrome-155-to-159-firefox.patch)
- Up to r33 `chrome` sent the Chrome 133 of uTLS and `firefox` the Firefox 148 of uTLS. The
  browsers of December 2026 send others, recorded on 2026-12-17 from Chrome 159.0.8154.107, Edge
  159.0.4402.55 and Firefox 162.0.1 on Linux (`common/tls/testdata/hello-*.hex`):
  - Chrome 159 sends the hello of Chrome 155 (refraction-networking/utls 6ebdceb2, not in
    metacubex/utls): a GREASE value and ML-DSA-44, -65 and -87 at the head of the signature
    algorithms, and `trust_anchors` with the 28 IDs of the Chrome Root Store. Xray-core 26.11.9
    sends this hello for `chrome` as well (26.10.31 and older: Chrome 133).
  - Edge 159 sends the same hello without `trust_anchors`.
  - Firefox 162 no longer sends the two ECDHE-ECDSA suites with CBC and the ffdhe groups, and sends
    `session_ticket` and `psk_key_exchange_modes`, which the Firefox 148 of uTLS lacks (Firefox
    148.0 itself sends both).
- `common/tls/utls_spec_chromium.go`, `utls_client.go`: `chrome` (also the empty fingerprint and the
  old `chrome_*` names) is Chrome 155, `firefox` Firefox 162, the new `edge159` Edge 159; `random`
  draws among Chrome 155, Firefox 162 and Safari 26.3. `edge` stays Edge 85, which Xray-core sends
  for `fp=edge`: of the 18 REALITY servers that worked among the servers of provider links tried on
  2026-12-17, three, all given with `fp=edge`, refused any hello with the X25519MLKEM768 key share.
  The fallback would get such a server through with Edge 159 without that key share; without the
  fallback, `fp=edge` as Edge 159 would stop working. A link may name `edge159` (`fp=edge159`, in
  any case; `common/sharelink/tls.go`), a name of this engine only. The documentation of the TLS options
  (`docs/configuration/shared/tls.md`) lists `edge159` and says which hello each name sends.
- Tried against, on 2026-12-17: 18 builds of Xray-core from 1.8.1 to 26.11.9, REALITY and TLS (TCP,
  TCP limited to TLS 1.2, WebSocket, gRPC, XHTTP), with and without the fallback: the same results
  as the hellos of r33. 55 sites (CDNs, the usual REALITY targets, Russian sites), the certificates
  verified with the roots of Debian and of OpenWrt 24.10.8: 328 of 330 handshakes succeeded; the
  two others were `firefox` (Firefox 148) and Firefox 162 alike against a server that answers with
  P-256 (0002). No site gave another certificate path to the hello with `trust_anchors`. The Russian
  DPI, four routers on four lines, bursts of 20 and 50 connections at once: the hello of Chrome 133
  froze the servers in 23 of 23 clean bursts on three of the lines, after which the server took no
  ClientHello of any kind for 4.5 to 5 minutes; the hellos of Chrome 155, Edge 159, Firefox 148 and
  Firefox 162 froze them in none of 105.
- Building a hello on an arm64 server (Neoverse N1, medians of 10 rounds) costs what it cost:
  `chrome` 617 µs against 622 with r33's Chrome 133, `edge159` 606 µs.
- Tests: `TestHellosAsBrowsersSendThem` holds the three hellos to the recordings (what a browser
  draws on each connection compared by its form); `TestNewUClientHandshake`,
  `TestNewUClientWithoutMLKEM`, `TestGREASEECHKeyFilled` and `TestChromeHelloWithoutAESHardware`
  take `edge159` as well; `TestFingerprints` reads `fp=edge159` and `fp=Edge159` from a TLS and a
  REALITY link without a warning.
- Limit: Chrome offers ML-DSA signatures, which this uTLS cannot verify. A server that has only an
  ML-DSA certificate fails the handshake; none was seen.
- The extensions in an order drawn with equal chances:
  - Chrome and Edge shuffle the extensions of their hello on every connection; BoringSSL draws the
    order with a Fisher-Yates shuffle, every order equally likely. `utls.ShuffleChromeTLSExtensions`
    keeps the GREASE extensions, the padding and `pre_shared_key` in place by shuffling the whole list
    and skipping each swap that would move one of them, and the orders it gives are not equally
    likely. Of the 17 extensions of the hello of Chrome 155 that move, the server name, which the list
    holds first after the GREASE, stays first in 11.0 % of the hellos against 5.9 % with Chrome, and
    1.89 of them stay where they were against 1.00 (a simulation of 300,000 draws; the divergence of
    the server name's place alone is 0.0196 nats: some 350 hellos tell the two apart with an error of
    one in a thousand). Xray-core, stock sing-box and every client of uTLS share the bias.
  - `shuffleChromiumExtensions` keeps the same extensions in place and shuffles the others with a
    ChaCha8 stream seeded from crypto/rand (`math/rand/v2`'s Shuffle is Fisher-Yates). 600 hellos of
    the built `chrome`: the server name first in 6.2 % (5.9 % expected), 0.97 extensions a hello at
    their place in the specification (1.00 expected).
  - The hellos of Chrome 155 and Edge 159 also get BoringSSL's padding (RFC 7685) after the last GREASE
    extension: BoringSSL pads a hello of 256 to 511 bytes to 512 (`ssl_add_clienthello_tlsext`). The
    specification had none, and the hello of `edge159` without its X25519MLKEM768 key share, which the
    fingerprint fallback sent first up to r34 (1013), was 506 bytes. The extension writes nothing outside
    that window, so the hellos with the key share (over 1,200 bytes) are the same byte for byte.
  - Tests: `TestChromiumExtensionOrderUniform` counts the place of every extension in 34,000 hellos of
    `chrome` and 32,000 of `edge159` and allows six standard deviations a count; with
    `utls.ShuffleChromeTLSExtensions` in the specification (the control) it fails, the SCT extension
    at its own place in 3,803 hellos against 2,000 ± 43. `TestShuffleChromiumExtensionsKeepsTheFixed`:
    GREASE, padding and `pre_shared_key` stay. `TestChromiumHelloPadding`: `chrome` and `edge159`,
    server names of 1 to 60 bytes, with and without the key share.

#### 0920 clashapi: a delay test keeps an http:// URL that a URL test group of the outbound tests with
`clashapi-delay-link` · since r34 · [patch](../patches/v1.14/0920-clashapi-a-delay-test-keeps-an-http-URL-that-a-URL-t.patch)
- The Clash API tests a delay with the default URL of the engine in place of any `http://` URL
  (upstream 9d32fc9bd): a dashboard asks with a plain-HTTP default of its own. A URL that the
  configuration gives a URL test group is no such default. A test of one of its members with
  another URL measures what the group never asks for: a member that reaches the group's sites and
  not the default one is told down, and the group, which takes the result of a test by hand, leaves
  it until its next round.
- `experimental/clashapi/proxies.go`: the delay test of an outbound (`/proxies/{name}/delay`) keeps
  an `http://` URL when a URL test group that holds the outbound, itself or through a group in it,
  tests with that URL (`testedWith`, through `(*urltestgroup.URLTest).TestLinks`, a copy of the
  group's URLs). `api_meta_group.go`: the delay test of a group that is no URL test group
  (`/group/{name}/delay` of a selector) does the same for each member; the members that keep the URL
  and the others are tested at once, within the time of the request. A plain-HTTP URL that no such
  group names is replaced as before.
- Tests: `TestProxyDelayKeepsTheURLOfItsGroup` (a direct member, a member through a nested group, a
  URL of another group, the dashboard's default, an https URL), `TestGroupDelayKeepsTheURLOfEachMember`
  (4 cases).
- On an OpenWrt VM (25.12.6, x86-64) with podkop 0.8.27 and three Shadowsocks servers, the hand
  test of a server of a rule whose URL test checks an `http://` URL failed with r33: the stand's
  web server saw nothing, and www.gstatic.com was asked (on a router, where gstatic answers, the
  result is the delay of gstatic under the rule's URL). With the r34 engine it gave 5 ms, and the
  server asked the rule's URL. The test of the rule's URL test group gave the same with both.
- Limits: a member that no URL test group holds (a selector of one server, say) is still tested with
  the default URL. The result of a test by hand goes into the history of the member, as upstream: a
  member tested with one group's `http://` URL and failing there was left by every URL test group
  that holds it, as with an `https://` URL already. Since r35 a failed one takes nothing away; the
  group tests the member itself (1019).

### Layer 10: new features since r35

The beds of the tests are named, because none of them is a router: "container" is sing-box beside its
servers in Docker containers, "VM" OpenWrt in an x86-64 virtual machine, "qemu" the mipsle program
under qemu-user, which Go takes for a CPU without AES instructions. A figure of a router names the
router and the day.

#### 1001 common/tls: ChaCha20-Poly1305 first on a CPU without AES, and the hello every REALITY server takes is searched for
`tls-chacha-first` · since r35 · [patch](../patches/v1.14/1001-common-tls-ChaCha20-Poly1305-first-on-a-CPU-without-.patch)
- On a CPU without AES instructions (every MIPS and 32-bit ARM, arm64 without the crypto extensions)
  `utls.cipher_order` `auto` puts ChaCha20-Poly1305 first with TLS and with REALITY, whether the
  fingerprint fallback is on or not, and through a detour too: for `chrome`, `edge`, `edge159`,
  `firefox` (its TLS 1.3 suites only, as Firefox's source does it on 32-bit ARM; read, not recorded) and
  `randomized`. `random` is drawn from Chrome and Firefox there. `safari`, `ios`, `qq`, `360` and
  `android` have one order. `randomized` follows `aes_first` and `chacha20_first` too.
- Why r34 left REALITY at AES-GCM without the fallback: some servers refused the other order. A REALITY
  server knows its client by the session ID, which is sealed with an AEAD. The servers of Xray-core
  1.8.3 to 25.4.30 and of sing-box 1.12.0 to 1.12.9 open it with ChaCha20-Poly1305 when the hello puts
  that first; all others, older and newer, open it with AES-GCM whatever the hello is
  (`realitySessionIDSeal`; 17 releases in containers). So no hello with ChaCha20-Poly1305 first is
  taken by every server, and a link does not say which server is behind it. The dial tries both.
- The hellos in their order, REALITY on a CPU without AES (1013 changes the first row and takes the last
  hello of `safari` out):

  | Fingerprint | Hellos |
  |---|---|
  | `chrome`, `firefox`, `edge159`, `random`; fallback on | without the key share; with it; without it, the session ID sealed with ChaCha20-Poly1305; without it, AES-GCM first |
  | `randomized`; fallback on | the same, with `firefox` in the second place |
  | `edge` (Edge 85, no key share); fallback on | as it is; the session ID sealed with ChaCha20-Poly1305; `edge159`; AES-GCM first |
  | all of these; fallback off | as configured; the session ID sealed with ChaCha20-Poly1305; AES-GCM first |
  | `safari`; fallback on, no detour | without the key share; `firefox`; `firefox`, AES-GCM first; as configured |
  | `ios`, `qq` (no key share); fallback on, no detour | as configured; `firefox`; `firefox`, AES-GCM first |

  All of them have ChaCha20-Poly1305 first but those that say AES-GCM, and the hellos of `safari`, `ios`
  and `qq` themselves. `chrome` and `edge` do not go on to `firefox` on such a CPU any more.
- With the fallback off, or through a detour, only a refusal moves a dial on: no ClientHello is watched
  and no dial waits for another. Kernel TLS, the credentials of the full gRPC and ShadowTLS have no
  search behind them and keep AES-GCM first under `auto`.
- The names of the hellos in the log and in the cache file: `… (ChaCha20-Poly1305 first)`,
  `… (ChaCha20-Poly1305 first, session ID sealed with it)`, `… (AES-GCM first)`. A choice of r33 or r34
  has a name without an order, which is no hello of such a list: the server is searched again, once.
  AES-GCM first, where a hello with ChaCha20-Poly1305 has worked before, is used and not kept; the
  others are tried again, once a day.
- A REALITY server that begins to refuse the hello in use is searched again at once, on a CPU with AES
  too. A server that closes the connection on a hello with the key share counts as one that refuses it
  (Xray-core up to 1.8.3, sing-box up to 1.11). A dial goes on over at most 3 refused handshakes.
- A connection this host closes during the handshake, as it does with all of them when the network
  changes, says nothing of the server: what is known of the hello stays, and the dial tries it again.
  Not through a detour, where the end of a stream may be reported the same way.
- The error of a failed verification names what may be the cause: which servers refuse such a hello, or
  a wrong `public_key`, `short_id` or `server_name`. It is `tls.ErrRealityVerification` for every
  fingerprint, also when the handshake ended on the target's certificate; the connection of such a
  handshake is closed now (left open since upstream 1.14.7).
- The warning about `edge`, `ios` and `qq` with REALITY comes only where nothing goes on to another
  hello (the fallback off, kernel TLS).
- Tests: containers with 13 released servers, the order forced on x86, with and without the fallback
  and a detour, 1032 cases against r34: 122 connect that did not, none is lost. The same as an MT7621
  has it, `auto` under qemu, 8 servers, 320 cases: 14 and none. The servers stood still and the lines
  lost nothing. With AES instructions the hellos of 792 cases (seed, fingerprint, order, TLS or REALITY)
  are r34's byte for byte but for the 24 of `randomized` with `aes_first`.
- What it is for: on an MT7621 router a REALITY download without flow came to 2.85 MB/s with
  ChaCha20-Poly1305 and 1.84 MB/s with AES-128-GCM, at 469 and 714 s of engine CPU a GB (2026-12-19,
  a program built for the comparison). r35 itself was measured on no router.
- The price: refused handshakes before the first good one, once for each server and then remembered:
  two with Xray-core 1.8.3 to 25.4.30 (`edge`, and with the fallback off: one), one since 26.9.8
  (`edge`: two), else none.
- Limits: on a CPU with AES one start in three draws a `randomized` with ChaCha20-Poly1305 first, which
  the servers of 1.8.3 to 25.4.30 refuse with the fallback off or through a detour, as in r34. There
  is no search through a detour on a CPU with AES.

#### 1002 anytls: sing-box 1.15's AnyTLS, on SagerNet's sing-anytls
`anytls-lib` · since r35 · [patch](../patches/v1.14/1002-anytls-sing-box-1.15-s-AnyTLS-on-SagerNet-s-sing-any.patch)
- `protocol/anytls` of sing-box 1.15.0-beta.1 on `github.com/sagernet/sing-anytls`, in place of
  `github.com/anytls/sing-anytls` v0.0.11. The options are the same.
- A server chooses the padding of its clients. With v0.0.11 such a scheme could end the whole engine, or
  take its memory, and it was enough that the server was tested: 22 of 78 runs in containers and 14 of
  40 with the mipsle program under qemu ended so with r34, none with the new library.
- A burst of large UDP packets no longer breaks the connection that carries UDP (container, 30 Mbit/s
  into a line of 20: 5 of 5 broken with r34, 0 of 5 now).
- `close.go`: the close of a stream whose write is stuck takes 5 s at most and then closes the session.
  The new library gives a write of data no limit, and a group that leaves a member, or the memory
  guard, closes its connections one after another.
- What else is different: the sessions of a server that is only tested are closed at once, not after 30
  to 60 s; the outbound closes its sessions itself when the interface changes; the request goes out with
  the first data.
- Tests: 40 pairs of clients and servers in containers (anytls-go 0.0.13, sing-box 1.14.10, mihomo
  1.19.35, r34): all work. CPU a GB is r34's to within a few percent there. No VM, no router.

#### 1003 anytls: a limit for the padding a server may ask for in a session
`anytls-padding-limit` · since r35 · [patch](../patches/v1.14/1003-anytls-a-limit-for-the-padding-a-server-may-ask-for-.patch)
- More than 1 MiB of padding in a session, or a write with padding that takes longer than 15 s, ends the
  session with an error that says so. The default scheme makes 10 KB in a session. Without the limit a
  server that is only tested can have a client send gigabytes.
- Container: a hostile server that was only tested got 191 MB in 100 s, with the limit 3.4 MB.
- Limits: a server whose own scheme asks for more than 1 MiB in a session no longer works. A scheme with
  more than 65535 bytes for the handshake breaks the requests to its server only (the library writes
  that length into 16 bits). On a bad line (600 ms, 10 % loss) 13 to 14.5 % of the connections fail at
  the 3 s the library gives a server for its answer.

#### 1004 ssh: a server that has fallen silent is left after 30 s, a limit for the opening of one connection
`ssh-keepalive` · since r35 · [patch](../patches/v1.14/1004-ssh-a-server-that-has-fallen-silent-is-left-after-30.patch)
- All connections of an SSH outbound are channels of one SSH connection, and nothing asked whether its
  server was still there: when the way dropped it without a word they stood still for 951 to 956 s
  (container, r34). Now, while a connection is open, 15 s of silence bring the question
  `keepalive@openssh.com`, as OpenSSH's client sends it, and 15 s more without a sign of life end the
  session; the next connection makes a new one. For the first connection after a rest: 15 s.
- A server that is busy is not a dead one: OpenSSH and dropbear look names up in the thread that serves
  the session. While the kernel says that its TCP confirms, the server gets 30 s more for each
  connection that waits for it, 10 at most: up to 330 s. Behind a detour, and not on Linux, the kernel
  cannot tell, and the limit is 45 s.
- One connection through the server is given up after 20 s (r34 waited as long as the client did); the
  time it waits behind others does not count. All who wait share one login.
- A crash is gone that r34 and sing-box 1.14.10 have: a login that ended in the moment the last client
  gave up stopped the engine (a nil pointer).
- Tests: containers with OpenSSH 10.0 and dropbear. No other server, no router.
- Limits: a server silent for more than 330 s because of its DNS loses its living connections (r34 let
  them wait, 673 s in the run). Something that confirms TCP in the server's place, as an accelerator of
  a mobile network does, puts the end of a dead server off, 45 to 330 s.

#### 1005 ssh: a warning when host_key is not set, once for each key the server shows
`ssh-host-key-warning` · since r35 · [patch](../patches/v1.14/1005-ssh-a-warning-when-host_key-is-not-set-once-for-each.patch)
- Without `host_key` every server passes, and whoever stands on the way gets the password. The log says so
  once for each key the server shows, with its type, its SHA-256 fingerprint and the line to put into
  `host_key`; a second key is told as another than before. The connection is made as before.

#### 1006 ssh: with host_key set the server is asked for the types of the keys in it
`ssh-host-key-algorithms` · since r35 · [patch](../patches/v1.14/1006-ssh-with-host_key-set-the-server-is-asked-for-the-ty.patch)
- A server with keys of several types shows the one the client asks for first, ECDSA by default. With
  only its Ed25519 key in `host_key` the right server was refused. An empty `host_key_algorithms` is now
  made from the types in `host_key`, in the default order (an RSA key: `rsa-sha2-256`, `rsa-sha2-512`,
  `ssh-rsa`). A list that is set stays.

#### 1007 ssh: ChaCha20-Poly1305 first on a CPU without AES instructions
`ssh-cipher-order` · since r35 · [patch](../patches/v1.14/1007-ssh-ChaCha20-Poly1305-first-on-a-CPU-without-AES-ins.patch)
- Without `cipher` the client asks for `chacha20-poly1305@openssh.com` first on such a CPU, and the server
  takes the first it knows. x/crypto asks for AES-GCM on every CPU. A `cipher` list that is set stays.
- Of the ciphers alone, on an MT7621 router with the x/crypto of 0002: 35 MB/s against 3.2 with
  AES-128-GCM. The speed of an SSH server through such a router was not measured. In containers OpenSSH
  10.0 took ChaCha20-Poly1305 of the mipsle program under qemu, and AES-GCM of a CPU with AES.

#### 1009 sharelink: a VMess link that names no packet encoding gets XUDP
`decode-link` · since r35 · [patch](../patches/v1.14/1009-sharelink-a-VMess-link-that-names-no-packet-encoding.patch)
- `decode-link` writes `packet_encoding: "xudp"` for a VMess link, in the JSON form of v2rayN and in the
  URL form, when the link names none. Xray and mihomo do the same. Without an encoding sing-box sends
  the packets of a UDP socket to the first address the socket wrote to, so calls and games that use
  several addresses did not work.
- What a link names stays: `packetEncoding=none`, `xudp`, `packet`, `packetaddr`, and `sb.packet_encoding`,
  an empty one too. An outbound written by hand is not touched.
- Containers, one socket to four addresses: with Xray and sing-box servers all four answer, with r34's
  outbound all four packets went to the first; V2Fly 5.53.0 and 4.45.2 behave as before.
- Limit: it helps what goes by address. One socket that writes to two names through FakeIP still loses
  the second at Xray and sing-box servers.

#### 1010 urltest: the line about UDP that does not get through tells where the UDP of the group goes
`urltest-udp` · since r35 · [patch](../patches/v1.14/1010-urltest-the-line-about-UDP-that-does-not-get-through.patch)
- The warning of a failed `udp_test` said that the UDP of the group goes by the other outbounds, whether
  there were any or not. It now names those it goes through, or says that no outbound is left whose UDP
  gets through and names the one it goes on through. The choice is the same.

#### 1011 tor: tor runs beside the engine and is started again when it ends
`tor-restart` · since r35 · [patch](../patches/v1.14/1011-tor-tor-runs-beside-the-engine-and-is-started-again-.patch)
- The start of the engine started tor and waited 2 s for it: a tor that was slow, missing or refused an
  option stopped the start of everything, and one that ended later was not started again. Now the
  engine starts without waiting. A tor that ends, or does not start, is started again after 5, 10, 20, 40
  and then 60 s; one that was ready for a minute begins with 5 s again. Another start of the engine is
  not needed after tor is installed.
- While tor is not ready a connection waits for it, 5 s at most, and fails with the reason; it never goes
  another way.
- tor ends with the engine, also when the engine is killed.
- `data_directory` is made if it is not there, with an empty `torrc`, and never removed; without the option
  a temporary directory is used. The `torrc` options go to tor in one command, so options that need each
  other work, and a percent sign in one arrives as it is. `RunAsDaemon` of a torrc file is overruled.
- Tests: containers with tor 0.4.9.18. No router.

#### 1012 tor: an outbound starts no other program than tor unless the configuration permits it
`tor-restrict` · since r35 · [patch](../patches/v1.14/1012-tor-an-outbound-starts-no-other-program-than-tor-unl.patch)
- An outbound may come from a subscription or from the owner of a server, and the options of a tor outbound
  could start any program as the user of the engine, on a router root. Such an outbound now stays closed:
  an `executable_path` whose file is not named `tor`; any `extra_args`; in
  `torrc` a `ClientTransportPlugin` or `ServerTransportPlugin` that starts a program (one with the address
  of a running proxy, `socks4` or `socks5`, stays), the options that let others control tor
  (`ControlPort`, `ControlSocket`, `HashedControlPassword`, `CookieAuthentication`), a `Log` to a file, and
  a key or a value that tor would read as more than one option.
- A closed outbound starts nothing and fails each connection at once with the reason; a URL test group has it
  as a member that fails. It warns once at the start, and `sing-box check` prints the same warning and passes.
  The configuration is valid, so whoever has such an outbound from before r35 loses this one and not every
  rule with it. An outbound replaced while the box runs (0314) is closed the same way.
- **Bridges** that need a program of their own (obfs4) worked by `extra_args` and stay closed with it.
- `experimental.tor_unrestricted: true` permits all of it. It is an option of the configuration and not of
  the outbound, and the warning names it. It holds for outbounds replaced while the box runs too.
  `SING_BOX_TOR_UNRESTRICTED=1` in the environment does the same: the init script sets it from
  `tor_unrestricted` of `/etc/config/sing-box`, for podkop 0.7.24, which cannot write the option.
- `tor.Restricted` tells a program that writes configurations what is not permitted before an outbound is made,
  and `Refused` of the outbound tells it afterwards.
- What is not refused: `data_directory` of any name, `HiddenServiceDir` and other options by which tor
  writes files. The patch promises that no other program is started, and no more.

#### 1013 common/tls: the uTLS fingerprint fallback begins with the hello the browser sends, with its X25519MLKEM768 key share
`tls-key-share-first` · since r35 · [patch](../patches/v1.14/1013-common-tls-the-uTLS-fingerprint-fallback-begins-with.patch)
- With the fingerprint fallback on (0414), `chrome`, `firefox`, `edge159` and `random` send the hello of the
  browser itself first, with its X25519MLKEM768 key share, with TLS and REALITY and on every CPU. Up to r34 the
  one without the key share went first, which no browser of today sends. `safari`, a `random` that has drawn
  Safari, and `randomized` keep that order. With the fallback off, and for `edge`, `ios` and `qq`, nothing
  changes.
- The list: the fingerprint as it is; without the key share; `firefox` (not for `firefox` itself). With
  REALITY on a CPU without AES: as it is; without the key share, the session ID sealed with ChaCha20-Poly1305;
  the same sealed with AES-GCM; without the key share, AES-GCM first. There `safari` is without the key share,
  `firefox`, and `firefox` with AES-GCM first. Its full hello, the last one up to r34, is out: in the tests
  every server that takes it takes the last `firefox` as well, and one dial makes four handshakes at most.
- Servers of Xray-core 26.9.8 and newer take the first handshake; with r34 they refused it and took the
  second. Those of up to 25.4.30 whose cover site takes X25519MLKEM768 refuse one more than before, on a CPU
  without AES up to two (containers with released servers, all of which are reached).
- The names of the later hellos in the cache file end in ` after <the first>`. A choice that r33 or r34 kept
  has none, so each server is searched once after the upgrade.
- The full hello of `safari` and `randomized` is not taken from the cache file, whoever kept it: every
  connection would begin with it. With `random` this would come about by itself, since the browser is drawn at
  every start and the file has only the name `random`: what one start kept for the hello of Chrome is the
  name of Safari's in the next. In containers (Xray-core 26.7.28 and 26.11.9) 60 starts with the file of the
  start before never sent it. Without this rule 7 of 31 did, in all of 64 connections each.
- The block detector (0421): the configured name now means that the full hello is in use, the name with
  ` without X25519MLKEM768` that the server or the path did not take it, but for the lists that begin with
  that one. `DetectRefused` is set for these only: `safari`, `randomized`, `edge`, `ios` and `qq`.
- The price: the hello of Chrome has 1.97 kB with the key share and 0.75 kB without, two segments in place
  of one, so each connection sends 1.2 kB more. A connection takes about 15 % more CPU time of the client: 3.1 to
  3.2 ms with r34 and 3.5 to 3.85 ms now (aarch64, a container). On a path that drops every large hello the first
  dial to a server took 1.70 s (container).
- The search moves on when nothing acknowledges the hello. A box that ends TCP itself, such as a relay in front of
  the server, acknowledges it although a filter behind it drops the large ones. There only the limit of the handshake
  tells, 15 s: in a container with such a relay the first answer of a group came after 29 s, once, where r34 had it at
  once; the choice is kept after that.
- Bursts on censored lines. The hellos of Chrome 155, Edge 159 and Firefox 162 passed four Russian lines on
  2026-12-17 (0915). On 2026-12-23 a GL-MT6000 router sent bursts of 64 connections, 16 at a time, with r35 and
  the fallback off, to two servers, each twice: Chrome 155, Firefox 162 and Edge 159, with AES-GCM and with
  ChaCha20-Poly1305 first, froze neither. Safari 26.3 froze the server in 4 of 4 bursts, with the first 16
  connections, and Chrome 133, the control, in 4 of 4. (About one connection in ten to one of the servers was
  lost before it had sent a hello.) With the full hello of `randomized` 0 of 70 connections got through in October.
- Limits: the hellos of `safari` and `randomized` without the key share, which go first, were in no burst
  test on such a line; r34 began with them too. Their full one is still the last candidate with TLS, and with
  REALITY on a CPU with AES: it goes out when a server takes neither of the first two, stays in use while the
  program runs when it gets through, and with TLS it is what a rest of the search uses before any hello has
  worked (all as in r34). With the fallback off, or through a detour, `safari` sends it at once.

#### 1014 naive: insecure_concurrency is 4 at most
`naive-concurrency` · since r35 · [patch](../patches/v1.14/1014-naive-insecure_concurrency-is-4-at-most.patch)
- Each connection of a NaiveProxy outbound is a network stack of its own, and the number comes from a link.
  In containers 12 opened 12 connections for 12 requests, now 4. On an OpenWrt VM with 128 MB of memory
  `insecure_concurrency: 300` and 300 connections took 30 MB and no request was answered; now it is 15 MB
  and 26 of 26 are.
- More than 4, the most the authors of NaiveProxy advise, is lowered to 4 with a warning in the log, and
  `decode-link` writes 4 with a warning beside the link.

#### 1015 naive: the receive windows by the memory the system can still give, and unread downloads let go
`naive-windows` · since r35 · [patch](../patches/v1.14/1015-naive-the-receive-windows-by-the-memory-the-system-c.patch)
- All downloads of a NaiveProxy outbound share one connection, and its server may send a window of each
  before anybody reads. Chromium's windows are 128 MiB for the connection and 64 MiB for a download: on an
  OpenWrt VM with 256 MB of memory two paused downloads took 149 MB, and with a third nothing else got
  through, since the connection stands still once unread downloads hold half of its window.
- The windows now go by the memory available when the outbound is made:

  | Available | Connection | Download |
  |---|---|---|
  | up to 512 MiB | half of it, 8 to 64 MiB | a sixteenth of that, 1 to 4 MiB |
  | 512 MiB to 1 GiB | an eighth, 64 to 128 MiB | 4 to 8 MiB |
  | 1 GiB and more | 128 MiB | 8 MiB |

  `insecure_concurrency` divides the memory; each connection keeps 8 MiB at least. The windows are in the log
  at the start. `stream_receive_window` keeps its meaning (the window of the connection, a download gets half
  of it) and is bounded by half of the memory available. Over QUIC the windows stay Chrome's, 15 and 6 MiB: an
  observer can read them.
- A watch (`unread_streams.go`): when the downloads nobody has read for 30 s can hold half of the window, the
  one unread longest is closed, with a warning in the log; the player asks for the rest again. That is the
  eighth or ninth, with 128 MB of memory the fourth or fifth. 10 s are enough once the connection stands
  still. Over QUIC and with a window set by hand one is closed only then.
- OpenWrt VMs, r34 against r35, requests beside paused downloads: 256 MB of memory, two paused, 149 and 14 MB;
  three paused, 0 of 24 and 24 of 24 answered; 2 GB, seven paused, 143 MB and none, 80 MB and all. With
  128 MB r34 was killed for want of memory in some runs, r35 in none, but ten players leave a request
  waiting 4.3 s in the mean.
- Speed on those VMs, against r34: one download on a line of 50 and 100 ms 5 to 27 % faster with 256 and 512
  MB, 4 % slower with 640 MB at 50 ms, the same with 1 and 2 GB; without delay 13 % slower (512 MB). CPU a GB
  of one download: 5 to 19 % more with 256 and 512 MB.
- Limits: 300 open connections still fill a server that allows 250 on one. Every NaiveProxy outbound has
  windows of its own, chosen as if it were the only one, and nothing bounds their sum: all of the above was
  measured with one server. No MIPS or ARM router was measured.

#### 1016 urltest: a member in use that answers is not left for one with a result of another time
`urltest-old-results` · since r35 · [patch](../patches/v1.14/1016-urltest-a-member-in-use-that-answers-is-not-left-for.patch)
- A test of one member alone (a client of the Clash API, 1018) renews one delay among results that may be
  hours old, and the group left the server in use for one nobody had tested since. A result older than that of
  the member in use by more than an interval and 15 s is no longer set against it. A round of many members
  that takes longer than that counts by its beginning. A member in use that failed has no result and is
  left as before.
- 1016 to 1019 were tested by unit tests in containers, and against r34 in a model of the group with a clock
  of its own; no router. With real programs (containers, x86-64, ten groups on 12 servers, a direct fallback) the
  groups came back after an outage as with r34. With 2 % of a processor core the last of them took 7.1 s, with r34
  6.8 s (medians of 70 outages each, a difference chance can make). With whole processors and four servers that
  stay silent it took 10.0 s with both (80 each); there r35 made 81.5 tests in five minutes and r34 79.1. The
  model has no such difference in that scene, with 1017 or without it (2000 runs each).

#### 1017 urltest: a member that passed a test outside the rounds rests from them no more
`urltest-rest-ends` · since r35 · [patch](../patches/v1.14/1017-urltest-a-member-that-passed-a-test-outside-the-roun.patch)
- A member that stays down is passed over by the rounds for up to 7 intervals (0410, r31). One that has a
  result again, whoever tested it, is back in the next round.
- This is the one thing a group does by itself otherwise than r34 after an outage: r34 counted the rounds of
  the outage as failures of each server, and passed one that another group had found again over for up to 7
  more.
- Its price is tests of servers that work. In the model with five check URLs, r34 and r35, in the seven minutes
  after an outage:

  | After the outage | Tests, r34 | r35 | Runs of each |
  |---|---|---|---|
  | a quarter of the pairs of a server and a check URL get no answer, no fallback | 40.7 | 44.5 | 300 |
  | the same, a direct fallback | 51.8 | 55.4 | 1500 |
  | the same, a block fallback | 56.0 | 58.0 | 1000 |
  | a tenth of the pairs, a direct fallback | 50.5 | 52.2 | 1500 |
  | the servers in use die again within a minute, ten groups | 83.7 | 87.3 | 200 |
  | half of the servers are dead, and a client tests every one within 30 s; no fallback | 28.4 | 34.8 | 300 |

  Without the line of this patch the numbers are those of r34. In the first 30 s the tests are the same (within
  0.5 a run), in walks of two hours 0.1 to 0.2 % more, and in five minutes 1 % fewer when 30 servers of ten
  groups come back at once.
- What connections notice of it: with check URLs that get no answer and a direct fallback, 16.35 connections of a
  run went directly past a server that works, with r34 15.96, and 12.46 against 12.28 with a tenth of the pairs
  (three groups, 1500 runs each). A group that has not found the servers itself tests them all before it
  leaves its fallback; with r34 all of them rested, and the empty round ended at once. In the other scenes the
  connections fared the same.

#### 1018 urltest: one member is tested out of turn, and a group tells whether its rounds run
`urltest-test-member` · since r35 · [patch](../patches/v1.14/1018-urltest-one-member-is-tested-out-of-turn-and-a-group.patch)
- For programs that embed sing-box and for the Clash API (1019), package `protocol/group/urltestgroup`:
  `TestMember` has the group that holds an outbound test it once, with the URLs and limits of the group,
  and write what it finds as a round does; `RoundsRun` tells whether the rounds run or the group rests, and
  `(*URLTest).ExtraRound` asks a group at rest for a round, within a limit of its own; `NoteTest` tells
  the tester of a connection made past it. The signatures are in [EMBEDDING.md](EMBEDDING.md).
- Tests nobody waits for go one at a time in the process, so a page that asks for every dead server does
  not hold up the rounds. A test out of turn makes one lookup of a server's name, not two: after two
  without a reply the DNS client takes its server for silent.
- **A group at rest that is tested during an outage loses its results.** Nothing tested it with r34, so it kept
  them, and the first connection after the return went to its server. With 1018 the member tested loses its
  result, and an extra round takes those of the others. In the model (12 servers, a block fallback; the member in
  use tested once a minute, and extra rounds asked for while nothing has a result, as podkop-exp 0.8.29 does
  while its page is open), runs of 200 with a refused connection; with r34 there was none:

  | The line was away for | First connection within 5 s of the return | after 5 to 60 s | later |
  |---|---|---|---|
  | 3 to 30 s | 4 | 3 | 0 |
  | 30 to 90 s | 123 | 48 | 0 |
  | 90 to 600 s | 142 | 51 | 0 |

  One connection was refused in each, and the next one, 2 s later, got through. With a direct fallback 1 of the
  600 runs with the first connection within 5 s had connections past the servers, without a fallback none
  failed. But a member that passes such a test is not followed by a round of all, as after the search of 0410: the
  group can stay on a slower server until its other members are back in the rounds (another model, no fallback: in
  69 of 200 runs, in 21 of them for all of the three minutes looked at). When the first server of the list was
  dead as well, 1 to 3 connections failed in 66 of 200.
- With `force` a failure counts at once, also in a short outage. A test of each of 12 members in an outage of 3 to
  25 s left the group with nothing, and connections went directly past servers that work in 45 of 100 runs (53
  with ten groups; in 1 and 2 with r34, which dropped the failure of a client's test). For all members the test of
  the group is the right call; in an outage it does what it did in r34.

#### 1019 clash-api: after a failed delay test of a server its group tests it
`clash-api-group-test` · since r35 · [patch](../patches/v1.14/1019-clash-api-after-a-failed-delay-test-of-a-server-its-.patch)
- `GET /proxies/{name}/delay` tests with the URL of the client, which may be blocked where those of the group
  are not. A failure took the result of the server away, and the groups left it, when the group tests
  with one URL (podkop 0.7, plain sing-box); with several URLs it was dropped, so a server that had died
  kept its delay for as long as nothing used the group.
- Now a failed test of a server that has a result and is in a URL test group takes nothing away. In a
  group at rest the group tests the server itself; while the rounds run, they do. A dashboard sees a
  server that died N/A up to about 30 s later (from the limits, not measured). So a client that asks for
  every server while the line is down no longer empties a group with one URL: after the return 4.6 connections
  of a run went directly past a server that works, with r34 6.0, and the group was on a slower server for 22.1 s
  of four minutes, with r34 19.4 (model, a direct fallback, 200 runs each). With three URLs there was no difference.
- The next test of that server keeps 2 s from the client's (`NoteTest`). A client that asks for the same server
  again before they are over, and goes on so, holds that test and with it the round of the group. Asked once a
  second for a URL a living server refuses at once, the group had 2 or 3 rounds in 20 minutes in place of 21, in
  each of 90 runs of the model, and did not go over to a better server that was back; asked each 1.9 s or more it
  had all 21.
- No test follows when no DNS server replied to the lookup of the server's name (`*dialer.UnansweredError`,
  `common/dialer`). The answer of the request itself is the same, and so is the test of a whole group.

#### 1022 common/tls: a dial that began before the fallback rests makes its connection again
`tls-rest-dials` · since r35 · [patch](../patches/v1.14/1022-common-tls-a-dial-that-began-before-the-fallback-res.patch)
- A burst of new connections fills the queue of a slow uplink, and a hello that waits there for more than two
  retransmissions, about 0.9 s, is taken for dropped. The first that is answered after all puts the fallback
  (0414) to rest for 30 s, and a dial that had begun before was then told not to connect again: it failed after
  one connection. r34 has the same lines, but its hello was 0.75 kB and not 2 (1013).
- Such a dial now goes on as one that begins in the rest does: it connects once more, and the dialer once more
  after that.
- Containers, 50 ms there and back, server Xray-core 26.3.27, 60 connections at once in six rounds, failed of 360
  with r34, without 1022 and with it: on an uplink of 256 kbit/s 76, 47 and 0; of 512 kbit/s 0, 94 and 0; of 1
  Mbit/s 0, 23 and 0. Beside an upload on 1 and 5 Mbit/s (20 and 40 at once) none failed in any of them.
- Such a burst is slower than with r34 all the same: on 512 kbit/s the median is 4.0 s and not 1.2, on 256
  kbit/s 9.2 s and not 2.2. Half of that is the size of the full hello (2.4 and 5.0 s with the fallback off), the
  other half are the connections made again into the same queue. On 256 kbit/s with 10 % of the packets from the
  server lost as well, 4 of 360 ran into the limit of 15 s, none with r34; it was 5 (r34) and 1 with the fallback off.

#### 1023 tlsfragment: a connection keeps TCP_NODELAY after its ClientHello was cut
`tls-fragment-nodelay` · since r35 · [patch](../patches/v1.14/1023-tlsfragment-a-connection-keeps-TCP_NODELAY-after-its.patch)
- `fragment` and `record_fragment` (0417) turned TCP_NODELAY off after the hello, for as long as the connection
  lived. Upstream does so too. Go turns it on for every connection, and now it stays on: a small write no longer
  waits for the acknowledgment of the one before it.
- Containers, 50 ms there and back, a small answer over a new connection: 158 ms without a cut; `record_fragment`
  248 ms before, 158 now; `fragment` 302 and 209 ms.

#### 1025 dns: an idle connection over TCP or TLS is used for 10 s at most, as until sing-box 1.14.10
`dns-idle` · since r35 · [patch](../patches/v1.14/1025-dns-an-idle-connection-over-TCP-or-TLS-is-used-for-1.patch)
- sing-box 1.14.11 (e996c9b79) uses a connection to a DNS server over TCP or TLS for as long as the server
  keeps it, when the server names no time with EDNS0 tcp-keepalive. When the path forgets an idle
  connection without a word (a NAT with a short memory, a filter), the next query waits its whole 10 s on it
  and ends with SERVFAIL. The bound of sing-box 1.14.7 to 1.14.10 is back: 10 s after the last answer,
  or the time the server names.
- The real binary in a container (x86-64), DNS over TLS, a query every 15 s, a path that forgets: with 1.14.11
  every second query ended after 10 s without an answer; the same engine on 1.14.10 answered each in 3 to 61 ms.
  r34, in a run of its own (aarch64), needed 46 ms over TLS and 4 ms over TCP after such a silence.
- The price is what it was up to r34: a TLS handshake more for a query after 10 s of silence.

#### 1026 route: the name a FakeIP address was given for is matched beside the sniffed one
`fakeip-asked-name` · since r35 · [patch](../patches/v1.14/1026-route-the-name-a-FakeIP-address-was-given-for-is-mat.patch)
- A client asks for a name, gets a FakeIP address and shows another name in its first bytes: a proxy program
  whose server has a listed name, an HTTP proxy reached by its name, the outer name of ECH. The items `domain`,
  `domain_suffix`, `domain_keyword` and `domain_regex`, also those of a rule-set, try the shown name first and then
  the name the address was given for. Before, a connection whose shown name is in no rule went out by `final`.
- The order of the rules decides: the first rule with either name. So a connection whose asked name is in a
  direct rule goes directly, also when the rule of the shown name, or `final`, is a proxy. An inverted rule is
  not met when either name is in it.
- As before: every other address, a client that shows no other name, a connection with `override_address`, DNS
  rules, `adguard` rule-sets and `preferred_by`.
- The real binary in containers (x86-64), a listed name with FakeIP: with `Host: other.example`, and with the
  listed name and a dot at the end, the connection went out directly before and through the proxy now.
- r36: a name with a dot at the end needs no second try any more. sing-box 1.14.12 takes the dot off for every connection
  (`InboundContext.DomainForMatch`), and the items take the shown name from there. The asked name is compared in the same form,
  in small letters and without a dot.

#### 1027 rule-set: a list that comes without an ETag takes the old ETag away
`rule-set-etag` · since r35 · [patch](../patches/v1.14/1027-rule-set-a-list-that-comes-without-an-ETag-takes-the.patch)
- After an answer (200) without an ETag a remote rule-set held the new content and the ETag of the list before,
  in the cache file too. A server that had that list again answered 304, and the content of the answer without
  an ETag stayed, also after a restart.
- The real binary in containers: a list, another one without an ETag, the first again: the engine still had the
  second after 32 s of updates every 5 s; now it has the first with the next update.
- A cache file in which an earlier release stored such a pair keeps it until the list changes at its source:
  nothing in the file tells it.

#### 1028 route: tproxy and redirect tell their address to the guard against a loop
`route-loop` · since r35 · [patch](../patches/v1.14/1028-route-tproxy-and-redirect-tell-their-address-to-the-.patch)
- The guard of 0408 knew the address of a `direct` inbound only. An outbound whose server is the address of the
  transparent inbound, or a name that resolves to it, made the engine connect to itself round after round until
  no file was left.
- A listener on 0.0.0.0 or `::` sees destinations on every host: the connection is refused only when its
  destination is an address of this host with the inbound's own port. What passes to the same port of another
  host goes on.
- The real binary in containers (x86-64), a server at 127.0.0.1:1602, the address of `tproxy`: one connection
  grew to 13,000 to 21,000 open files and 120 to 136 MB in 2 s; now it is refused once, with one line in the log.
- Not covered: a loop through a proxy outbound (the guard looks at direct dials).

#### 1030 cachefile: a damaged cache file that passes bbolt's check, or one of less than two pages, is replaced at the start
`cachefile-check` · since r35 · [patch](../patches/v1.14/1030-cachefile-a-damaged-cache-file-that-passes-bbolt-s-c.patch)
- A start checks the database and replaces a damaged one. bbolt's check does not look at the position and the
  length of a value, nor into a small bucket (kept as a value inside a page). A file damaged there passed, and
  the first reader died of a fault nothing recovers, or took memory without end, at every start until someone
  deleted the file. bbolt's check itself took all of the memory when the number of the pages of its list of the
  free pages was damaged. `experimental/cachefile/database_check.go` reads the heads of all pages and entries
  before bbolt's check: a page inside the file, an entry inside its page and with a key, only buckets in the
  root, a small bucket that is a single leaf inside its value. bbolt never writes anything else, so a sound file
  always passes.
- The built engines in a container (x86-64), one changed bit in the heads of a file of 700 FakeIP names (240
  files): r34 did not start with 18 of them, at no start; now all start. With one changed bit in the number of
  the pages of the list of the free pages (32 files) r34 took more than 1.5 GB with 8 of them and did not come
  up; now it starts in 0.2 s with 32 MB.
- The cost with 50,000 FakeIP names (a file of 8 MB): 0.15 ms beside the 2.0 ms of bbolt's check (aarch64), 0.5
  ms beside 15 ms (mipsle, under qemu).
- A file of less than two pages, which the first write of a new cache file leaves on a full filesystem, is
  replaced too. Before, every start ran without a cache file from then on, also when there was room again.

#### 1031 srs: the reader of a binary rule-set compares the checksum at its end
`srs-checksum` · since r35 · [patch](../patches/v1.14/1031-srs-the-reader-of-a-binary-rule-set-compares-the-che.patch)
- A binary rule-set (.srs) ends with a checksum, and the reader stopped before it. A file with a changed bit was
  read whenever its rules still made sense, with names missing; a damaged kept copy of a remote rule-set stayed
  in use, over restarts too, for as long as the server answered "not modified". Now the copy is refused with
  "invalid checksum" and the rule-set is downloaded again, whole; until that download succeeds it is empty.
- A local rule-set with a wrong checksum is an error, as any other file that cannot be read: at the start the
  box does not start, at a reload the rules of before stay. (podkop-exp reads such a file itself first and
  leaves it out with a notice.) A remote one that its server gives with a wrong checksum is not taken either.
- What is behind the end of the file, or behind its last rule, is ignored as before. 4,700 rule-sets
  (sing-geosite, sing-geoip, allow-domains, Re-filter and others, versions 1 to 3) and 4,000 of five other
  projects were tried: all are read.
- The checksum is short (Adler-32): of 4,368 files with one changed bit one was still taken. Rule-sets as text
  have no checksum; a damaged kept copy of one is not noticed.

#### 1032 dns: an answer over HTTPS or HTTP/3 is read up to the largest size of a DNS message
`doh-answer-size` · since r35 · [patch](../patches/v1.14/1032-dns-an-answer-over-HTTPS-or-HTTP-3-is-read-up-to-the.patch)
- The transports over HTTPS and HTTP/3 made a buffer of as many bytes as the server's Content-Length said. On a
  32-bit system a length above 2 GB ended the process, on a 64-bit one a length near 2^63 did. An answer without
  a length was read until it ended or the query gave up after 10 s, 270 to 400 MB at 20 MB/s. sing-box 1.14.11
  does the same.
- An answer of more than 65535 bytes, the largest a DNS message can be, is refused now, also when it is that long
  only after it is unpacked. The server stops sending it, and the other queries on an HTTP/2 or HTTP/3 connection
  go on. A refused answer counts as a failure of the server: after two in a row queries to it fail at once until
  it answers (0901).
- Only the server that was asked can send such an answer: it comes inside TLS.
- The built engine in containers (x86-64, arm64, 32-bit ARM, mipsle under qemu), HTTP/2 and HTTP/1.1, nine kinds
  of answer: with the patch it lived through all of them with at most 4 MB more memory.

#### 1033 route: the group that spreads the devices is told the address a connection comes from
`balance-source` · since r36 · [patch](../patches/v1.14/1033-route-the-group-that-spreads-the-devices-is-told-the.patch)
- A URL test in the mode `balance` (0410) gives each source address a member of its own. Since r31 the router asks
  the group for the member when it routes a connection (0212), and the context it asked with had no address in it: the
  inbounds hand over none, and the connection manager adds it only for the dial. The group took all devices for one and
  gave them all one member, for TCP and UDP, through `tproxy`, `redirect`, `mixed` and `direct`. That member followed from
  the names alone and need not be the fastest, `/proxies` counted one device, and when it failed the whole house moved at
  once. r24 to r30 were right.
- Both calls, for TCP and for UDP, now hand over the metadata of the connection.
- Tests: a router asks a group that reads the address where the balance reads it; a whole box with a `mixed` inbound and
  twelve devices, over TCP and UDP. Both fail without the change, and with only one of the two calls changed. The tests
  of before handed the address in themselves.
- The built engine in containers (aarch64), 24 devices with an IPv4 and an IPv6 address each, 4 connections in each of
  eight ways (`tproxy` and `mixed`, TCP and UDP, both families): with r35 all of the 768 went to one of three servers,
  with r36 each went to the server its address falls on. A server that refused moved the 7 devices it had and no other;
  with r35 all 24 moved.
- What a device is stays as it was: a source address. A device with several IPv6 addresses counts as several and can use
  several members. A device keeps its member while it has a connection or a UDP flow open and for `balance_idle` after, so
  one that is never silent stays on the member it moved to when its own had failed.
- With several members in use the balance makes more download tests than r35 when devices drop their connections with a
  reset after small answers: in containers, 24 devices that fetched 10 KB every 10 s and dropped the connection so, for
  240 s, 101 tests against 3.

#### 1034 urltest: the balance spreads the devices evenly over servers whose names differ at the end
`balance-spread` · since r36 · [patch](../patches/v1.14/1034-urltest-the-balance-spreads-the-devices-evenly-over-.patch)
- The member of a device is the one whose tag has the highest score with its address (rendezvous hashing, FNV-1a 64 over
  both). FNV-1a multiplies once after the last byte, so tags that differ in their last character only have sums close to
  each other, and the scores of a device went together: of the 253 addresses of 192.168.1.0/24 NL-1, NL-2 and NL-3
  got 126, 64 and 63, and of DE-01 to DE-16 seven got none. When NL-2 went, all of its devices went to NL-3.
- The sum now goes through the finalizer of SplitMix64: 86, 88 and 79. Over 256 networks of 192.168.0.0/16 and ten sets
  of tags the counts are those of a fair draw (chi-square), as with SHA-256. Two members were split exactly in half by
  accident; a fair draw gives the larger one 133 of 253 on average.
- The formula decides which member a device has, so another one moves devices, once. This one came with 1033, when they
  move anyway. The test holds the members of thirteen addresses, computed outside of Go.

#### 1035 urltest: the UDP of a device in a balance goes past a server whose UDP does not get through
`balance-udp-down` · since r36 · [patch](../patches/v1.14/1035-urltest-the-UDP-of-a-device-in-a-balance-goes-past-a.patch)
- With `udp_test` (0905) the balance leaves a member whose UDP does not get through out for UDP, but a device in use
  keeps its member and kept it for UDP too: its silent flows were closed, and its next datagram went by the same member
  again. With r31 to r35 this showed when the one member all devices had was such a server; with 1033 alone each such
  server of the balance would have taken the UDP of its share of the house.
- A new UDP connection of such a device goes by another member of the balance, the same one each time while the members
  stay, as it does when its member carries no UDP at all. Its TCP stays, and its UDP is back once a test has passed. When
  no member's UDP gets through, UDP goes with TCP as before.
- The built engine in containers (aarch64), 24 devices, the UDP of one of three servers cut: r35, whose one server was
  another, lost no request; with 1033 and 1034 alone 8 devices had no UDP for the 120 s of the run; with 1035 they had it
  again after 11 to 26 s (seven runs), up to 15 s of it the test.
- A UDP connection that has had an answer is not watched any more (0905): one that is cut later stays with its member until a
  new UDP connection through that member gets no answer and starts the test. In the containers none of 8 and none of 7 such
  connections had an answer again within 200 s, and all of them had one 20 s after a device began to open new ones. With r35,
  whose one member was cut, all 24 stayed without an answer, also after that.

#### 1039 go.mod: the copies of uTLS, sing-vmess, quic-go and sing-quic for r36
`gomod` · since r36 · [patch](../patches/v1.14/1039-go.mod-the-copies-of-uTLS-sing-vmess-quic-go-and-sin.patch)
- The `replace` lines of 0002 with new versions, in `go.mod` and `test/go.mod`. sing-quic stands on bde8d2c8158b, the version
  sing-box 1.14.12 takes; the versions of the other originals did not change. It comes before the
  patches that need what is new in them. What the copies bring without a patch of their own here:
- uTLS `v1.9.0-alpha.1-pdk.3`: a connection takes the buffer for TLS records for the moment of a read and waits without
  one (Linux, with a socket below); before, it kept 18 KiB for its whole life after its first data. A TLS 1.2 server that
  asks for a new handshake is refused (1042). A read of all the records that are there (1040), a close without an alert
  (1044).
- sing-vmess `v0.2.9-pdk.6`, for Vision: two faults are gone, each of which broke one in 256 of the connections that it could
  meet: those in which a server had cut a record of the inner connection in two, and those in which one write was so large
  (8171 bytes) that it made several padded blocks; a site showed the latter as "bad record MAC". The padding of an upload ends
  at the end of a record of the inner connection, as with Xray 26.12.22, so what follows it looks like a row of TLS records on
  the wire again. A connection that waits holds no buffer, also before the first answer of the server.
- quic-go `v0.61.0-sing-box-mod.16-pdk.4`: the work of a client connection on fewer goroutines (`Config.IOMode`, 1051 to
  1053) and the counts of what was thrown away on this side (1049). Only a connection that names a mode takes the new
  ways. In every mode a stream that was reset while a write waited no longer stays in its connection. The window of a
  download that the processor limits (1051) does not become narrow because small answers wait in the socket for a processor
  that is busy with other work: the connection is behind only when no read found the socket empty meanwhile.
- sing-quic `v0.7.2-pdk.7`: the clients of Hysteria2 with a mode, port hopping, Salamander and Gecko included, and three
  corrections of BBR. The corrections hold for all that sends with this BBR: Hysteria2 without a set speed, in every mode,
  as a client and as a server, and TUIC with `bbr`. Uploads in pieces that do not fill the line no longer make BBR forget how
  fast the line is; before, a single loss could then make a row of small uploads slow for seconds. The pause of 200 ms
  every ten seconds, in which BBR looks at the path, is left out when it has just seen the path. An upload keeps less of a queue
  in front of the line: on an emulated line of 100 Mbit/s with 30 ms half of the answers to a small question beside an
  upload came after 33 ms with this and after 52 without it (r35: 41); on a Filogic 820 router with its port at 100
  Mbit/s after 61 ms (r35: 97). Both with `io_mode` `one`. Of upstream's repair of BBR in 1.14.12 the copy has the product of
  a speed and a time that no longer overflows. It keeps bursts of 2 ms where upstream now allows 4: its own pacer already makes
  up for a turn that was busy with received packets, by up to 16 ms, and that was measured on three routers.
  What is worse than in r35, in a model of the line: if the line becomes four times slower right after a row of small uploads,
  an upload loses 38 % in the next two seconds, with r35 10 %.

#### 1040 badtls: a read takes all the records that are there
`tls-drain` · since r36 · [patch](../patches/v1.14/1040-badtls-a-read-takes-all-the-records-that-are-there.patch)
- A read of the copy loop took one TLS record, and a server sends records of 8 or 16 KiB, so each became a write of its
  own to the client: a walk through the network stack of the router and a turn of the loop. Now a read also takes the
  data of the complete records that already wait behind the first, as far as they fit into its buffer. A call that has
  data never reads the socket, so nothing waits longer than before. From 512 KiB of a download on, uTLS reads 128 KiB
  ahead and gives that buffer back when the connection waits (sixteen such buffers at most).
- It holds for uTLS, REALITY included. Go's own TLS has no such call: a read takes one record there, as before.
- Vision has to stop at the last padded record, because raw records follow it: sing-vmess holds the connection
  (`SetReadHold`) while the blocks are padded.
- An MT7621 router, 25 December 2026, with an early form of this patch and of the buffers in uTLS: one REALITY download
  took 116 s of the processor a GB in place of 147 and ran at 12.7 in place of 9.8 MB/s (medians of four passes). A small
  question beside it was answered as soon as before.
- Tests: records of all lengths, cut at each border, without data, with key updates and alerts among them, damaged ones
  behind sound ones; Vision with every byte around its switch once the last one of a read; random streams of all that a
  server may send, cut anywhere.

#### 1041 v2raywebsocket: a wait for the next frame holds no buffer
`ws-read-waiter` · since r36 · [patch](../patches/v1.14/1041-v2raywebsocket-a-wait-for-the-next-frame-holds-no-bu.patch)
- The copy loop took its buffer of up to 64 KiB before each read of a WebSocket connection, so a quiet connection held
  one until its next data came. Behind a CDN, where a phone keeps some tens of them open, that is a megabyte or two. Now
  the connection reads the headers up to the next frame with data and takes the buffer then; one with early data waits
  for its upgrade in the same way.
- 1054 puts a reader of its own in the place of the one used here; the wait without a buffer stays.

#### 1042 tls: a TLS 1.2 server that asks for a new handshake does not end the process
`utls-no-renegotiation` · since r36 · [patch](../patches/v1.14/1042-tls-a-TLS-1.2-server-that-asks-for-a-new-handshake-d.patch)
- The hellos of the browsers in uTLS allowed a new handshake. Since r9 a server that sent a HelloRequest after a TLS 1.2
  handshake made the engine panic, and with it the whole process ended, through the copy loop as well as through the
  transports, the group tests and DNS over TLS and HTTPS. Only who holds the keys of the connection can send it: the
  proxy server, or whoever ends TLS in front of it. REALITY is TLS 1.3 only and has no such request; Go's own TLS and the
  fingerprint `android` refused it before.
- The client answers `no_renegotiation` now and the connection ends with an error. The cure is in the uTLS copy
  (`v1.9.0-alpha.1-pdk.3`, 1039), so a program that embeds the engine needs that version in its own `go.mod`; the patch has
  the test, a HelloRequest to every fingerprint.

#### 1043 xhttp: what is written during the pause after an upload request leaves in the next one
`xhttp-post-pause` · since r36 · [patch](../patches/v1.14/1043-xhttp-what-is-written-during-the-pause-after-an-uplo.patch)
- In mode `packet-up` the uploader took what was pending and then waited out `sc_min_posts_interval_ms` (30 ms) with it in
  hand, as Xray does. What the device wrote during that pause left one request and one more pause later: a third small
  write in a row waited twice. Now the pause comes first and the request carries all that was written until it leaves.
  Two writes in a row are as before.
- The least time between two requests, the size of a request and the number of them in flight did not change.

#### 1044 tls: full records and the end of a connection as the browser of the hello has them
`utls-records` · since r36 · [patch](../patches/v1.14/1044-tls-full-records-and-the-end-of-a-connection-as-the-.patch)
- Two traits of Go's TLS were left behind a browser's hello, and both can be seen without a key. The first 128 KiB of an
  upload went out in records that grow by the size of a packet (1203, 2389, 3575 bytes and on), where every browser begins
  with full ones; now every uTLS client does. And a connection ended with an alert (close_notify), a record of 19 bytes
  before the FIN, which Chrome and the browsers made from it never send; behind a hello of that family it is not
  sent any more.
- Firefox does send the alert, so its hello keeps it, and so do `safari`, which was not recorded, and `randomized`.
- Recorded on 24 December 2026 from Chrome 159, Edge 159 and Firefox 162.0.1.

#### 1045 tls: the half close behind a hello of the Chrome family is a FIN, not an alert
`utls-half-close` · since r36 · [patch](../patches/v1.14/1045-tls-the-half-close-behind-a-hello-of-the-Chrome-fami.patch)
- When the client's side of a connection ends first, the engine half closes the connection to the server, and TLS says
  that with the same alert. Over plain TLS (VLESS, Trojan) it still ended every connection that its client closed.
  Behind the hellos of the Chrome family the FIN of the TCP connection says it now. Servers written in Go take a FIN
  between two records for the end, as they do the alert, so a download goes on after the half close as before.
- Firefox, Safari and a connection through a `detour` keep the alert. With REALITY nothing changes, its half close is a
  close.
- What it costs: a front that passes TLS on by its server name and ends both directions when one of them ends, as nginx
  does by default (`ssl_preread` with `proxy_half_close off`), took the alert for data and takes the FIN for the end. A
  client that ends its side before its download is complete loses the rest behind such a front.
- And a second thing: an application that half closes over plain TLS and then gets nothing for more than 60 s can lose the
  answer at the router's own firewall, because behind a FIN Linux forgets a connection after 60 s without a packet
  (`nf_conntrack_tcp_timeout_close_wait`). With the alert, as in r35 and with `firefox`, it does not.

#### 1046 listener: the room for a batch of packets grows with what comes
`listener-batch-room` · since r36 · [patch](../patches/v1.14/1046-listener-the-room-for-a-batch-of-packets-grows-with-.patch)
- A UDP listener that takes packets in batches (the `direct` inbound, for example the one for DNS) held 16 KiB for each
  of the 64 packets a read may bring, all the time: 1 MiB on a router that gets one packet at a time. It begins with room
  for 4 now, doubles it when a read fills it, up to 64 as before, and halves it after 64 reads in a row that a quarter of it
  would have held. What does not fit waits in the socket for the next read.

#### 1047 run: a reload does not end the program
`run-reload` · since r36 · [patch](../patches/v1.14/1047-run-a-reload-does-not-end-the-program.patch)
- On SIGHUP `sing-box run` checks the new configuration, closes the running instance and starts the new one. What the
  check does not see and the start finds, a rule that names a rule-set that does not exist or a port in use, ended the
  program with the old instance gone. Now the old configuration is started again and the log says why.
- A second SIGHUP while an instance starts ended the program too ("start service: context canceled"); now the
  configuration is read again. Of the signals sent during the start of a small configuration 5 % came in its last moment
  and left an instance that listened and failed every connection; such a start is given up and made again.
- A first start that fails, an old configuration that does not start any more and a stop are as before.

#### 1048 listener, dialer: a receive buffer for UDP that holds a burst
`udp-receive-buffer` · since r36 · [patch](../patches/v1.14/1048-listener-dialer-a-receive-buffer-for-UDP-that-holds-.patch)
- The UDP sockets of `tproxy` and those that outbounds receive with had the kernel's default, 212,992 bytes. The kernel
  charges a packet with all the memory it takes: on an OpenWrt VM the default held 39 datagrams of 1200 bytes. A
  burst of 64 lost 40 % of them, an even stream of 10,000 a second (96 Mbit/s) 0.2 to 9 %. The listener is one socket for
  all devices, so one that sends fast took the small packets of the others with it, half of them and more.
- They get 2 MiB now, with `SO_RCVBUFFORCE`, which passes over `net.core.rmem_max`; without CAP_NET_ADMIN as much as that
  limit allows. It held a burst of 460. It is a limit, not memory set aside, and a socket that has more keeps it.

#### 1049 clash api: what the QUIC connection of an outbound counted
`quic-drop-counters` · since r36 · [patch](../patches/v1.14/1049-clash-api-what-the-QUIC-connection-of-an-outbound-co.patch)
- `/proxies` shows `quic` for an outbound over QUIC (hysteria2, tuic) that has a connection: `connection` (a number that
  changes with each new one), `received` and `missing`, the server's packets that came and those that did not, `rtt` in
  ms, and `dropped` and `datagramsDropped`, what came and was thrown away on this side because the program was
  behind. quic-go dropped these without a trace, so a slow router looked like a lossy path.
- With `io_mode` `loop` or `one` (1051) the connection reads its socket itself and has no queue for packets: there only
  datagrams, the UDP of the devices, can be dropped, and packets wait in the socket.
- The counts are read when a client asks for them; nothing runs in between.

#### 1050 urltest: what the QUIC connection threw away itself is not the loss of the server
`urltest-quic-drops` · since r36 · [patch](../patches/v1.14/1050-urltest-what-the-QUIC-connection-threw-away-itself-i.patch)
- The loss test of a member over QUIC (0603) takes the packet numbers that did not come for lost on the path. Packets
  that came and found the connection's queue full were among them: on an OpenWrt VM with one processor a Hysteria2 download
  lost 3.5 to 6.5 % of the server's packets there and none on the path, so a test beside a download counted a good server as
  a lossy one. They count as come now.

#### 1051 hysteria2: io_mode, how many goroutines the data of a connection passes
`hysteria2-io-mode` · since r36 · [patch](../patches/v1.14/1051-hysteria2-io_mode-how-many-goroutines-the-data-of-a-.patch)
- A connection of the outbound had a goroutine for each step: one reads the UDP socket, one is the connection, one writes
  the UDP socket, and two copy each stream. Each hand-over can wake a thread, which on a MIPS router with four hardware
  threads costs more than the work. `io_mode` chooses how far these steps are put together: `batch` hands over many
  packets at a time, `loop` lets the goroutine of the connection read and write the UDP socket itself, and `one` lets it
  move the data between the UDP socket and the client's TCP socket too (1052, 1053). Empty or `off` is as before.
- The data of a stream is the same in every mode, the moment a packet leaves is not. Above `off` the timer of the pacer
  waits for two packets that are at most 2.5 ms apart, and a stream that begins to send takes turns with those that have
  been sending. In `loop` and `one` what acknowledgements give room for is gathered for up to 2 ms; a second goroutine
  seals and sends while one cannot keep up with an upload, as long as that is faster; and if the processor is the limit
  of a download, the server is asked for no more than can be handled, so that a small answer does not wait behind it in
  the socket.
- With `one` against r35 on three routers (30 December 2026): an MT7621 downloads at 8.2 in place of 3.9 MB/s, a Filogic 830
  takes 13 in place of 27 ms of the processor a MB; on a Filogic 820 with a line of 100 Mbit/s half of the small questions beside
  four uploads and four downloads at once are answered after 100 in place of 86 ms. All the figures, the worse ones too, are in
  [BENCHMARKS.md](BENCHMARKS.md#r36-against-r35-on-three-routers-december-2026).
- Linux only. A realm, `obfs` with a `max_packet_size` above 1452 and a server reached through another outbound (`detour`)
  keep the way of `off`. An unknown word is an error. A link does not set it (0307): it is about this device, not
  about the server. The TUIC outbound and DNS over QUIC do not have it.

#### 1052 route: a download over a stream that writes to the client itself
`relay-download` · since r36 · [patch](../patches/v1.14/1052-route-a-download-over-a-stream-that-writes-to-the-cl.patch)
- The copy of a connection gives a QUIC stream of a Hysteria2 outbound with `io_mode` `one` the socket of the client, once
  the first data went the usual way, and sleeps while the socket takes everything. The counters of the Clash API and of
  the group are called as the copy would call them.
- A client that is not a plain socket (TLS, Vision) and a stream of any other mode or protocol keep the usual copy. 1056
  gives an XHTTP download over HTTP/2 the same way.

#### 1053 route: an upload over a stream that reads the socket of the client itself
`relay-upload` · since r36 · [patch](../patches/v1.14/1053-route-an-upload-over-a-stream-that-reads-the-socket-.patch)
- The other direction of 1052: the goroutine of the QUIC connection reads the socket of the client while it has room to
  send. The copy waits for the socket without a buffer and sleeps meanwhile. What a sniffer has read before goes
  first, with an ordinary write.

#### 1054 websocket: all the frames that are at hand go to the client in one write
`websocket-frames` · since r36 · [patch](../patches/v1.14/1054-websocket-all-the-frames-that-are-at-hand-go-to-the-.patch)
- Servers send WebSocket messages of 4 KiB, the size of a buffer of Xray and sing-box, and each went to the client with a
  write of its own, 244 for a MB. A small parser takes the frames apart now, so one read takes all that TLS has at hand (1040)
  and one write hands it on: 57 for a MB. It waits for nothing but the first byte. Control frames are answered in
  their place; fragmented messages, masks, early data and the close codes are as they were, compared with the reader of
  the library for 3000 random streams.
- An ARM64 machine: one download takes 5.7 ms of the processor a MB in place of 7.4 without this patch, eight at once
  4.2 in place of 7.3 (r35: 8.3 and 8.3).

#### 1055 xhttp: an upload over HTTP/2 gives each of its frames one record, one write and one hand-over
`xhttp-upload-frames` · since r36 · [patch](../patches/v1.14/1055-xhttp-an-upload-over-HTTP-2-gives-each-of-its-frames.patch)
- The HTTP/2 client puts a header of 9 bytes before each 16 KiB of a request body, more than a TLS record takes, so every
  frame of an upload left in two records and two writes. The body gives it 9 bytes less now. A streamed upload
  (`stream-one`, `stream-up`) wakes its writer once for each write, no longer for each frame.
- 78 writes to the server for a MB in place of 122 over `stream-one`. An ARM64 machine: 6.2 ms of the processor a MB
  in place of 6.8 over REALITY.

#### 1056 xhttp: the data of a download over HTTP/2 does not pass the HTTP/2 client
`xhttp-download-frames` · since r36 · [patch](../patches/v1.14/1056-xhttp-the-data-of-a-download-over-HTTP-2-does-not-pa.patch)
- The HTTP/2 client of golang.org/x/net copies the data of each DATA frame twice, wakes the goroutine that reads the body
  for it, and tells the server of every 4 KiB that were read, with a frame, a record and a write each. The connection below
  the client is the engine's own and follows the frames of both directions now: it takes the data of a session out
  and writes it to the socket of the client where the copy allows it (1052). What the socket does not take waits in a queue
  that the window of the stream bounds, so a device that does not read stops its own stream only. The client keeps
  everything else, and the server hears of what was read when it is a sixteenth of the window.
- An ARM64 machine: 7.0 ms of the processor for 10^6 bytes in place of 9.5 (plain REALITY 4.5), with eight at once 4.7 in
  place of 5.5.
- When the connection below cannot wait for data without a buffer, the data goes through the client as before.
- **What is worse:** an upload that begins right behind a full download gets going later than with r35 when the server is far away: by
  0.7 s (0.25 to 1.11, 40 pairs, 55 to 90 ms there and back, a line of 100 Mbit/s, an ARM64 server as the client). After a pause of one
  second it gets going 0.7 s sooner (0.41 to 0.91, 20 pairs). At 20 and 40 ms no difference was shown. To tell the server more often is no
  cure: with a frame for each read, as in r35, an upload after a pause is 0.5 to 0.8 s later than now, with one for each 64 KiB it is
  later in both cases.

#### 1057 xhttp: the data of a packet-up request is gathered in pieces
`xhttp-upload-pieces` · since r36 · [patch](../patches/v1.14/1057-xhttp-the-data-of-a-packet-up-request-is-gathered-in.patch)
- A `packet-up` session gathers its writes until the next request leaves, up to a megabyte. They went into one slice that
  grew a quarter at a time, so on a busy upload every byte was copied several times. The data stays in pieces now, and
  the request reads them one after the other.
- An ARM64 machine: one upload takes 6.2 ms of the processor a MB in place of 9.4, eight at once 5.2 in place of 6.1.

#### 1058 route, badtls: a copy ends its turn in the network when Go has one slot
`copy-turn` · since r36 · [patch](../patches/v1.14/1058-route-badtls-a-copy-ends-its-turn-in-the-network-whe.patch)
- On a device with one processor Go's scheduler asks the network for readable sockets only when no goroutine can run. A
  copy that finds data at every read never waits, so a small question on another connection stood still until the
  runtime's watchdog looked, 10 ms after the last time, and its answer waited in the same way. The more a read takes
  (1040), the longer such a turn is.
- Now the copy itself waits in the network, once in a millisecond at the most, for an eventfd that is readable already
  (`common/copyturn`). With two processors or more nothing is added.
- Beside a goroutine that computes, for example one that reads a large rule-set, such a wait would cost the copy 10 to 20 ms
  each time and help nobody. So the copies stop asking when they have found one twice within 200 ms: for 200 ms, then for twice as
  long each time, up to one second, while somebody still computes behind the pause. Copies whose own turns are long, 2 ms and more
  as on a 24Kc, go on asking all the same while they get a fifth of the processor or more: an ask costs them little, and without it
  the answers wait for the turns of all copies.
- An emulated MIPS 24Kc with one processor, half and nine of ten answers to a small question beside a transfer at full
  speed, r35 against r36, in ms: one REALITY download 3.4 / 11.8 against 3.0 / 4.2, four downloads 17.9 / 47.4 against 9.3 /
  13.6, one upload 17.8 / 28.7 against 13.9 / 15.9, four uploads 104.2 / 124.6 against 43.8 / 57.3. Without this patch the rest of r36
  would have been far behind r35 there (four downloads 104.8 / 154.2). One WebSocket download is the exception: half of
  the answers beside it come after 4.2 ms, with r35 after 3.5, nine of ten sooner than with r35. These figures are from before the
  pause.
- A second emulated 24Kc (qemu-user, 10 ms to the server and back), with a pause that came more readily than now, r35 against r36 in
  the same way: one REALITY download 22 / 32 against 14 / 17, four downloads 74 / 96 against 18 / 22, one upload 23 / 35 against
  18 / 21, four uploads 92 / 126 against 50 / 74.
- So the answers stay early on such a processor while others compute in short pieces: when new connections are opened without a
  pause beside four REALITY uploads (somebody opens pages meanwhile), half of them come after 84 ms, with r35 after 124, and
  the uploads run at 3.4 MB/s, with r35 at 3.2.
- Beside four uploads and another program that takes 30 % of the processor half of the answers come after 64 ms, with r35 after 102, and
  beside four uploads on a processor about half as fast after 104, with r35 after 135 (one round each).
- **What is worse than with r35:** beside four REALITY downloads and new connections without a pause half of the answers come after
  207 ms, with r35 after 122 (one round); the downloads run at 6.4 MB/s, with r35 at 2.4. Beside one download or one upload and such
  connections it is 88 and 93 ms, with r35 84 and 87 (two rounds), at 3.3 and 3.4 MB/s, with r35 at 0.9 and 1.4.
- Transfers beside a goroutine that reads a rule-set of 600,000 domains again and again, a quarter of an ARM64 processor, 28 ms to the
  server and back, r35 against r36, in MB/s: one REALITY download 38 against 59, four 54 against 60, a WebSocket download 24 against 58,
  an XHTTP download 40 against 53, four REALITY uploads 59 against 60. **One REALITY upload is worse there than with r35:** 2 to 8 %
  slower, with 5 to 7 % more processor time a MB, for as long as the rule-set is being read. Hysteria2 without `io_mode` is 4 to 7 %
  slower there than with r35, without this patch too, and half of the answers beside such a download come after 94 to 122 ms, with
  r35 after 79 to 81 (two rounds). With `one` and a kernel socket on the other side a transfer never asks the network in this way.
- What the turns cost: on the second emulated 24Kc one REALITY download runs at 7.5 MB/s, without this patch at 9.6, with r35 at 4.7.
  With one slowed ARM64 processor a REALITY download is 2 to 8 % slower than without this patch (still about twice as fast as
  with r35) and an XHTTP upload 6 %, REALITY uploads are 3 to 17 % faster. On one slowed x86
  processor, with an earlier form of this patch, half of the answers beside one REALITY upload came about 2 ms later than with r35
  (×1.22, in four of four rounds) and nine of ten sooner; at the full speed of that processor they were not later. On one
  fast x86-64 processor with a line of 100 Mbit/s a REALITY upload takes 14 % more processor time a MB than with r35, at the same
  speed, and without this patch as much as with r35 (12 rounds). No router with one processor has run it.

#### 1059 route: an upload that the peer stopped does not end the download
`stopped-upload` · since r36 · [patch](../patches/v1.14/1059-route-an-upload-that-the-peer-stopped-does-not-end-t.patch)
- A server that refuses an upload early (HTTP 413 and the like) answers while the client is still sending. Over Hysteria2, TUIC,
  Hysteria and VLESS over QUIC the far end then stops the sending half of the stream (STOP_SENDING), often in the same packets that
  bring the answer. The copy of the upload ended with that error, and an error of one direction closes both: the answer was lost
  whenever the upload heard of the stop first.
- Now the download goes on until its own end when the peer has stopped the upload, and only then. A reset, the end of the QUIC
  connection and a client that ends its side close both as before, and connections over TCP are not concerned. The stream is
  asked and not the error of the copy, because a copy whose first write fails reports none.
- With `io_mode` `one` the copy of quic-go (1039) also hands an answer that comes together with the stop on before it wakes the
  writer of the upload. By itself that was not enough: 10 to 31 % of the answers were still lost then (r35: 5 to 41 %).
- What the client still sends is read and dropped. Else the closing would be a reset, which can destroy the answer on its way.
  This lasts as long as the download and then until the client was silent for 5 to 10 s, 30 s at the most (the limits of nginx).
  The Clash API lists the connection until then and does not count what is dropped; `DELETE` ends it at once.
- Where the download ended without one byte there is no answer to protect, and a client that only writes (`tar | nc`) has to hear that
  nobody takes its data: the connection is closed at once then, as with r35, whichever of the two ends comes first. What an outbound
  has read together with the answer of its server (an HTTP proxy) counts as an answer, what the inbound itself writes (SOCKS,
  CONNECT) does not. `nc` with 60 MB to a server that resets or ends without one gets an error every time (140 of 140, r35 70 of
  70). A client that is done before the reset comes can still miss it: an upload of 2 MB, of which such a server takes one, looked
  successful in 128 of 400 cases with r35, with r36 in 3 of 400 (`one`) and 61 of 400 (without `io_mode`); on a line that loses 1 % of
  the packets each way in 71 of 200, 3 of 200 and 33 of 200.
- Answers lost over Hysteria2 in containers (x86-64 and ARM64, 100 Mbit/s, 20 ms there and back, uploads of 2 MB, answers of 5, 1,000,
  3,000 and 10,000 bytes, 480 asks for each size and machine): a server that reads on after its answer: r35 900 of 3,840, r36 none of
  7,680, half of them with `io_mode` `one`. A server that closes at once behind its answer: r35 5 to 36 % (from size to size), r36 0.4
  to 12 %; in all 120 such losses that were followed the proxy server itself had read nothing from that server. An answer of 100,000
  bytes is always cut there, with r35 and with r36. Of 120 asks each over TUIC, Hysteria and VLESS over QUIC 21, 45 and 39 were lost
  without this patch and none with it.
- **What is worse:** where the server has answered, a client that only writes and never reads the answer hears up to 30 s after its end
  that nobody takes its data, and not at all if it has sent everything by then. With r35 it got an error at once. And where a server
  has not answered but its end comes a millisecond or more behind the stop, as a lost packet can make it, a client that has sent
  everything gets a clean end, where r35 by its code gave an error. The servers of Hysteria and of sing-box send both together.
- Not cured: an answer when the very first write of a TUIC connection fails, and XHTTP over HTTP/3 and NaiveProxy, whose
  libraries do not tell a stop from other errors.
- Tests with real streams, `io_mode` off, `one`, `batch` and `loop`: answers from 5 bytes to 3 MB, a client that reads last, the
  stop in the first data and behind the end of the answer, six ways to end such a connection, no goroutine left; without an answer the
  stop and the end of the download in any order. An ordinary upload costs the same with the patch and without it (one program with a
  switch, 12 rounds; measured before the close without an answer, which adds one comparison at the end of a download).

## 1.12.25 — 2 patches

The first two patches of the original series, without trailers; on 1.14 both are in 0401.

#### 0001 reality: keep X25519MLKEM768 key share, announce client version 26.3.27 (1.12.x backport)
since r1 · [patch](../patches/v1.12/0001-reality-keep-X25519MLKEM768-key-share-announce-clien.patch)
- REALITY keeps X25519MLKEM768 in the groups and key shares (servers since Xray-core v26.9.8
  reject a ClientHello without it) and announces 26.3.27 instead of 1.8.1; the key is the plain
  X25519 share or the X25519 part of the hybrid one.

#### 0002 utls: firefox -> Firefox 148, safari -> Safari 26.3 (as Xray-core)
since r1 · [patch](../patches/v1.12/0002-utls-firefox-Firefox-148-safari-Safari-26.3-as-Xray-.patch)
- `firefox` and `safari` are Xray-core's specs (refraction-networking/utls@aa6edf4); Firefox
  reuses the hybrid X25519 key for the classical share. `random` picks chrome, firefox or safari.
- The 1.12 line keeps these; on 1.14 `firefox` is Firefox 162 since r34 (0915).

## Features → patches

| Feature | Patches | Summary |
|---|---|---|
| `build-slim` | 0001 | `podkop_slim` and `podkop_full` sets of protocols |
| `gomod` | 0002, 1039 | the copies of sing-vmess, quic-go, sing-quic, uTLS, cronet-go (r35) and x/crypto; all but cronet-go in new versions (r36) |
| `backport-certificate-sha256` | 0102 | `certificate_sha256` and `client_certificate_sha256` of sing-box 1.15 |
| `dns-udp` | 0201, 0301 | a UDP socket per DNS query, resent at 1 s and 3 s |
| `dns-nat` | 0202, 0302 | DNS of NAT sessions answered by a handler |
| `listener-udp` | 0203 | UDP output queue of 1024 packets |
| `dns-log` | 0204, 0304 | a failed DNS exchange logged once per server |
| `box-memory` | 0205, 0305 | Go memory limit from the memory the system can give; `Box.StartWithoutClose` |
| `xhttp` | 0206, 0306 | the XHTTP transport client; its receive window by the memory available |
| `version` | 0207 | the `Features:` line of `sing-box version` |
| `decode-link` | 0307, 1009 | `sing-box tools decode-link`; XUDP for a VMess link that names no packet encoding (r35) |
| `ruletext` | 0208, 0309 | rule-set format `text` |
| `dns-ipv6` | 0209, 0310 | `dns.ipv6_if_no_ipv4` |
| `hysteria-utls` | 0210 | uTLS fingerprint dropped on QUIC protocols |
| `cachefile-files` | 0211, 0312 | remote rule-sets in files beside the cache file |
| `route-chain` | 0212 | a chain dialed through its URL test; `block` refusals at debug |
| `hot-swap` | 0213, 0314 | `Box.UpdateOutbounds` |
| `dns-group` | 0214, 0316 | DNS server types `group` and `provider` |
| `probesock` | 0215, 0317 | packet capture of loss probe connections |
| `utls-reality` | 0401 | REALITY and uTLS hellos as Xray and the browsers |
| `rule-set` | 0402 | start, download and update of remote rule-sets |
| `dns-transport` | 0403 | TCP/TLS pipelining cap, DoH under loss |
| `dns-provider` | 0404 | the provider's DNS as a fallback |
| `fakeip` | 0405 | FakeIP table in memory, saved in the background |
| `fakeip-route` | 0406 | the sniffed domain for a FakeIP address without a record |
| `sniff` | 0407 | bounded, panic-safe sniffers |
| `route-loop` | 0408, 1028 | no `direct` loop back to the inbound, tproxy and redirect among them |
| `transport` | 0409 | dial and close of v2ray transports |
| `urltest` | 0410 | the urltest group of the fork |
| `log` | 0411 | log formatting only for readers |
| `clashapi` | 0412 | Clash API listen, UI update, connection records |
| `tlsspoof` | 0413 | `tls.spoof` along the connection's route, with REALITY |
| `tls-fp-fallback` | 0414 | uTLS fingerprint fallback |
| `vless` | 0415 | VLESS Encryption, flow checks |
| `vmess` | 0416 | `security: auto` under TLS |
| `record-fragment` | 0417 | `fragment`, `record_fragment` on REALITY |
| `domainset` | 0418 | domain trie of rule-sets |
| `cidrset` | 0419 | CIDR ranges of rule-sets |
| `detector` | 0421 | per-server handshake outcomes for a block detector |
| `http-client-fallback` | 0422 | fallback HTTP clients for rule-set downloads (deprecated since r35) |
| `http-client-downloader` | 0423 | download ways of an HTTP client (`outbounds`) |
| `proxy-handshake-timeout` | 0424 | 15 s for the dial of a SOCKS or HTTP proxy |
| `rule-match-log` | 0501 | debug lines of a matched rule, a DNS question and an answer's records built only when logged |
| `warm-goroutines` | 0504 | warm goroutines for the DNS paths |
| `slim-size` | 0506 | D-Bus, power reports, locales, zap out of both packages; networkquality, STUN and schema tools, neighbor resolver, DNS records as text, kernel TLS, realm port mapping out of podkop-engine |
| `sniff-bittorrent` | 0601 | uTP by SYN only, DHT sniffer |
| `urltest-quic-loss` | 0603 | loss of hysteria2 and tuic members |
| `finalmask` | 0701 | Xray's fragment mask in the dialer; `fm`, `pcs` in links |
| `certificate-server-name` | 0702 | `certificate_server_name`, a pinned CA; `vcn` in links |
| `listener-held` | 0801 | connections an inbound still holds end with it |
| `embedder-test` | 0802 | test of what an embedding program relies on |
| `dns-failure-answer` | 0901 | SERVFAIL for a failed DNS exchange; a silent server is not waited for |
| `dns-address-only-set` | 0902 | a rule-set of addresses only in a DNS rule matches nothing |
| `cachefile-start` | 0903 | a cache file that cannot be opened or written moves to the temporary directory; without any file the box still starts |
| `utls-cipher-order` | 0904 | chrome and edge: the hello of the browser on this CPU; `utls.cipher_order`; with REALITY ChaCha20-Poly1305 first in the hellos of the fingerprint fallback (r34; since r35 `tls-chacha-first`) |
| `urltest-udp` | 0905, 1010 | a verdict of the UDP of each member; `udp_test`; the silent UDP connections of a member whose UDP is down closed (r34); a true log line (r35) |
| `tproxy-writeback` | 0906 | the tproxy inbound keeps the sockets it writes UDP back through |
| `grpc-read` | 0907 | the gRPC client delivers a stream across its messages |
| `memory-guard` | 0909 | the connections idle longest closed when memory runs short |
| `urltest-least` | 0910 | the member in use compared by the least of its recent delays |
| `dialer-unresolved` | 0911 | a name that is not resolved is a failure to connect, without the response code of its lookup |
| `utls-hello-keys` | 0912 | a uTLS ClientHello without public-key work that is thrown away; random bytes as Firefox's GREASE ECH key (r34) |
| `utls-browsers` | 0915 | `chrome` = Chrome 155, `firefox` = Firefox 162, `edge159` = Edge 159; Chrome's extension order drawn with equal chances, BoringSSL's padding |
| `clashapi-delay-link` | 0920 | a Clash API delay test keeps the `http://` URL of a URL test group that holds the outbound |
| `tls-chacha-first` | 1001 | ChaCha20-Poly1305 first on a CPU without AES, with TLS and REALITY; a search for the hello the REALITY server takes |
| `anytls-lib` | 1002 | AnyTLS of sing-box 1.15 on SagerNet's sing-anytls |
| `anytls-padding-limit` | 1003 | 1 MiB of padding in an AnyTLS session at most |
| `ssh-keepalive` | 1004 | a silent SSH server left after 30 s; 20 s for the opening of one connection |
| `ssh-host-key-warning` | 1005 | a warning with the key of the server when `host_key` is not set |
| `ssh-host-key-algorithms` | 1006 | `host_key_algorithms` from the types in `host_key` |
| `ssh-cipher-order` | 1007 | ChaCha20-Poly1305 first for SSH on a CPU without AES |
| `tor-restart` | 1011 | tor beside the engine, started again when it ends |
| `tor-restrict` | 1012 | a tor outbound starts no other program; `experimental.tor_unrestricted` |
| `tls-key-share-first` | 1013 | the fingerprint fallback begins with the browser's full hello |
| `naive-concurrency` | 1014 | at most 4 connections of a NaiveProxy outbound |
| `naive-windows` | 1015 | NaiveProxy's receive windows by the memory available; unread downloads closed |
| `urltest-old-results` | 1016 | results of another time are not compared with the member in use |
| `urltest-rest-ends` | 1017 | a member that passed any test is back in the rounds |
| `urltest-test-member` | 1018 | one member tested out of turn; `RoundsRun`, `ExtraRound` |
| `clash-api-group-test` | 1019 | a client's failed delay test takes no result away, the group tests |
| `tls-rest-dials` | 1022 | a dial that began before the fingerprint fallback rests connects once more |
| `tls-fragment-nodelay` | 1023 | TCP_NODELAY stays on after a cut ClientHello |
| `dns-idle` | 1025 | an idle connection to a DNS server used for 10 s at most |
| `fakeip-asked-name` | 1026 | the asked name of a FakeIP address in the rules, beside the sniffed one |
| `rule-set-etag` | 1027 | no ETag of an older list kept with a new content |
| `cachefile-check` | 1030 | a damaged or cut cache file is replaced at the start |
| `srs-checksum` | 1031 | the checksum of a binary rule-set is compared |
| `doh-answer-size` | 1032 | an answer over HTTPS or HTTP/3 of at most 65535 bytes |
| `balance-source` | 1033 | the mode `balance` tells the devices apart when the router asks it for a member |
| `balance-spread` | 1034 | the devices of a balance spread evenly over members whose tags differ at the end |
| `balance-udp-down` | 1035 | the UDP of a device in a balance goes by another member while that of its own does not get through |
| `tls-drain` | 1040 | a read of a uTLS connection takes all the TLS records that are there |
| `ws-read-waiter` | 1041 | a WebSocket connection that waits holds no buffer |
| `utls-no-renegotiation` | 1042 | a TLS 1.2 server that asks for a new handshake no longer ends the process |
| `xhttp-post-pause` | 1043 | what is written during the pause between two XHTTP uploads leaves in the next one |
| `utls-records` | 1044 | full TLS records from the start, no alert at the end behind a hello of the Chrome family |
| `utls-half-close` | 1045 | the half close behind these hellos is a FIN |
| `listener-batch-room` | 1046 | the buffers of a UDP listener grow with what comes |
| `run-reload` | 1047 | `sing-box run`: a SIGHUP with a configuration that does not start keeps the old one |
| `udp-receive-buffer` | 1048 | UDP receive buffers of 2 MiB |
| `quic-drop-counters` | 1049 | `quic` in `/proxies`: the packets of the current QUIC connection |
| `urltest-quic-drops` | 1050 | packets the connection dropped itself are not the loss of the server |
| `hysteria2-io-mode` | 1051 | `io_mode` of the hysteria2 outbound |
| `relay-download`, `relay-upload` | 1052, 1053 | the goroutine of a QUIC connection moves the data of the client itself |
| `websocket-frames` | 1054 | all WebSocket frames at hand in one write to the client |
| `xhttp-upload-frames`, `xhttp-download-frames`, `xhttp-upload-pieces` | 1055, 1056, 1057 | fewer writes, copies and hand-overs for XHTTP over HTTP/2 |
| `copy-turn` | 1058 | small questions beside a transfer on a device with one processor |
| `stopped-upload` | 1059 | the answer of a server that refuses an upload early, over QUIC |

## Retired numbers

The patches of r25 to r34 that are no file of their own any more, and the patch that holds what they
did. Notes, changelogs and issues of those releases name them. A retired number is not used again
(`scripts/export-patches.sh` refuses it); a feature name that changed is given with its new one. The
feature `gomod-vmess` of 0002 is `gomod` now.

| Number | Patch of r34 | Feature | Now in |
|---|---|---|---|
| 0101 | ja3: test a list that runs past its extension | `backport-ja3` | gone with r35: the test of an upstream fix (07512b109) that sing-box has since 1.14.3 |
| 0303 | listener: an output queue of 1024 UDP packets | `listener-udp` | 0203 |
| 0308 | version: list the features of this build | `version` | 0207 |
| 0311 | hysteria, hysteria2, tuic: a uTLS fingerprint is dropped with a warning | `hysteria-utls` | 0210 |
| 0313 | route: a chain with a URL test is dialed through the URL test | `route-chain` | 0212 |
| 0315 | route: a connection a block outbound refused is logged at debug | `route-block-log`, now `route-chain` | 0212 |
| 0420 | box: StartWithoutClose leaves a box whose start failed to its caller | `box-start`, now `box-memory` | 0205 |
| 0502 | dns: the question of the exchange debug line formatted only when it is logged | `dns-question-line`, now `rule-match-log` | 0501 |
| 0503 | cmd: the network quality, STUN and schema tools left out of the slim engine | `slim-tools`, now `slim-size` | 0506 |
| 0505 | go.mod: quic-go of the podkop-engine fork, Chrome's QUIC suites in the order of the CPU | `quic-chrome-suites`, now `gomod` | 0002 |
| 0602 | go.mod: quic-go and sing-quic of the podkop-engine forks, the statistics of a QUIC connection | `quic-stats`, now `gomod` | 0002 |
| 0908 | xhttp: the receive window of a stream by the memory the system can still give | `xhttp-window`, now `xhttp` | 0306 |
| 0913 | dns: the text of an answer's records for the log built only when it is logged | `dns-record-line`, now `rule-match-log` | 0501 |
| 0914 | go.mod: uTLS of the podkop-engine fork, a private key for every classical key share and the server's Certificate hashed as received | `utls-fork`, now `gomod` | 0002; its test 0912 |
| 0916 | tls: the extensions of the hellos of Chrome and Edge in an order drawn with equal chances | `utls-browsers` | 0915 |
| 0917 | tls: the GREASE ECH key of a Firefox hello is random bytes, as Firefox sends it | `utls-hello-keys` | 0912 |
| 0918 | common/tls: REALITY puts ChaCha20-Poly1305 first on CPUs without AES while the fallback is on | `utls-cipher-order` | 0904 |
| 0919 | urltest: close the silent UDP connections of a member whose UDP does not get through | `urltest-udp` | 0905 |
| 0921 | go.mod: x/crypto of the podkop-engine fork, Poly1305 and ChaCha20 faster on 32-bit MIPS | `xcrypto-mips`, now `gomod` | 0002 |

Some lines moved to the patch of their feature without a change of number: the calls of `dialTarget`
from 0406 to 0212; the refusal of a loop to the inbound from 0406 and 0407 to 0408; the BitTorrent
sniffer of 0407 to 0601; the lists of the cache at the start of a remote rule-set and the deadline of
its first download from 0422 to 0402; `tls.spoof` on REALITY and the configurations that may send a
forged hello from 0401, 0414 and 0417 to 0413; the records of the block detector while the
fingerprint fallback is off from 0401 and 0414 to 0421; the call of `resolveFallbacks` from 0402 to
0422; an import and upstream's `utls.UClient`, left beside ours, from 0417 to 0421 and 0401; two fields
of a clone from 0421 to 0414; two indirect requirements of `go.mod` from 0002 to 0206 and 0415. 0912
names the Firefox of uTLS until 0915 brings the one of Firefox 162.
