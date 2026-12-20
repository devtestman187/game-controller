#!/usr/bin/env python3
"""Build the iOS engine package for the Godot trial from the official export templates.

Input: the export templates .tpz (a zip) holding templates/ios.zip. Output: one zip with exactly three
xcframeworks (libgodot.ios.release, MoltenVK, AccessKit), each reduced to the device slice ios-arm64 only.
The app is built with `flutter build ios --release --no-codesign`, device only, so the simulator slice
is dropped on purpose and there is no simulator support here.

libgodot.a loses the one member that defines _main (the Swift app-start object). The check then makes
sure that _main is defined by nothing else, and that no remaining member of the three libraries needs a
symbol that only the removed member defined. The symbol table of libgodot.a is rebuilt.

A symbol counts as global when its N_EXT bit is set. Hidden-visibility symbols (N_PEXT, "private extern")
are included: they are still linkable between objects, so the table must list them and the removed-member
check must see them. Non-external locals and undefined references are not listed.

Stdlib only (Python 3). Usage:
    python tools/godot-ios-engine.py --templates <x.tpz> --out <engine.zip> [--split-dir <dir>]
"""
import argparse
import hashlib
import io
import os
import plistlib
import struct
import sys
import zipfile

SLICE = 'ios-arm64'
GODOT_XC = 'libgodot.ios.release.xcframework'
XCFRAMEWORKS = [
    (GODOT_XC, 'libgodot.a'),
    ('MoltenVK.xcframework', 'libMoltenVK.a'),
    ('AccessKit.xcframework', 'libaccesskit.a'),
]
SYMDEF_NAMES = {'__.SYMDEF', '__.SYMDEF SORTED', '__.SYMDEF_64', '__.SYMDEF_64 SORTED'}
MACHO64_MAGIC = 0xFEEDFACF
LC_SYMTAB = 2
WARN_BYTES = 50 * 1024 * 1024
MAX_BYTES = 100 * 1024 * 1024
SPLIT_MAX_BYTES = 90 * 1024 * 1024
ZIP_DATE = (1980, 1, 1, 0, 0, 0)


class ToolError(Exception):
    pass


class Member:
    """One ar member. header and body are copied byte for byte when the archive is rebuilt."""

    def __init__(self, name, offset, header, body, obj):
        self.name = name        # real name (the #1/N name is read from the data)
        self.offset = offset    # file offset of the 60-byte header in the source archive
        self.header = header    # the raw 60 bytes
        self.body = body        # the raw data, including the #1/N name bytes
        self.obj = obj          # the data after the name (the object file itself)
        self.macho = None       # MachO, filled in for object members


class MachO:
    """Global symbols of one object: defs are defined and global (private externs included),
    undefs are the references (nlist entries with type 0 and value 0)."""

    def __init__(self, defs, undefs):
        self.defs = defs
        self.undefs = undefs


def read_ar(data):
    """Split a BSD ar archive into members. A #1/N name means the real name is the first N bytes of
    the data (NUL padded). Members start on even offsets; odd sizes carry one padding byte."""
    if data[:8] != b'!<arch>\n':
        raise ToolError('not an ar archive (missing !<arch> magic)')
    members = []
    off = 8
    while off < len(data):
        if off + 60 > len(data):
            raise ToolError(f'truncated ar header at offset {off}')
        header = data[off:off + 60]
        if header[58:60] != b'`\n':
            raise ToolError(f'bad ar header end marker at offset {off}')
        try:
            size = int(header[48:58].strip())
        except ValueError:
            raise ToolError(f'bad ar member size at offset {off}')
        body = data[off + 60:off + 60 + size]
        if len(body) != size:
            raise ToolError(f'truncated ar member at offset {off}')
        name_field = header[:16]
        if name_field.startswith(b'#1/'):
            n = int(name_field[3:].strip())
            name = body[:n].rstrip(b'\0').decode('latin-1')
            obj = body[n:]
        else:
            name = name_field.rstrip(b' ').decode('latin-1')
            obj = body
        members.append(Member(name, off, header, body, obj))
        off += 60 + size + (size & 1)
    return members


def _cstr(obj, start, limit, label):
    end = obj.find(b'\0', start, limit)
    if end < 0:
        raise ToolError(f'member {label}: symbol name is not terminated')
    return obj[start:end].decode('latin-1')


def _need(obj, off, n, label):
    if off + n > len(obj):
        raise ToolError(f'member {label} is truncated')


def macho_symbols(obj, label):
    """Read the LC_SYMTAB of a 64-bit little-endian Mach-O object (no sections needed).
    Stab entries (n_type & 0xe0) are skipped. Type bits: 0 = undefined (a reference when n_value is 0,
    a common symbol when not), 0x0e = defined in a section, 0x02 = absolute. Global = n_type & 0x01 (N_EXT),
    whether or not N_PEXT (0x10) is set, so private externs count. A member that is not 64-bit Mach-O is an
    error naming it."""
    if len(obj) < 32 or struct.unpack_from('<I', obj, 0)[0] != MACHO64_MAGIC:
        raise ToolError(f'member {label} is not a 64-bit Mach-O object')
    ncmds = struct.unpack_from('<I', obj, 16)[0]
    p = 32
    symtab = None
    for _ in range(ncmds):
        _need(obj, p, 8, label)
        cmd, size = struct.unpack_from('<II', obj, p)
        if size < 8:
            raise ToolError(f'member {label}: bad load command size')
        _need(obj, p, size, label)
        if cmd == LC_SYMTAB:
            _need(obj, p + 8, 16, label)
            symtab = struct.unpack_from('<4I', obj, p + 8)
        p += size
    defs, undefs = set(), set()
    if symtab is None:
        return MachO(defs, undefs)
    symoff, nsyms, stroff, strsize = symtab
    _need(obj, symoff, 16 * nsyms, label)
    _need(obj, stroff, strsize, label)
    for i in range(nsyms):
        strx, ntype, _nsect, _desc, value = struct.unpack_from('<IBBHQ', obj, symoff + 16 * i)
        if ntype & 0xE0:
            continue
        if strx >= strsize:
            raise ToolError(f'member {label}: symbol name offset out of range')
        name = _cstr(obj, stroff + strx, stroff + strsize, label)
        if not name:
            continue
        t = ntype & 0x0E
        if t == 0 and value == 0:
            undefs.add(name)
        elif t in (0x0E, 0x02) or t == 0:
            if ntype & 0x01:
                defs.add(name)
    return MachO(defs, undefs)


def _ar_header(name16, size):
    return (name16.ljust(16) + b'0'.ljust(12) + b'0'.ljust(6) + b'0'.ljust(6) + b'0'.ljust(8)
            + str(size).encode().ljust(10) + b'`\n')


def build_archive(members, entries):
    """Write an ar archive: magic, a regenerated '__.SYMDEF SORTED' table first, then the kept members
    byte for byte in their original order. entries: sorted (symbol bytes, index into members)."""
    strings = b''.join(sym + b'\0' for sym, _ in entries)
    n = len(entries)
    # The string table is padded to a multiple of 8, as ranlib does. The table data is then 4 mod 8, so the
    # next header (8 + 60 + table_len) and every later one that was aligned in the source starts at 0 mod 8.
    pad = (-len(strings)) % 8
    table_len = 28 + 8 * n + len(strings) + pad
    offsets = []
    off = 8 + 60 + table_len
    for m in members:
        offsets.append(off)
        off += 60 + len(m.body) + (len(m.body) & 1)
    ranlib = b''
    string_off = 0
    for sym, idx in entries:
        ranlib += struct.pack('<II', string_off, offsets[idx])
        string_off += len(sym) + 1
    table = (b'__.SYMDEF SORTED'.ljust(20, b'\0') + struct.pack('<I', 8 * n) + ranlib
             + struct.pack('<I', len(strings) + pad) + strings + b'\0' * pad)
    out = [b'!<arch>\n', _ar_header(b'#1/20', len(table)), table]
    for m in members:
        out.append(m.header + m.body + (b'\n' if len(m.body) & 1 else b''))
    return b''.join(out)


def read_symdef(data):
    """Parse the symbol table of an archive built by build_archive. Returns (symbol, member name) pairs
    in table order. Used by the tests."""
    members = read_ar(data)
    by_offset = {m.offset: m.name for m in members}
    tables = [m for m in members if m.name == '__.SYMDEF SORTED']
    if len(tables) != 1:
        raise ToolError('expected exactly one symbol table')
    obj = tables[0].obj
    ranlib_bytes = struct.unpack_from('<I', obj, 0)[0]
    entries = [struct.unpack_from('<II', obj, 4 + 8 * i) for i in range(ranlib_bytes // 8)]
    str_bytes = struct.unpack_from('<I', obj, 4 + ranlib_bytes)[0]
    strs = obj[8 + ranlib_bytes:8 + ranlib_bytes + str_bytes]
    return [(strs[so:strs.index(b'\0', so)].decode('latin-1'), by_offset[mo]) for so, mo in entries]


def _object_members(members):
    return [m for m in members if m.name not in SYMDEF_NAMES]


def strip_main(lib_members, other_members):
    """Remove the one libgodot.a member that defines _main and rebuild the table.
    other_members: the member lists of the other archives (MoltenVK, AccessKit), copied as they are.
    Returns (new libgodot.a bytes, removed member name, number of table entries)."""
    lib_objs = _object_members(lib_members)
    other_objs = []
    for mem in other_members:
        other_objs.extend(_object_members(mem))
    for m in lib_objs + other_objs:
        m.macho = macho_symbols(m.obj, m.name)
    mains = [m for m in lib_objs if '_main' in m.macho.defs]
    if not mains:
        raise ToolError('no member of libgodot.a defines _main')
    if len(mains) > 1:
        raise ToolError('more than one member defines _main: ' + ', '.join(m.name for m in mains))
    removed = mains[0]
    kept = [m for m in lib_objs if m is not removed]
    remaining = kept + other_objs
    defined = set()
    for m in remaining:
        defined |= m.macho.defs
    if '_main' in defined:
        who = [m.name for m in remaining if '_main' in m.macho.defs]
        raise ToolError(f'_main is still defined after removing {removed.name}, by: ' + ', '.join(who))
    missing = set()
    for m in remaining:
        for u in m.macho.undefs:
            if u in removed.macho.defs and u not in defined:
                missing.add(u)
    if missing:
        names = sorted(missing)
        more = len(names) - 10
        shown = ', '.join(names[:10])
        if more > 0:
            shown += f' (and {more} more)'
        raise ToolError(f'removing {removed.name} leaves undefined symbols: {shown}')
    entries = []
    for idx, m in enumerate(kept):
        for sym in m.macho.defs:
            entries.append((sym.encode('latin-1'), idx))
    entries.sort()
    return build_archive(kept, entries), removed.name, len(entries)


def _slice_files(iosz, xc, lib):
    """The Info.plist and the ios-arm64 files of one xcframework inside ios.zip."""
    prefix = xc + '/'
    files = {}
    for name in iosz.namelist():
        if not name.startswith(prefix) or name.endswith('/'):
            continue
        rel = name[len(prefix):]
        if rel == 'Info.plist' or rel.startswith(SLICE + '/'):
            files[rel] = iosz.read(name)
    if 'Info.plist' not in files:
        raise ToolError(f'{xc}: no Info.plist in the template')
    if SLICE + '/' + lib not in files:
        raise ToolError(f'{xc}: no {SLICE}/{lib} in the template')
    return files


def _device_plist(data, xc):
    """Keep only the ios-arm64 entry of AvailableLibraries; every other key stays."""
    plist = plistlib.loads(data)
    keep = [x for x in plist.get('AvailableLibraries', []) if x.get('LibraryIdentifier') == SLICE]
    if not keep:
        raise ToolError(f'{xc}: no AvailableLibraries entry for {SLICE}')
    plist['AvailableLibraries'] = keep
    return plistlib.dumps(plist, fmt=plistlib.FMT_XML, sort_keys=True)


def _zip_bytes(files):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w') as zf:
        for path in sorted(files):
            zi = zipfile.ZipInfo(path, date_time=ZIP_DATE)
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = 0o644 << 16
            zi.create_system = 3
            zf.writestr(zi, files[path], compresslevel=9)
    return buf.getvalue()


def _split_zips(files):
    """One zip per xcframework: only its own files, same bytes and same zip rules as the main zip."""
    out = {}
    for xc, _lib in XCFRAMEWORKS:
        prefix = xc + '/'
        out[xc] = _zip_bytes({p: d for p, d in files.items() if p.startswith(prefix)})
    return out


def build_engine(templates_path, out_path, split_dir=None):
    """Write the engine zip to out_path, and with split_dir one zip per xcframework in that folder.
    Returns a dict with sha256, size, removed, symbols and split (name, sha256, size per split zip)."""
    with zipfile.ZipFile(templates_path) as tpz:
        try:
            ios_bytes = tpz.read('templates/ios.zip')
        except KeyError:
            raise ToolError('templates/ios.zip is not in the .tpz')
    iosz = zipfile.ZipFile(io.BytesIO(ios_bytes))
    files = {}
    godot_members = None
    others = []
    for xc, lib in XCFRAMEWORKS:
        found = _slice_files(iosz, xc, lib)
        for rel, data in found.items():
            if rel == 'Info.plist':
                files[f'{xc}/Info.plist'] = _device_plist(data, xc)
            else:
                files[f'{xc}/{rel}'] = data
        members = read_ar(found[SLICE + '/' + lib])
        if xc == GODOT_XC:
            godot_members = members
        else:
            others.append(members)
    new_godot, removed, symbols = strip_main(godot_members, others)
    files[f'{GODOT_XC}/{SLICE}/libgodot.a'] = new_godot
    data = _zip_bytes(files)
    if len(data) > MAX_BYTES:
        raise ToolError(f'engine zip is {len(data)} bytes, over the 100 MiB limit')
    if len(data) > WARN_BYTES:
        print(f'warning: engine zip is {len(data)} bytes, over 50 MiB', file=sys.stderr)
    split = []
    if split_dir is not None:
        split_data = _split_zips(files)
        for xc, zdata in split_data.items():
            if len(zdata) > SPLIT_MAX_BYTES:
                raise ToolError(f'split zip {xc}.zip is {len(zdata)} bytes, over the 90 MiB limit')
        os.makedirs(split_dir, exist_ok=True)
        for xc, zdata in split_data.items():
            name = xc + '.zip'
            with open(os.path.join(split_dir, name), 'wb') as f:
                f.write(zdata)
            split.append({'name': name, 'sha256': hashlib.sha256(zdata).hexdigest(), 'size': len(zdata)})
    with open(out_path, 'wb') as f:
        f.write(data)
    return {'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data),
            'removed': removed, 'symbols': symbols, 'split': split}


def main(argv):
    ap = argparse.ArgumentParser(description='Build the device-only Godot iOS engine zip.')
    ap.add_argument('--templates', required=True, help='the official export templates .tpz')
    ap.add_argument('--out', required=True, help='the output zip')
    ap.add_argument('--split-dir', default=None,
                    help='also write one zip per xcframework (<folder name>.zip) into this folder')
    args = ap.parse_args(argv)
    try:
        result = build_engine(args.templates, args.out, split_dir=args.split_dir)
    except ToolError as e:
        print(f'error: {e}', file=sys.stderr)
        return 1
    print(f"sha256 {result['sha256']}")
    print(f"size {result['size']}")
    print(f"removed member {result['removed']}")
    print(f"symbols {result['symbols']}")
    for s in result['split']:
        print(f"split {s['name']} {s['sha256']} {s['size']}")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
