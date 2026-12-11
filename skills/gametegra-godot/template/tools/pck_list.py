#!/usr/bin/env python3
"""Godot 4 .pck dosya listesini yazdirir (format 2 ve 3)."""
import struct
import sys


def read_list(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"GDPC":
        raise SystemExit("GDPC degil: " + path)
    fmt, vmaj, vmin, vpat = struct.unpack_from("<4I", data, 4)
    off = 20
    flags, = struct.unpack_from("<I", data, off); off += 4
    file_base, = struct.unpack_from("<Q", data, off); off += 8
    if fmt >= 3:
        dir_off, = struct.unpack_from("<Q", data, off); off += 8
        off = dir_off
    else:
        off += 16 * 4
    count, = struct.unpack_from("<I", data, off); off += 4
    out = []
    for _ in range(count):
        n, = struct.unpack_from("<I", data, off); off += 4
        name = data[off:off + n].rstrip(b"\0").decode(); off += n
        o, size = struct.unpack_from("<QQ", data, off); off += 16
        off += 16  # md5
        off += 4   # flags
        out.append((name, size))
    return (vmaj, vmin, vpat), out


if __name__ == "__main__":
    ver, files = read_list(sys.argv[1])
    print("godot %d.%d.%d, %d dosya" % (ver + (len(files),)))
    for n, s in files:
        print("%9d  %s" % (s, n))
