# Development

How this repository is laid out, how to build a package locally and what the checks are. The
series of patches is described in [PATCHES.md](PATCHES.md), the release steps in
[RELEASE.md](RELEASE.md) (in Russian).

## Layout

| Path | What |
|---|---|
| `patches/v1.14`, `patches/v1.12` | the patches to the upstream tag (`scripts/export-patches.sh`); 1.13 was in the tree until r25 (removed in r26; its last release is r18) |
| `versions.env` | everything the build depends on: the lines (`LINES`), the upstream versions and sha256 of their archives, the revision of the package, the fork commit, Go, lld, the SDK releases |
| `openwrt/podkop-engine/Makefile` | the package; `BUILD_VARIANT` gives `podkop-engine` (tag `podkop_slim`) and `podkop-engine-full` (`podkop_full`) |
| `openwrt/podkop-engine/files/` | `sing-box.init` and `sing-box.conf` (from OpenWrt's `net/sing-box`), `lists-recovered` (the hook run when the lists come after a start without them), `failsafe` and `podkop-engine.init` (the failsafe service), `podkop-engine.uci-defaults` (new options after an upgrade), `config.json` (a minimal config both packages accept); `LICENSE.cronet` and `NOTICE.mipsle`, the notices the packages install: the latter is the file of podkop-net/crypto, byte for byte |
| `openwrt/podkop-engine/naive.pkgarchs` | the pkgarchs for which sing-box publishes cronet (NaiveProxy in `podkop-engine-full`) |
| `openwrt/golang-patches/` | changes of Go: a repair the pinned Go does not have yet, and what the routers need of its runtime; `scripts/sdk-build.sh` gives them to OpenWrt's `lang/golang`, which applies them to Go's sources before it builds Go |
| `scripts/sdk-build.sh` | the build in an OpenWrt SDK image, one or several lines |
| `scripts/gen-matrix.py` | pkgarch → SDK image, for CI |
| `scripts/check-fork.sh` | the fork commit equals the upstream tag plus the patches, and each copy a `replace` of the fork's `go.mod` names with a `-pdk.N` version is based on the version the fork requires (`COPY_BASES` in `versions.env` where the name does not tell it); `test/go.mod` names the same copies |
| `scripts/cronet-license.py` | writes `openwrt/podkop-engine/files/LICENSE.cronet`, the notices of Chromium and its parts for `podkop-engine-full`, from the sources cronet is built from; `check-fork.sh` tells when it is of another version than the fork requires |
| `scripts/export-patches.sh` | the patch files from a branch of the fork, each named by the `Pdk-Patch:` trailer of its commit |
| `scripts/check-numbers.sh` | every patch number the docs name is a file of `patches/` or, where the past is told, a retired number of PATCHES.md; the READMEs and PATCHES.md name as many patches as there are |
| `scripts/release.sh` | the release drafts: packages, `SHA256SUMS` and the notes from the CHANGELOG entry |
| `lab/` | the package test in OpenWrt and the REALITY stand (Xray servers and clients against sing-box) |
| `.github/workflows/build.yml` | run by hand: build → test → release drafts |
| `.github/workflows/fork.yml` | `check-fork.sh` and `check-numbers.sh`, on a push or pull request that changes the patches, `versions.env`, the docs and READMEs, one of the two scripts or `fork.yml`, and as the first job of `build.yml`; then the fork's own `go test` with the tags of the packages, of podkop-engine-full and the full tags, `-race`, and under qemu-user the big-endian MIPS test of `common/probesock` and x/crypto's ChaCha20 and Poly1305 tests for 32-bit MIPS in each form; NaiveProxy in a job of its own, with cgo and cronet's library for musl as in podkop-engine-full: the program, `protocol/naive` (also for 32 bits) and the outbound against the inbound |

The same Go is used for every build: `lang/golang` of openwrt/packages, pinned in `versions.env`
(Go 1.26.12), with the changes of `openwrt/golang-patches/` (three files: `001` is Go's own repair of golang/go#82913, for MIPS alone, and goes with the first Go that has it; `002` makes the watchdog of the runtime sleep 1 ms at the least, on every architecture, while Go has two processors (P) or more and one of them is idle, and is ours to keep; its head tells why Go's own pauses hold while all are busy; `openwrt/golang-patches/test/watchdog_test.go` measures how long others wait beside short system calls, and its head tells how to run it, also for MIPS; `003` is Go's own repair of golang/go#82146, three commits for Go 1.28 that leave gaps between the signals with which the garbage collector stops a goroutine, and goes with the first Go that has them; `openwrt/golang-patches/test/suspend_test.go` shows the fault on arm64, and on amd64 too why a longer pause alone is no repair). podkop-experimental builds its packages with a copy of all three files (`sdk/golang-patches/`), and its `sdk/check-engine.sh` ends a release build when the copy is not that of the podkop-engine release it pins: a change here goes there too. `.ipk` packages are built in the SDK of OpenWrt 24.10, `.apk` in the SDK of 25.12;
the `.apk` installs on snapshot too.

## Build one architecture

```sh
docker run --rm -v "$PWD:/src:ro" -v "$PWD/out:/out" \
  openwrt/sdk:x86-64-v24.10.8 sh /src/scripts/sdk-build.sh 1.14
```

NaiveProxy in `podkop-engine-full` links only with lld: the cronet objects carry CREL
relocations GNU ld does not take. For the architectures of `naive.pkgarchs` the script downloads
Chromium's clang package (about 70 MB, `LLD_URL` in `versions.env`, cached in `dl/`) and takes
lld from it. CI runs the container with `--user root` to hand the cached `dl/` to `buildbot`.

## Checks

```sh
# the package in OpenWrt with podkop, and `sing-box check` on a config built by podkop's code
# (-e PKG=podkop-engine-full for the second package)
docker run --rm -v "$PWD/out:/pkgs:ro" -v "$PWD/lab/podkop-check:/t:ro" -v "$PWD/lab:/lab:ro" \
  openwrt/rootfs:x86-64-24.10.8 sh /lab/pkg-test.sh
# the REALITY stand: Xray 24.11 … 26.9 servers × a cover site with and without ML-KEM,
# compared with what is expected
lab/fetch-bins.sh out lab/bin && lab/gate.sh lab/bin
```

`build.yml` runs both: it installs the x86_64 packages in OpenWrt 24.10, 25.12 and snapshot with
podkop and runs the stand before it makes the drafts. `lab/switch-test.sh` switches an
OpenWrt container between the two packages.

Measurements against vanilla sing-box, and of r36 against r35 on routers, are in [BENCHMARKS.md](BENCHMARKS.md).

To run the fork's tests, or build it, with a copy of a library whose version has no tag yet: a module proxy made of files
(`<module>/@v/<version>.info`, `.mod` and `.zip`, the zip as Go makes it) stands in for the tag, with
`GOPROXY=file:///<folder>,https://proxy.golang.org,direct` and
`GONOSUMDB=github.com/podkop-net/*,github.com/FiyeroT/*`. `go.sum` gets the lines that the published tag will give, if the
tag is set on the same files. `scripts/check-fork.sh` compiles nothing and reads the fork from the clone given with `-C`, so it needs no proxy.
