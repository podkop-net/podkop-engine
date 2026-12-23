#!/usr/bin/env python3
"""The notices podkop-engine-full has to carry for cronet, the network code of Chromium that NaiveProxy links in:
openwrt/podkop-engine/files/LICENSE.cronet, taken from the sources the library is built from.

  scripts/cronet-license.py [--git DIR] [--google FILE] [--archive libcronet.a] > openwrt/podkop-engine/files/LICENSE.cronet

To be run again when the fork takes another version of cronet-go/lib/...: scripts/check-fork.sh compares the version
in the file with the fork's go.mod. Then change LIBRARY, CHROMIUM (const Version of the library's module), NAIVEPROXY
(the commit of the submodule naiveproxy in the commit of cronet-go the libraries were made from: git ls-tree) and GOOGLE_SHA256.

--git: a repository of NAIVEPROXY_URL that has the commit; without it the script fetches the one commit, and only
the files it reads. --google: Google's LICENSE of the same version, if it is there already. --archive: a library of
the module; the script stops when it has objects of a part that is not in PARTS, or one that no source file of the
tree has the name of. Not those the protobuf compilers write (GENERATED: Perfetto, QUICHE, Chromium's net and Protocol
Buffers have them, look at the list with a new version). The objects are told by their names alone, so the parts of
headers (icu, lss) and a name two parts have are not seen.
"""
import argparse
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import urllib.request

LIBRARY = "v0.0.0-20261126082848-2767273ce7ab"
CHROMIUM = "154.0.8037.49"
NAIVEPROXY_URL = "https://github.com/SagerNet/naiveproxy"
NAIVEPROXY = "467414d80e1158e1a98dbd8b5b315ea860ec30f8"
# Google's Cronet for Android of the same version: the licences of all its parts, in one file. For the three parts whose
# licence files are not in the reduced tree of naiveproxy
GOOGLE_URL = f"https://storage.googleapis.com/chromium-cronet/android/{CHROMIUM}/Release/cronet/LICENSE"
GOOGLE_SHA256 = "55c6043f4986a88eb1ae9c8e775ddbb751fa3d6460d9d51ba47bd15d24fa27bb"

# name, licence where the README.chromium of its first directory does not name it, directories (below src/), the file
# with the text or "google:SECTION" or "header:FILE"
PARTS = (
    ("Chromium", "BSD-3-Clause", "base components crypto net url", "LICENSE"),
    ("NaiveProxy", "BSD-3-Clause", "net/tools/naive", "../LICENSE"),
    ("Abseil", None, "third_party/abseil-cpp", "third_party/abseil-cpp/LICENSE"),
    ("BoringSSL", None, "third_party/boringssl", "third_party/boringssl/src/LICENSE"),
    ("fiat-crypto", None, "third_party/boringssl/src/third_party/fiat", "third_party/boringssl/src/third_party/fiat/LICENSE"),
    ("Brotli", None, "third_party/brotli", "third_party/brotli/LICENSE"),
    ("CityHash", None, "base/third_party/cityhash base/third_party/cityhash_v103", "base/third_party/cityhash_v103/COPYING"),
    ("compiler-rt", "Apache-2.0 WITH LLVM-exception", "third_party/compiler-rt", "google:compiler-rt"),
    ("double-conversion", None, "base/third_party/double_conversion", "base/third_party/double_conversion/LICENSE"),
    ("ICU (a header)", None, "base/third_party/icu", "base/third_party/icu/LICENSE"),
    ("libc++", None, "third_party/libc++", "third_party/libc++/src/LICENSE.TXT"),
    ("libc++abi", None, "third_party/libc++abi", "third_party/libc++abi/src/LICENSE.TXT"),
    ("linux-syscall-support (a header)", "BSD-3-Clause", "third_party/lss", "header:third_party/lss/linux_syscall_support.h"),
    ("LLVM libc", None, "third_party/llvm-libc", "third_party/llvm-libc/src/LICENSE.TXT"),
    ("modp_b64", None, "third_party/modp_b64", "third_party/modp_b64/LICENSE"),
    ("Mozilla's URL parser", None, "url/third_party/mozilla", "url/third_party/mozilla/LICENSE.txt"),
    ("NSPR", None, "base/third_party/nspr", "base/third_party/nspr/LICENSE"),
    ("Perfetto", "Apache-2.0", "third_party/perfetto", "google:Perfetto"),
    ("Protocol Buffers", "BSD-3-Clause", "third_party/protobuf", "google:Protocol Buffers"),
    ("utf8_range", "MIT", "third_party/protobuf/third_party/utf8_range", "third_party/protobuf/third_party/utf8_range/LICENSE"),
    ("QUICHE", None, "net/third_party/quiche", "net/third_party/quiche/src/LICENSE"),
    ("simdutf", None, "third_party/simdutf", "third_party/simdutf/LICENSE"),
    ("SuperFastHash", None, "base/third_party/superfasthash", "base/third_party/superfasthash/LICENSE"),
    ("symbolize (glog)", None, "base/third_party/symbolize", "base/third_party/symbolize/LICENSE"),
    ("URI template parser", None, "net/third_party/uri_template", "net/third_party/uri_template/LICENSE"),
    ("xdg-user-dirs", None, "base/third_party/xdg_user_dirs", "base/third_party/xdg_user_dirs/LICENSE"),
    ("zlib", None, "third_party/zlib", "third_party/zlib/LICENSE"),
    ("Zstandard", None, "third_party/zstd", "third_party/zstd/src/LICENSE"),
)
GENERATED = (".pb.o", ".pbzero.o", ".gen.o")
RULE = "=" * 78


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True).stdout.decode("utf-8")


def sections(text):
    """Google's file: a line of dashes, the name, a line of dashes, the licence."""
    found = {}
    parts = re.split(r"^-{20,}\n(.+)\n-{20,}\n", text, flags=re.M)
    for name, body in zip(parts[1::2], parts[2::2]):
        found.setdefault(name.strip(), body)
    return found


def comment(text):
    """The first comment of a header, without its stars."""
    body = text[text.index("/*") + 2:text.index("*/")]
    return "\n".join(re.sub(r"^ \*[ ]?", "", line) for line in body.split("---")[0].split("\n"))


APACHE = re.compile(r"[ \t]*Apache License\s+Version 2\.0, January 2004.*?END OF TERMS AND CONDITIONS[ \t]*\n", re.S)


def once(name, text, first):
    """The terms of the Apache License stand in the file one time: a licence with the same words points to them."""
    match = APACHE.search(text)
    if not match:
        return text
    words = " ".join(match.group().split()).replace("https://", "http://")
    if not first:
        first.extend((name, words))
        return text
    if words != first[1]:
        print(f"{name}: other words than in {first[0]}, its terms stay", file=sys.stderr)
        return text
    return text[:match.start()] + f"[the terms of the Apache License, Version 2.0, word for word as under {first[0]} above]\n" + text[match.end():]


def check(archive, files):
    sources = {}
    for path in files:
        stem, ext = os.path.splitext(os.path.basename(path))
        if ext in (".c", ".cc", ".cpp", ".S", ".asm", ".s"):
            sources.setdefault(stem, []).append(path)
    dirs = [d for p in PARTS for d in p[2].split()]

    def known(path):
        if "third_party/" not in path:
            return path.split("/")[0] in dirs
        return any(path.startswith(d + "/") for d in dirs if "third_party/" in d)

    objects = subprocess.run(["ar", "t", archive], check=True, capture_output=True, text=True).stdout.split()
    lost, generated = {}, 0
    for o in objects:
        stem = o.removesuffix(".o")
        paths = sources.get(stem) or sources.get(re.sub(r"-(linux|elf|x86_64|armx?)$", "", stem)) or []
        if not paths and o.endswith(GENERATED):
            generated += 1
        elif not any(known(p) for p in paths):
            lost[o] = paths or ["no source file of this name"]
    print(f"{archive}: {len(objects)} objects, {generated} of generated sources, {len(lost)} of parts that are not listed", file=sys.stderr)
    for o, paths in lost.items():
        print(f"  {o}: {' '.join(paths)}", file=sys.stderr)
    if lost or not objects:
        sys.exit(1)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--git")
    parser.add_argument("--google")
    parser.add_argument("--archive", action="append", default=[])
    options = parser.parse_args()
    with tempfile.TemporaryDirectory() as scratch:
        repo = options.git
        if not repo:
            repo = os.path.join(scratch, "naiveproxy.git")
            subprocess.run(["git", "init", "-q", "--bare", repo], check=True)
            git(repo, "remote", "add", "origin", NAIVEPROXY_URL)
            git(repo, "fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", NAIVEPROXY)
        files = [f.removeprefix("src/") for f in git(repo, "ls-tree", "-r", "--name-only", NAIVEPROXY).split("\n") if f.startswith("src/")]
        version = git(repo, "show", f"{NAIVEPROXY}:CHROMIUM_VERSION").strip()
        if version != CHROMIUM:
            sys.exit(f"the source is Chromium {version}, not {CHROMIUM}")
        google = open(options.google, "rb").read() if options.google else urllib.request.urlopen(GOOGLE_URL).read()
        if hashlib.sha256(google).hexdigest() != GOOGLE_SHA256:
            sys.exit("Google's LICENSE is another file than the one this list was made with")
        google = sections(google.decode("utf-8"))

        for archive in options.archive:
            check(archive, files)
        first, texts, licences, mpl = [], [], [], []
        for name, named, dirs, licence in PARTS:
            readme = dirs.split()[0] + "/README.chromium"
            if readme in files and not named:
                named = re.search(r"^License: *(.+)$", git(repo, "show", f"{NAIVEPROXY}:src/{readme}"), re.M).group(1).strip()
            if not named or not all(any(f.startswith(d + "/") for f in files) for d in dirs.split()):
                sys.exit(f"{name}: no licence is named, or not all of {dirs} is there")
            licences.append(f"  {name:34} {named}")
            if "MPL" in named:  # it asks to say where the source of its files is
                mpl.append(f"  {name}: {NAIVEPROXY_URL}/tree/{NAIVEPROXY}/src/{dirs}")
            if licence.startswith("google:"):
                text = google[licence[7:]]
                origin = f"{licence[7:]} in {GOOGLE_URL}"
            else:
                path = os.path.normpath("src/" + licence.removeprefix("header:"))
                text = git(repo, "show", f"{NAIVEPROXY}:{path}")
                origin = path
                if licence.startswith("header:"):
                    text = comment(text)
            texts.append(f"{RULE}\n{name}\nLicence: {named}\nTaken from: {origin}\n{RULE}\n\n{once(name, text, first).strip(chr(10))}\n")

    source = f"{NAIVEPROXY_URL}/tree/{NAIVEPROXY}"
    print(f"""podkop-engine-full: the copyright notices and licences of cronet

/usr/bin/sing-box of this package contains cronet, the network code of Chromium {CHROMIUM}: the static library
libcronet.a of the Go modules github.com/sagernet/cronet-go/lib/linux_*_musl {LIBRARY},
which NaiveProxy uses. sing-box and cronet-go are under the GPL-3.0-or-later. The library is built from
{source}
(Chromium's sources, reduced and changed for NaiveProxy). This file has the notices of Chromium and of the parts of other
authors in the library, as they stand in that source, and for {", ".join(p[0] for p in PARTS if p[3].startswith("google:"))}, whose
files it leaves out, as Google gives them with Cronet {CHROMIUM}. scripts/cronet-license.py of podkop-engine writes it.

The source of the files under the Mozilla Public License, as they were compiled:""")
    print("\n".join(mpl))
    print("\nThe parts, and their licences by the README.chromium of each, or by the text below:")
    print("\n".join(licences) + "\n")
    print("\n\n".join(texts), end="")


main()
