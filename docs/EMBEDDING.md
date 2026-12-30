# Programs that embed the engine

podkop-engine is also a Go library. [podkop-experimental](https://github.com/podkop-net/podkop-experimental)
(podkop-exp) builds the fork into its own backend instead of running `/usr/bin/sing-box`: its
`go.mod` replaces `github.com/sagernet/sing-box` with a commit of
[podkop-net/sing-box](https://github.com/podkop-net/sing-box) that is a release of podkop-engine
(`SB_1_14_FORK_COMMIT` of a tag `v1.14.x-rN`, or of a pre-release `-rcN`; podkop-exp's
`sdk/check-engine.sh` refuses any other commit).

This page is the contract between the engine and such a program: everything it relies on beyond
upstream sing-box, as of r36 (not released yet; fork `e01bbc4d12e0`). The API of upstream sing-box (`box.New`,
`adapter`, `option`, the registries, the Clash API as upstream has it) is upstream's contract and is
not repeated here. The options of a configuration are described in [FEATURES.md](FEATURES.md), the
patches in [PATCHES.md](PATCHES.md).

## The rule

Nothing on this page changes without a release note. A symbol removed or renamed, a signature, a
meaning, an option, an environment variable, the format of a key, the text of an error that a
program reads: each change is a line under **embedding:** in the entry of the release in
[CHANGELOG.md](../CHANGELOG.md) (the same label, **embedding:**, in CHANGELOG.ru.md) that names it and says what
an embedding program has to change, and this page changes in the same commit. Additions are noted
the same way. A patch that would change one of these quietly is cut differently, or waits for a
release that says so.

podkop-exp holds its side in its code and tests: `src/backend/engine/fork.go` asserts every symbol
of the next section at compile time, `imports_test.go` keeps the imports of sing-box inside its
package `engine`, `doors_test.go` lists its files that use the Clash API or set the environment of
the engine, and `TestProbeErrorClass` holds the error texts. They fail when podkop-exp moves its
pin, not when the engine changes: the note is what tells it to look. The engine's own side is held by
`embedder_test.go` (0802, since r29); it does not name the additions of r35 yet.

## Go API of the fork

"Patch" is the file of `patches/v1.14` that brings it; "since" is the first release that had it in
this form.

| API | Patch | Since | What podkop-exp does with it |
|---|---|---|---|
| `(*box.Box).StartWithoutClose() error` | 0205 | r16 | starts an instance; a start that fails leaves the box to the caller to close |
| `(*box.Box).UpdateOutbounds(outbounds []option.Outbound, remove []string, limit int) (box.OutboundUpdate, error)`, `box.OutboundUpdate{Added, Replaced, Removed, Kept}`, `box.ErrTooManyKept` | 0314 | r19 | replaces servers while the box runs ([FEATURES.md](FEATURES.md#outbounds-replaced-while-sing-box-runs)) |
| `(*route.Router).UpdateRuleSets(ctx) (rule.RuleSetUpdateSummary, error)`, `rule.RuleSetUpdateSummary{Total, Loaded, Failed}` | 0402 | r15 | updates the lists on request |
| `(*fakeip.TableStore).Peek(domain string, isIPv6 bool) (netip.Addr, bool)` (package `dns/transport/fakeip`) | 0405 | r25 | the FakeIP address of a name, without giving one |
| `adapter.CacheFile.LoadDetectOutcome(key string) (flags byte, fingerprint string, at time.Time, loaded bool)`; the flags `adapter.DetectNoAnswer`, `DetectRefused`, `DetectFailed` | 0421 | r21 | the block detector: what the handshakes with a server met (key: [below](#the-key-of-a-servers-record)) |
| `(*trafficcontrol.Manager).DetectFlows() map[string]trafficcontrol.DetectFlowSample`, `ForgetDetectFlows(tags []string)`; `DetectFlowSample{Cuts []DetectFlow, LastBigAt, LastDataAt}`, `DetectFlow{Download, Upload, CreatedAt, ClosedAt, PendingSince}`; `(*trafficcontrol.TrackerMetadata).PendingSince() time.Time` | 0421 | r21 | the block detector: the closed and the open connections of each outbound |
| `(*urltest.HistoryStorage).LoadURLTestFailure(tag string) (time.Time, bool)`, `LoadDownloadResult(tag string) (urltest.DownloadResult, bool)`, `urltest.DownloadResult{At, Received, Stopped}` | 0410 | r21 | the block detector and the page: the last failed URL test, the last download check. Since r31 a check that stopped may have `Received` 0: its connection stopped before the answer began |
| `httpclient.DownloadMemory`, `httpclient.NewDownloadMemory()`, `(*DownloadMemory).Forget(way string)`, `SetExcluded(tags []string)` | 0423 | r26 | what the downloaders learned of the ways, kept for the process across instances |
| `adapter.HTTPDownloaders` (`ResolveDownloader(*option.HTTPClientOptions) (HTTPDownloader, error)`), implemented by `*httpclient.Manager`; `adapter.HTTPDownloader` (`Ways(host string) ([]string, bool)`, `Record(host, way string, err error, took time.Duration, bytes int64)`) | 0423 | r26 | downloads subscriptions and mask lists itself, through the ways of a client |
| `log.PlatformWriterLevel` (`Level() log.Level`), `log.PlatformWriterColors` (`DisableColors() bool`) | 0411 | r15 | implemented by its platform writer (`box.Options.PlatformLogWriter`): lines of the configured level only, without colours |
| `option.UTLSFallbackOptions{Enabled, Fingerprints}` | 0414 | r13 | a copy of an outbound for a probe is built with the fallback off. Since r35 a REALITY client on a CPU without AES tries its cipher orders with the fallback off too (1001), so such a probe can take two or three handshakes |
| `sharelink.Decode(link string) (*sharelink.Outbound, []string, error)`; `(*sharelink.Outbound).Secrets() []string`, `Unplain() []string`; `sharelink.OneLine(message string) string`, `sharelink.PlainMessage(message string, secrets []string) string` | 0307 | r11 (`Decode`), r13 (`Secrets`, `Unplain`), r15 (`OneLine`, `PlainMessage`) | reads the links of servers and subscriptions; errors without what a link keeps secret |
| `ruletext.ReadAddresses(content []byte) (option.PlainRuleSetCompat, ruletext.Skipped, error)`, `ruletext.Skipped{Count, First}` | 0309 | r15 | checks a list written as text, and reads its addresses |
| `domainset.ReadSource(content []byte)`, `domainset.ReadSourceAddresses(content []byte)`, both `(option.PlainRuleSetCompat, error)` | 0418 | r15, r16 | reads a rule set of the source format as sing-box does |
| `srs.ReadSets(reader io.Reader) (option.PlainRuleSetCompat, error)` | 0419 | r15 | reads a binary rule set as sing-box does |
| `option.DefaultHeadlessRule.DomainSet` (`*succinct.Set`) | 0418 | r15 | tells a rule with domains |
| `option.DefaultHeadlessRule.IPRanges`, `.SourceIPRanges` (`*cidrset.Set`: `Len() int`, `Ranges() []netipx.IPRange`, `Ranges4() []uint64`) | 0419 | r15 (`Ranges4` r16) | the addresses of rule sets for the sets of its firewall |
| `constant.RuleSetFormatText` (`"text"`) | 0208 | r15 | the format of lists written as text |
| `constant.V2RayTransportTypeXHTTP` (`"xhttp"`) | 0206 | r11 | tells XHTTP servers apart |
| `tls.ErrRealityVerification` | 0414 | r29 | tells a server whose certificate is not the one REALITY expects, by its type |
| `adapter.DetectOutcomeKey(fingerprint, serverName string, destination M.Socksaddr) string` | 0421 | r29 | the key of the record of a server |
| `rule.RemoteStart{Empty bool}` | 0402 | r29 | the empty start of remote rule sets for a box, without the environment |
| `urltest.ContextWithTest(ctx) context.Context` | 0410 | r29 | marks its own dials through a group as tests |
| `(*cachefile.CacheFile).StartError() error` (`adapter.CacheFileStartError`), `adapter.CacheFileUnopened(adapter.CacheFile) bool`; `(*cachefile.CacheFile).Moved() (path string, reason error)` (`adapter.CacheFileMoved`) | 0903 | r31 | `StartError` and `Moved`, since podkop-exp 0.8.28: that the cache file could not be opened where it is kept, at its path or in the temporary directory, and the box runs without it; where the cache moved and why ("" and nil at the configured path) |
| `urltest.LeastWindow`, `(*urltest.HistoryStorage).LoadURLTestLeast(tag string, now time.Time) (least uint16, loaded bool)` | 0910 | r31 | not used yet: the least delay of a member within the window, by which the group compares the member it uses |
| `trafficcontrol.DetectFlowSample.BandEnds []DetectFlow`, `(*trafficcontrol.Manager).DetectFlowsOf(tag string) (DetectFlowSample, bool)`, `OnBandEnd(func(outbound string)) (remove func())`, `CloseThrough(group string, members []string, network string, silentSince time.Time) int` (r33; `CloseSilent(outbound string, since time.Time) int` until r32), `(*trafficcontrol.TrackerMetadata).LastDownload() time.Time`; `adapter.LocalEOFMarker` | 0421 | r31 | not used yet: the group of the fork reads them |
| `urltest.DownloadResult.Elapsed`, `Tail` (`time.Duration`), `Rate() float64`, `Slow() bool`; `urltest.DownloadTestTail`, `DownloadTestHead`, `DownloadSlowRate` | 0410 | r31 | the results of the servers, since podkop-exp 0.8.28: how long a download test took, how long its body took from the request (`Tail`), and what the bytes after the first 20 KiB make over that time (a throttled server) |
| `urltest.UDPResult{At, Passed}`, `(*urltest.HistoryStorage).LoadUDPResult(tag string) (UDPResult, bool)`, `StoreUDPResult`; `urltest.UDPTest`, `ErrUDPNoAnswer` | 0905 | r31 | `LoadUDPResult`, from podkop-exp 0.8.29 on: whether the UDP of a server gets through, as the group found it |
| `(*urltestgroup.URLTest).TestLinks() []string` | 0920 | r34 | not used: the URLs the group tests with (a copy); the Clash API keeps an `http://` one of them in a delay test of a member |
| `urltestgroup.TestMember(ctx context.Context, manager adapter.OutboundManager, tag string, force bool) urltestgroup.MemberTest`, `MemberTest{Result MemberResult, Delay uint16}`; `MemberPassed`, `MemberFailed`, `MemberNotFinished`, `MemberNotTested`, `MemberNoGroup` | 1018 | r35 | from podkop-exp 0.8.29 on: the URL test group that holds the outbound tests it once, with its own URLs and limits, and writes the result ([below](#a-test-of-one-member)) |
| `urltestgroup.RoundsRun(manager adapter.OutboundManager, tag string) bool`, `(*urltestgroup.URLTest).ExtraRound(repeat bool) bool` | 1018 | r35 | from podkop-exp 0.8.29 on: whether the rounds of a group run or it rests, and one round of a group at rest |
| `urltestgroup.NoteTest(manager adapter.OutboundManager, detour adapter.Outbound, began time.Time)` | 1018 | r35 | from podkop-exp 0.8.29 on: tells the tester of a connection to a server made past it, so that its next test keeps its distance |
| `*dialer.UnansweredError{Err error}` (package `common/dialer`, `Unwrap`) | 1019 | r35 | from podkop-exp 0.8.29 on: the error of a dial for whose destination's name no DNS server gave a reply. gRPC, XHTTP, multiplex, SSH and the QUIC protocols dial apart from their caller, and their errors do not carry it |
| `tor.Restricted(options option.TorOutboundOptions) error` (package `protocol/tor`), `(*tor.Outbound).Refused() error` | 1012 | r35 | `Restricted`, from podkop-exp 0.8.29 on: what of the options of a tor outbound sing-box does not permit, nil for nothing, so that the outbound is left out and its user is told ([below](#by-behaviour-since-r35)). It does not look at the setting, and the package brings the outbound itself into the program: podkop-exp imports it in the build with Tor only |
| `option.TorUnrestricted` (a `bool` type) | 1012 | r35 | in the context of the box, given by `box.New` from `experimental.tor_unrestricted`; an outbound made outside a box ([below](#by-behaviour-since-r35)) needs it there |
| `option.NaiveMaxInsecureConcurrency` (4) | 1014 | r35 | not used: the most connections a NaiveProxy outbound opens |

How the program reaches them, which decides how a change shows up:

- **By name** (most of the table): a change does not build.
- **By a run-time check of an interface** on an object sing-box made: `UpdateRuleSets` on
  `service.FromContext[adapter.Router]`, `Peek` on the store of `adapter.DNSTransportManager`'s
  FakeIP, `adapter.HTTPDownloaders` on `service.FromContext[adapter.HTTPClientManager]`. A change
  still builds and the feature is quietly gone; podkop-exp's `fork.go` turns it back into a build
  error.
- **By behaviour** of the box, since r31: a cache file that cannot be opened no longer fails
  `Start` with `initialize cache-file: …` (0903). The cache moves to a file in the temporary
  directory (`filemanager.TempPath`: `os.TempDir()`, `/tmp` on OpenWrt) with what can be read of
  the configured file, and logs `cache-file: the cache moved to <runtime path> (temporary
  directory): <path> cannot be opened: <cause>` at the warning level; a write the storage refuses
  during the run (read-only, full, an I/O error) moves it the same way (`… <path> refused a
  write: <cause>`), unless the storage is full or failing and the temporary directory is on it
  (`cache-file: the cache stays at <path>: …`). Every later box with the same path opens that file
  while the temporary directory keeps it, and does not write the configured file meanwhile;
  `Moved` tells the path in use and the reason. Only when the temporary directory cannot hold it
  either does the box run without a file: it logs `cache-file: open cache file <path>: running
  without it, nothing is kept over a restart: <cause>` at the error level, and `StartError` tells
  the cause. A program that took the failed start for the sign of a bad cache path asks
  `StartError` and `Moved` after the start; one that copies or backs up the configured file finds
  it no longer written once the cache moved. A program closes a box before it starts the next on
  the same path: before a move bbolt's lock leaves the second box without a file after ten
  seconds of tries, and after a move the lock does not keep them apart (the one that moves later
  renames its copy over the file the other holds, whose saves are then lost).
- **By behaviour**, since r31: on Linux a box closes relayed connections that have carried nothing
  for longest when the memory the system can still give falls below half of `vm.min_free_kbytes`
  or socket memory reaches the kernel's mark of pressure (0909, `route/conn_guard.go`); a program
  that holds idle connections through the box on purpose sees them closed then. The guard reads
  MemAvailable of the system: in a container it does not see the container's memory limit. The window of an
  XHTTP stream follows the memory available when its connection opens (0306).
- **By behaviour**, since r31: FakeIP addresses do not begin at the first address of the range
  when nothing was saved (a cache in memory, a new cache file): a program, or its tests, must take
  any address of the range for a FakeIP address (podkop-exp's tests looked for `198.18.` in a range
  of `198.18.0.0/15`). On a CPU without AES hardware the Client Hello of the fingerprints `chrome`
  and `edge` offers ChaCha20-Poly1305 first to TLS servers (0904; `tls.utls.cipher_order`
  `aes_first` is the hello of before), since r34 to REALITY ones too while the fingerprint fallback
  follows the dial (0904; `edge159` as well), and since r35 always (1001). A group on a fallback tests
  its outbounds while connections come to it, and takes one back within seconds of its first answer, not
  at the next round. A group compares the member it uses by the least of the medians its rounds stored
  in the last 5 minutes (0910), so the delay a program reads of that member (the Clash API, the history)
  is not always the one compared.
- **By behaviour**, since r34: with REALITY on a CPU without AES hardware the fingerprint fallback
  has other candidates (0904; changed in r35, [below](#by-behaviour-since-r35)). The block detector
  (`LoadDetectOutcome`) is told the fingerprint without the order, in the forms of before (the
  configured fingerprint, with or without ` without X25519MLKEM768`, or that of another browser). A URL test
  group with `udp_test` closes the UDP connections of a member found UDP-down that have received
  nothing since its test began (0905): a UDP flow a program holds through such a member is closed.
  The fingerprints `chrome` and `firefox` send other hellos (0912, 0915). sing-box 1.14.10 refuses
  unknown fields in the rule actions `route-options` and `reject` and in the DNS rule action
  `route-options`: a check of a configuration with one fails with `unknown field …`.
- **By behaviour**, since r35: see [below](#by-behaviour-since-r35).
- **By behaviour**, since r36: a URL test group in mode balance tells the devices apart again (1033). From r31 to r35
  it gave every connection the router brought one member, and `/proxies` counted one device; now `balance` there
  has the devices of each member, and one group has connections through several members at a time, so what reads the
  connections of "the server in use" (`now`) sees a part of them. A device has another member than with r30 and before
  (1034). `adapter.OutboundChooser.ChooseOutbound` gets a context with the metadata of the connection
  (`adapter.ContextFrom`). With `udp_test` the UDP of a device can go by another member than its TCP, while the UDP
  of its own does not get through (1035).
  The rest of r36 changes what a program sees at its connections and in the Clash API: [below](#by-behaviour-since-r36).
- **By behaviour** of an object sing-box made: the metadata of a rule set no rule uses (a list of a
  rule that is off) stays when its rules are dropped (0402; upstream drops both since 1.14.5), and
  podkop-exp reads it for its firewall. A change still builds; the embedder test (0802) fails.
- **Implemented by the program**, asked by sing-box: `log.PlatformWriterLevel`,
  `log.PlatformWriterColors`. A change makes sing-box stop asking; the program gets every line,
  coloured.
- **In the context**, given by the program before `box.New`: the history of the URL tests
  (`service.ContextWithPtr(*urltest.HistoryStorage)`, upstream) and the download memory
  (`service.ContextWithPtr(*httpclient.DownloadMemory)`, which `httpclient.NewManager` takes),
  both kept for the process; `service.ContextWithPtr(&rule.RemoteStart{Empty: true})`, the start of
  the remote rule sets (r29); and, for a probe, `service.ContextWith[*option.UTLSFallbackOptions]`
  with `Enabled: false` and `service.ContextWith[adapter.CacheFile](ctx, nil)` on a context
  extended from the box's, before `OutboundRegistry.CreateOutbound` and the start stages of the
  copy.
  This relies on an outbound looking these up in its context when it is made and started; a
  change of the type looked up builds and is quietly ignored.

### By behaviour, since r35

- **Tor** (1011, 1012, `podkop-engine-full`): an outbound that would start another program than tor, or
  let others control tor, stays closed. `box.New`, `Start` and `UpdateOutbounds` give no error for it: the
  outbound logs one warning at its start and fails every dial with the reason. A program that should leave it
  out, or tell its user, asks `tor.Restricted` before, or `Refused` of the outbound that was made. An outbound
  made alone, without the `experimental` part, is closed where the configuration would permit it: put the
  setting there, or `service.ContextWith[option.TorUnrestricted](ctx, true)` into the context of the outbound.
  The box reads the setting when it is made, so a change of it needs a new box and not `UpdateOutbounds`.
  `SING_BOX_TOR_UNRESTRICTED=1` in the environment permits the same in every box of the process. A box starts
  without waiting for tor, and a tor that is missing or fails no longer fails `Start`: its connections
  fail with the reason.
- **Groups**: an old result of another member no longer moves a group (1016), and a member that passed any
  test is back in the next round (1017), the one thing a group by itself does otherwise after an outage. A program
  that tests members of a group at rest during the outage changes more ([below](#a-test-of-one-member)).
- **Clash API**: a failed delay test of a member takes its result away only when the group has tested it as
  well (1019, [Clash API](#clash-api)).
- **REALITY on a CPU without AES hardware** (1001): a client has several hellos with the fallback off and
  through a detour too. The names in the log and in the cache file are `<fingerprint> (ChaCha20-Poly1305
  first)`, `<fingerprint> (ChaCha20-Poly1305 first, session ID sealed with it)` and `<fingerprint> (AES-GCM
  first)`. A choice stored by r33 or r34 there is not used, and the server is searched again, once.
- **The full hello first** (1013): with the fingerprint fallback on, `chrome`, `firefox`, `edge159` and
  `random` begin with their X25519MLKEM768 key share. For `LoadDetectOutcome` the configured name now
  says that this hello is in use, so a server whose connections freeze gets no other hello from the
  fallback; the name with ` without X25519MLKEM768` says that the server or the path did not take it.
  In the cache file the later candidates end in ` after <the first>`; a choice stored before has no such end,
  and the server is searched again, once.
  `safari`, a `random` that has drawn Safari, and `randomized` begin without the key share as before, so the name
  with ` without X25519MLKEM768` is what `LoadDetectOutcome` has for them where nothing is wrong, and a choice
  stored by r34 stays, but for the full hello, which no start takes from the file any more.
  `DetectRefused` is set for these and for `edge`, `ios` and `qq` only.
- **sing-box 1.14.11**: the DNS server `fakeip` answers HTTPS and SVCB queries with NOERROR and no
  records; up to 1.14.10 it gave an error, SERVFAIL for the client. The addresses in the hints of an HTTPS
  answer are not in the reverse mapping any more, and the name in the ECH configuration of an HTTPS answer no
  longer stands for the site when a connection to it is matched with the rules; for a FakeIP address the asked name
  does (1026). A WebSocket transport with TLS and without a `Host` header sends the server name of TLS, and without
  a server name the address without its port. A `wireguard` endpoint in user space (not in the packages) can be
  used after `PostStart` only.
- **sing-box 1.14.12**: the items `domain`, `domain_suffix`, `domain_keyword`, `domain_regex`, `adguard` and `preferred_by`
  take the name from the new `InboundContext.DomainForMatch()`, in small letters and without a dot at the end, so a program
  need not cut the dot itself; an entry that is itself written with the dot matches nothing any more. The Clash API answers a WebSocket with 403 when the page that opens it (`Origin`) is neither
  in `access_control_allow_origin` nor served by the API itself; without the option every page is allowed, and a request
  without `Origin` always is (0412). `client` in the metadata of a connection is `chromium` for the QUIC of a current
  Chromium, which was `quic-go` before, and `safari` for that of Safari (tried with a packet made in its form only).
  The API of the package `urltestgroup` did not change.
- **Rules and FakeIP** (1026): the items that match names try the name a FakeIP address was given for beside the
  sniffed one. A program that calls the rules itself gets this with `InboundContext.FakeIP` and
  `Destination.Fqdn` set. `adapter.InboundListenAddress` is implemented by `tproxy` and `redirect` too (1028):
  what they would dial back to themselves ends with an error and one line in the log.
- **Lists and the cache file** (1030, 1031): `srs.Read` and `srs.ReadSets` give an error for a file whose checksum is
  wrong. A `local` rule-set with such a file fails the start of the box: read it before, as podkop-exp does, or
  leave it out. A damaged cache file is replaced in more cases than before, and its FakeIP addresses and choices
  are lost with it, as with every replaced one.
- **AnyTLS, SSH and NaiveProxy** (1002 to 1007, 1014, 1015): connections a program holds through a server
  can be closed where they stood still before: after 30 s without a sign of life of an SSH server, and an
  unread NaiveProxy download when the others need its room.

### By behaviour, since r36

- **A reload of a box**: nothing changes for a program that closes one box and starts the next itself; what 1047 changes is the
  command `sing-box run`.
- **Hysteria2 with `io_mode`** (1051 to 1053): empty is the way of r35. In `one` the goroutine of the QUIC connection reads and
  writes the TCP socket of the client itself, so while a transfer runs the goroutines of its copy sleep, and a program that wraps
  the client's connection in a type of its own, one that hides the socket, gets the ordinary copy (as with `loop`). The counters of
  `adapter.ConnectionTracker` and of the groups are called as before. An unknown word fails `box.New` (`UpdateOutbounds`) for that
  outbound. It works on Linux only and is passed over in silence with a realm, with `obfs` and a `max_packet_size` above 1452,
  and with a `detour`.
- **TLS clients with a fingerprint** (1040, 1044, 1045): one call of the read waiter of a connection (`N.ReadWaiter`, by which the copy
  loop reads) can bring the data of several records, up to the size of its buffer; `Read` is as before. Behind a hello of the Chrome family `Close` sends no close_notify, and `CloseWrite` closes the sending side of
  the TCP connection below in its place. A test server that waits for the alert sees the end of the connection only.
- **A TLS 1.2 server that asks for a new handshake** (1042) ends its connection with an error in place of a panic. The cure is in the uTLS
  copy, so it reaches a program only with the new `replace` line.
- **Sockets** (1048): the UDP sockets of listeners and of outbounds ask for a receive buffer of 2 MiB (`SO_RCVBUFFORCE`, without
  CAP_NET_ADMIN what `net.core.rmem_max` allows). It is a limit; what the kernel counts as socket memory (`udp_mem`, which the
  memory guard reads) grows only with packets that wait.
- **BBR** of the QUIC copies has three corrections (1039). They reach every Hysteria2 client without a set speed and TUIC with `bbr`,
  and also a server that a program runs with these packages.
- **`adapter.QUICStats`** has two more fields, `PacketsDropped` and `DatagramsDropped` (1049), and the loss of a member over QUIC
  leaves out what the connection dropped itself (1050).
- **One processor** (1058): with one slot of Go (`GOMAXPROCS` 1) copies wait in the network once in a millisecond at the most, and stop
  doing so for up to one second while another goroutine computes without a pause, as when a large rule-set is read (not if their own
  turns take 2 ms and more and they still get a fifth of the slot). The engine
  notices a changed number of slots by itself.
- **An upload that the server has stopped** (1059): over Hysteria2, TUIC, Hysteria and the QUIC transport the connection of the client is
  no longer closed at once. The download goes on to its own end, what the client still sends is read and dropped without being
  counted (`adapter.ConnectionTracker`), and the connection is closed, its close handler called, when the client ends its side, was silent
  for 5 to 10 s after the download, or has gone on sending for 30 s after it. If the download brought no byte, the connection is closed at
  once, as after any error. To close the connection from outside ends all this at once.

### A test of one member

`TestMember` finds the group that holds the outbound, itself or through a group in it; for the tag of a group
it tests the outbound the group has chosen, the `now` of the Clash API. (While that one has no result, a group with
a download check can send its connections elsewhere.) It runs on the context of the group: when `ctx` is over
it returns `MemberNotFinished`, and the test goes on and writes what it finds.

- `force` true is for a user who waits: the test is made whatever the rounds do. Give `ctx` 35 s, a silent
  server takes up to 30.
- `force` false is for everything else: a member that running rounds test is left to them
  (`MemberNotTested`), and the others go one at a time in the whole process.
- It starts no rounds. `RoundsRun` tells whether the results are renewed or are those of the last use;
  `ExtraRound` runs one round of a group at rest, not sooner than an interval after the last, when a member
  turned silent in such a test, or with `repeat` while none of its outbounds has a result.
- In an outage these tests and rounds take the results of a group at rest away. The first connection after the
  return can then be refused with a block fallback, and the group can stay on a slower member for some minutes;
  a group nobody tests keeps its results. [PATCHES.md](PATCHES.md), 1018, has the numbers.
- Not for every member at once: with `force` each failure counts, so a short outage empties the group. The round of
  the group (`GET /group/{name}/delay`) is the call for that.

## Options only the fork reads

What podkop-exp writes into the configurations it builds and checks with sing-box (`plan`, checked
by its `engine.Check`):

| Option | Patch | Since |
|---|---|---|
| `experimental.utls_fallback` (`enabled`) | 0414 | r13 |
| `dns.ipv6_if_no_ipv4` | 0310 | r17 |
| DNS server types `group` (`servers`, `strategy`) and `provider` | 0316 | r21 |
| `http_clients[].outbounds` | 0423 | r26 |
| rule-set `format: "text"` | 0309 | r15 |
| urltest `fallbacks`, `download_url` | 0410 | r10 |
| urltest `urls`, `mode` (`loss`, `balance`), `loss_url`, `loss_interval`, `loss_threshold` | 0410, 0603 | r24 |
| urltest `idle_timeout` of a fallback group in mode `loss` or `balance` | 0410 | r29 (bounds its loss probes) |
| `tls.spoof` on a REALITY client | 0413 | r13 |
| `tls.record_fragment` on a REALITY client | 0417 | r24 |
| urltest `udp_test` | 0905 | r31 |
| `tls.utls.cipher_order` (`aes_first`, `chacha20_first`; written only when the settings ask for it; `auto` acts on REALITY since r34 with the fingerprint fallback, since r35 always) | 0904, 1001 | r31 |
| `tls.utls.fingerprint` `edge159` (from a link's `fp=edge159`) | 0915 | r34 |
| `experimental.tor_unrestricted` (from podkop-exp 0.8.29 on) | 1012 | r35 |
| hysteria2 `io_mode` (`off`, `batch`, `loop`, `one`; empty is `off`; from podkop-exp 0.8.30 on, which writes `one` unless its settings say otherwise) | 1051 | r36 |
| selector `interrupt_exist_connections` (upstream's option; a server chosen by hand takes the open connections) | — | podkop-exp 0.8.25 |

Through the links it reads (and the Xray JSON it turns into links), podkop-exp also relies on the
outbounds the decoder makes: the transport `xhttp` (0306, r11), VLESS `encryption` (0415, r14),
`finalmask` (0701, r28), `tls.certificate_sha256` (0102, r28), `tls.certificate_server_name`
(0702, r28) and the `sb.*` parameters of the decoder (0307). Since r35 a VMess link that names no packet
encoding gives `packet_encoding: "xudp"` (1009), and a NaiveProxy link an `insecure_concurrency` of 4 at
most, with a warning (1014). A link cannot set `io_mode` (r36): `sb.io_mode` is an error of the decoder ("is not for a link to
set"), so the program writes the option itself, behind the decoder. That dialect is
[LINKS.md](LINKS.md). The service type `podkop-bittorrent` in its configurations is podkop-exp's
own, registered through the registries of `box.Context`; the engine knows nothing of it.

## Environment

Read with `os.Getenv`; the full list is in [FEATURES.md](FEATURES.md#environment-of-sing-box). Those
podkop-exp sets:

| Variable | Read | Set by podkop-exp | Patch | Since |
|---|---|---|---|---|
| `SING_BOX_RULE_SET_START_EMPTY` | at each start of a remote rule set, unless `rule.RemoteStart` is in the context of the box (r29) | no longer set (the context says it) | 0402 | r15 |
| `SING_BOX_DNS_FALLBACK` | once, when the process starts | its init script: `ubus` while `podkop.settings.dns_fallback` is on (the default) | 0404 | r4 (1.14: r5) |
| `GOMEMLIMIT` | by Go; set, the engine leaves its own limit off | its init script, from `podkop.settings.memory_limit` | 0305 | r9 |

`SING_BOX_UTLS_FALLBACK` (read once at the start) is not set: podkop-exp always writes
`experimental.utls_fallback`, which wins over it. `SING_BOX_URLTEST_DOWNLOAD_URL`,
`SING_BOX_RULESET_RECOVERED_HOOK` and `SING_BOX_TOR_UNRESTRICTED` (since r35; read when a Tor outbound is
made) belong to the init script of the package and are not used. A
variable read once at the start cannot be set by the program itself with `os.Setenv`: it goes into
the environment of the process. `XCRYPTO_CHACHA20_MIPS` (since r34, `r1` or `go`), read once at the
start by the x/crypto copy on mipsle (0002), is not set either: the form of ChaCha20 is taken from
the `isa` line of `/proc/cpuinfo`, and the variable is there for a CPU whose kernel names its release
wrongly, and for checks. The form taken is not logged.

## Formats and texts

### The key of a server's record

The handshake outcomes in the cache file (`LoadDetectOutcome`) are kept under

```
<fingerprint> <server name> <destination>
```

joined by single spaces: the uTLS fingerprint as configured (`tls.utls.fingerprint`), the
`tls.server_name` of the outbound and the server as dialed, `host:port` (`M.Socksaddr.String()`,
IPv6 in brackets). The REALITY client records under it, and the fingerprint fallback keeps its
choice under the same key (`common/tls`: `reality_client.go`, `utls_fallback.go`). The key is made by
`adapter.DetectOutcomeKey` (since r29; its form is unchanged). podkop-exp builds it from the
outbounds of its configuration (`engine.ServersOf`).

### Error texts podkop-exp reads

podkop-exp tells the kind of a failed probe and cleans the errors of a check by their text:

| Text | Where | podkop-exp |
|---|---|---|
| `reality verification failed` | `common/tls` (the text; the type is `tls.ErrRealityVerification` since r29, XHTTP keeps it) | a server whose certificate is not the one REALITY expects; read by its type since r29 |
| `timeout: no recent network activity`, `timeout: handshake did not complete in time` | quic-go (the errors of the podkop-net fork; XHTTP over HTTP/3 passes on the text, not the type) | a QUIC handshake nothing answers |
| `lookup ` | the errors of `dns.Router.Lookup`; since r33 (0911) the error of a dial to a name that did not resolve keeps this text and no longer unwraps to `dns.RcodeError` | a name that did not resolve |
| `outbounds[0].`, `initialize outbound[0]: `, `create client transport: ` | the errors of `box.New` and of the outbounds | cut from the front of the error of a check of one outbound |
| `unknown field `, `Go struct field ` | the JSON decoder of sing | the option a check refused |

In the log, the prefix of the level (`^[A-Z]+\[[0-9]+\] `) is cut from each line of the platform
writer, and the logins of the `mixed`, `socks` and `http` inbounds are masked by their text
(`authentication failed, username=` or `Proxy-Authorization=`, and `inbound/<type>[<tag>]: [<user>]
inbound connection`).

### The version

The package sets `constant.Version` to `<sing-box version>-pdk-r<N>` (`1.14.12-pdk-r36`); podkop-exp
sets it with its ldflags to `<sing-box version>-pdk-<12 hex digits of the fork commit>`
(`1.14.12-pdk-e01bbc4d12e0`) and reads both up to `-pdk-`.

## Clash API

podkop-exp's commands (latency tests, the choice of a selector, the update of the dashboard) use
the Clash API of the configuration that runs, at the address and with the key it configured:
`GET /proxies`, `GET /proxies/{name}`, `GET /proxies/{name}/delay`, `GET /group/{name}/delay` (a
round of the URL test of the fork's group: 0410, 0603), `PUT /proxies/{name}` and
`POST /upgrade/ui`, with `Authorization: Bearer <secret>`. What these answer for the urltest group
of the fork (`fallbacks`, `mode`, `loss`, `balance` in `/proxies`) is part of this contract; since r29
`/proxies` has no `balance` for a group in mode balance that is not in use (an empty list: in use, and
no member in it). Since r34 (0920) `GET /proxies/{name}/delay` keeps an `http://` URL that a URL test
group holding the outbound, itself or through a group in it, tests with, and `GET /group/{name}/delay`
of a group that is no URL test group does so for each member; any other `http://` URL is still
replaced by the engine's default URL (upstream), so a member that no URL test group holds is tested
with the default. The result of such a test goes into the history of the member, and every URL test
group that holds it acts on it. Since r35 (1019) a failed `GET /proxies/{name}/delay` of a member that has
a result takes nothing away by itself: at rest the group tests the member with its own URLs, and while
its rounds run they do. So a dead server is without a result up to about 30 s after the answer, and one
that only the URL of the client does not reach keeps its own. The answer to the request is the same.
`GET /group/{name}/delay` is as before. Since r36 (1049) `/proxies` has `quic` for a hysteria2 or tuic outbound that has a
connection: `connection` (another number with each new connection), `received`, `missing`, `dropped`, `datagramsDropped` and
`rtt` (ms); an outbound without a connection has no `quic`.

## Build profile

What podkop-exp copies by hand from the package (`openwrt/podkop-engine/Makefile`):

- **Tags** `with_quic,with_utls,with_clash_api,podkop_slim,badlinkname,tfogo_checklinkname0` and
  `-ldflags=-checklinkname=0` (podkop-exp's `podkop/Makefile`). `podkop_slim` decides what the
  registries hold (0001; `podkop_full` beside it adds the protocols of `podkop-engine-full`) and,
  since r32, which options a configuration may name (0506: the neighbor resolver, DNS records as
  text, kernel TLS, the port mapping of a Hysteria2 realm; podkop-exp writes none of them);
  without it they hold what upstream registers for the other tags, the set podkop-exp's CI tests
  most of its packages with.
- **GODEBUG** `multipathtcp=0,tlssha1=1`: the package sets `runtime.godebugDefault` with `-X`,
  podkop-exp has a `godebug` block in its `go.mod`.
- **The `replace` lines** of the fork's `go.mod` (sing-vmess `v0.2.9-pdk.6`, quic-go `v0.61.0-sing-box-mod.16-pdk.4` and
  sing-quic `v0.7.2-pdk.7` of podkop-net/FiyeroT, in new versions since r36 (1039); since r35 also cronet-go, `github.com/sagernet/cronet-go =>
  github.com/podkop-net/cronet-go v0.0.0-pdk.1` (0002), which a program needs only when it builds NaiveProxy
  (`with_naive_outbound`): without the line that build ends with `unknown field StreamReceiveWindow`, and
  the modules `cronet-go/all` and `cronet-go/lib/…` stay upstream's; since r34 also uTLS,
  `github.com/metacubex/utls =>
  github.com/podkop-net/utls v1.9.0-alpha.1-pdk.3` (0002, this version since r36: 1039), and x/crypto, `golang.org/x/crypto =>
  github.com/podkop-net/crypto v0.57.0-pdk.4` (0002, this version since r36)): a replace counts only in the main module, so
  the program repeats each one; podkop-exp's `sdk/check-engine.sh` compares them with the fork's.
  With the line of r35 for quic-go (`pdk.3`), sing-quic (`pdk.6`) or uTLS (`pdk.2`) the program does not build with r36; with that of
  sing-vmess (`v0.2.9-pdk.5`) it builds and keeps the two faults of Vision (1039), and with that of x/crypto
  (`v0.57.0-pdk.3`) it builds and has the older cipher code on 32-bit little-endian MIPS.
  With the sing-vmess line of r34 (`v0.2.9-pdk.4`) the padding of Vision and of VMess is old memory of the
  program, sent to the server (changelog of r35).
  Without the uTLS line the program builds stock uTLS, whose `firefox` fails against a server that
  picks its P-256 key share and whose `safari` fails against a server that sends OCSP and SCT in
  BoringSSL's order; without the x/crypto line 32-bit MIPS keeps the stock ChaCha20 and Poly1305,
  and `XCRYPTO_CHACHA20_MIPS` means nothing. Each copy is based on the version of its module the
  fork requires (`scripts/check-fork.sh` checks it: the fork requires x/crypto v0.57.0 since r34,
  v0.55.0 before). A replace without a version on its left replaces every version: a program whose
  own requirement of x/crypto rises above v0.57.0 still links the copy until a new one is made.
- **AnyTLS** (1002) uses `github.com/sagernet/sing-anytls` since r35; `github.com/anytls/sing-anytls` leaves
  the requirements of the program with `go mod tidy`.
- **Go** 1.26.12, the `lang/golang` of openwrt/packages (`versions.env`), with `openwrt/golang-patches/`:
  a program built without them has a runtime whose watchdog goes round every 20 us and more under load,
  which takes a tenth to a quarter of the processor time of a download over TCP on a router whose line is
  the limit (where the processor is, the change leaves Go's pauses as they are); one for MIPS has a
  watchdog that hardly sleeps at all (golang/go#82913). Where a signal to a thread takes longer than about
  5 us, as on a Cortex-A53, its garbage collector can hold up a goroutine that computes or sits in a raw system
  call for up to a second or more (golang/go#82146); a Hysteria2 outbound with `io_mode` `one` is such a goroutine.
- The versions of `sing`, `sing-tun`, `nftables` and `netlink` the program requires end up shared
  with the engine (minimal version selection takes the higher one); nothing checks them.
