#!/usr/bin/env python3
"""
verify_tar.py ARCHIVE MANIFEST LINKS - on the PC: check that a .tar.gz holds exactly what hpc1's manifest lists.

MANIFEST is sha256sum's output for every regular file (two spaces between hash and path); LINKS has one line per
symbolic link, "path<TAB>target". Every regular file in the archive is read and hashed; the set of files, each hash and
each link must agree. Prints one line beginning "VERIFY OK" and exits 0, or the differences and exits 1. Reads only.
"""
import hashlib, sys, tarfile

def main(arc, man, lnk):
    want = {}
    for l in open(man, encoding="utf-8", errors="surrogateescape"):
        l = l.rstrip("\n")
        if not l: continue
        if l.startswith("\\"): sys.exit("a manifest line has an escaped file name: %r" % l[:80])
        h, p = l.split("  ", 1); want[p] = h
    wantl = {}
    for l in open(lnk, encoding="utf-8", errors="surrogateescape"):
        l = l.rstrip("\n")
        if l: p, t = l.split("\t", 1); wantl[p] = t
    got, gotl, other, nbytes = {}, {}, [], 0
    with tarfile.open(arc, "r:gz") as tf:
        for m in tf:
            if m.isfile():
                f = tf.extractfile(m); h = hashlib.sha256()
                while True:
                    c = f.read(1 << 20)
                    if not c: break
                    h.update(c); nbytes += len(c)
                got[m.name] = h.hexdigest()
            elif m.islnk():
                got[m.name] = ("hardlink", m.linkname)
            elif m.issym():
                gotl[m.name] = m.linkname
            elif not m.isdir():
                other.append(m.name)
    for k, v in list(got.items()):
        if isinstance(v, tuple): got[k] = got.get(v[1]) if not isinstance(got.get(v[1]), tuple) else None
    bad = []
    for p in sorted(set(want) - set(got)): bad.append("in the manifest, not in the archive: %s" % p)
    for p in sorted(set(got) - set(want)): bad.append("in the archive, not in the manifest: %s" % p)
    for p in sorted(set(want) & set(got)):
        if want[p] != got[p]: bad.append("sha256 differs: %s" % p)
    for p in sorted(set(wantl) ^ set(gotl)): bad.append("link only on one side: %s" % p)
    for p in sorted(set(wantl) & set(gotl)):
        if wantl[p] != gotl[p]: bad.append("link target differs: %s" % p)
    for p in other: bad.append("neither file, folder nor link: %s" % p)
    if bad:
        print("VERIFY FAILED: %d difference(s)" % len(bad))
        for b in bad[:40]: print("  " + b)
        return 1
    print("VERIFY OK: %d files (%d MB unpacked) and %d links in the archive, each equal to hpc1's manifest" % (
        len(got), nbytes // 1000000, len(gotl)))
    return 0

if __name__ == "__main__":
    if len(sys.argv) != 4: sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
