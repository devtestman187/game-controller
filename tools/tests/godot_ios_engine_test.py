#!/usr/bin/env python3
"""Tests tools/godot-ios-engine.py with tiny made-up Mach-O objects (stdlib unittest only).

Run through tools/tests/godot-ios-engine-test.sh, which prints PASS <case> / FAIL <case> per case
and exits 1 on any fail. Expected values are literals written from the brief, never from the tool.
"""
import contextlib
import hashlib
import importlib.util
import io
import os
import plistlib
import shutil
import struct
import tempfile
import unittest
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOL = os.path.join(ROOT, 'tools', 'godot-ios-engine.py')
SLICE = 'ios-arm64'
SIM = 'ios-arm64_x86_64-simulator'
GODOT_XC = 'libgodot.ios.release.xcframework'
XC_LIBS = [(GODOT_XC, 'libgodot.a'), ('MoltenVK.xcframework', 'libMoltenVK.a'),
           ('AccessKit.xcframework', 'libaccesskit.a')]
EMPTY = b'!<arch>\n'


def load_tool():
    spec = importlib.util.spec_from_file_location('godot_ios_engine', TOOL)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def macho_obj(syms):
    """A 64-bit little-endian Mach-O object. syms: (name, kind), kind 'def' (global, defined),
    'priv' (private extern, defined), 'local' (defined, not external) or 'undef'. No sections; one LC_SYMTAB."""
    strtab = bytearray(b'\0')
    nlist = b''
    for name, kind in syms:
        off = len(strtab)
        strtab += name.encode() + b'\0'
        ntype = {'def': 0x0F, 'priv': 0x1F, 'local': 0x0E, 'undef': 0x01}[kind]
        nsect = 0 if kind == 'undef' else 1
        nlist += struct.pack('<IBBHQ', off, ntype, nsect, 0, 0)
    symoff = 32 + 24
    stroff = symoff + len(nlist)
    head = struct.pack('<8I', 0xFEEDFACF, 0x0100000C, 0, 1, 1, 24, 0, 0)
    lc = struct.pack('<6I', 2, 24, symoff, len(syms), stroff, len(strtab))
    return head + lc + nlist + bytes(strtab)


def _hdr(name16, size):
    return (name16.ljust(16) + b'0'.ljust(12) + b'0'.ljust(6) + b'0'.ljust(6) + b'0'.ljust(8)
            + str(size).encode().ljust(10) + b'`\n')


def ar_member(name, obj):
    """A member with the BSD long-name form (#1/N), data padded to an even size."""
    nm = name.encode()
    body = nm + obj
    pad = b'\n' if len(body) % 2 else b''
    return _hdr(b'#1/%d' % len(nm), len(body)) + body + pad


def ar_plain(name, data):
    """A member with a plain 16-byte name field, e.g. an old symbol table."""
    pad = b'\n' if len(data) % 2 else b''
    return _hdr(name.encode(), len(data)) + data + pad


def ar_archive(*members):
    return b'!<arch>\n' + b''.join(members)


def make_tpz(path, godot_ar, molten_ar, access_ar):
    ios = io.BytesIO()
    with zipfile.ZipFile(ios, 'w') as z:
        z.writestr('dummy.cpp', b'// template glue\n')
        for (xc, lib), ar in zip(XC_LIBS, [godot_ar, molten_ar, access_ar]):
            plist = {
                'AvailableLibraries': [
                    {'LibraryIdentifier': SLICE, 'LibraryPath': lib,
                     'SupportedArchitectures': ['arm64'], 'SupportedPlatform': 'ios'},
                    {'LibraryIdentifier': SIM, 'LibraryPath': lib,
                     'SupportedArchitectures': ['arm64', 'x86_64'], 'SupportedPlatform': 'ios',
                     'SupportedPlatformVariant': 'simulator'},
                ],
                'CFBundlePackageType': 'XFWK',
                'XCFrameworkFormatVersion': '1.0',
            }
            z.writestr(xc + '/Info.plist', plistlib.dumps(plist))
            z.writestr(f'{xc}/{SLICE}/{lib}', ar)
            z.writestr(f'{xc}/{SIM}/{lib}', b'simulator slice')
    with zipfile.ZipFile(path, 'w') as t:
        t.writestr('templates/ios.zip', ios.getvalue())
    return path


class EngineTests(unittest.TestCase):
    def setUp(self):
        self.tool = load_tool()
        self.tmp = tempfile.mkdtemp(prefix='godot-ios-engine-test-')
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def run_strip(self, godot, molten=EMPTY, access=EMPTY):
        return self.tool.strip_main(self.tool.read_ar(godot),
                                    [self.tool.read_ar(molten), self.tool.read_ar(access)])

    def test_case1_removes_main_and_rebuilds_table(self):
        a = ar_member('a.o', macho_obj([('_main', 'def'), ('_helper_a', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def'), ('_bar', 'undef')]))
        c = ar_member('c.o', macho_obj([('_bar', 'def')]))
        old = ar_plain('__.SYMDEF SORTED', b'old table, must be replaced')
        out, removed, count = self.run_strip(ar_archive(old, a, b, c))
        self.assertEqual(removed, 'a.o')
        self.assertEqual(count, 2)
        self.assertEqual([m.name for m in self.tool.read_ar(out)], ['__.SYMDEF SORTED', 'b.o', 'c.o'])
        self.assertIn(b, out)
        self.assertIn(c, out)
        self.assertNotIn(a, out)
        self.assertNotIn(b'old table', out)
        self.assertLess(out.index(b), out.index(c))
        self.assertEqual(self.tool.read_symdef(out), [('_bar', 'c.o'), ('_foo', 'b.o')])
        # raw layout, read without the tool's parser
        self.assertEqual(out[:8], b'!<arch>\n')
        self.assertEqual(out[8:24], b'#1/20'.ljust(16))
        size = int(out[56:66])
        body = out[68:68 + size]
        self.assertEqual(len(body) % 8, 4)  # so that the next header starts at 0 mod 8 (see test_case9)
        self.assertEqual(body[:20], b'__.SYMDEF SORTED'.ljust(20, b'\0'))
        self.assertEqual(struct.unpack_from('<I', body, 20)[0], 16)
        entries = [struct.unpack_from('<II', body, 24 + 8 * i) for i in range(2)]
        self.assertEqual(struct.unpack_from('<I', body, 40)[0], 16)  # 12 bytes of names padded to 16
        strs = body[44:44 + 12]
        self.assertEqual([strs[so:strs.index(b'\0', so)] for so, _ in entries], [b'_bar', b'_foo'])
        self.assertEqual(entries[0][0], 0)
        self.assertEqual(entries[1][0], 5)
        self.assertEqual(out[entries[0][1] + 60:entries[0][1] + 63], b'c.o')
        self.assertEqual(out[entries[1][1] + 60:entries[1][1] + 63], b'b.o')

    def test_case2_main_must_be_defined_exactly_once(self):
        none = ar_archive(ar_member('b.o', macho_obj([('_foo', 'def')])))
        with self.assertRaisesRegex(self.tool.ToolError, '_main'):
            self.run_strip(none)
        two = ar_archive(ar_member('a.o', macho_obj([('_main', 'def')])),
                         ar_member('b.o', macho_obj([('_main', 'def')])))
        with self.assertRaisesRegex(self.tool.ToolError, 'more than one'):
            self.run_strip(two)

    def test_case3_reference_only_the_removed_member_defined_fails(self):
        a = ar_member('a.o', macho_obj([('_main', 'def'), ('_helper_a', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def'), ('_helper_a', 'undef')]))
        with self.assertRaises(self.tool.ToolError) as cm:
            self.run_strip(ar_archive(a, b))
        self.assertIn('_helper_a', str(cm.exception))
        c = ar_member('c.o', macho_obj([('_helper_a', 'def')]))
        out, removed, _ = self.run_strip(ar_archive(a, b, c))
        self.assertEqual(removed, 'a.o')

    def test_case4_moltenvk_reference_to_removed_symbol_fails(self):
        a = ar_member('a.o', macho_obj([('_main', 'def'), ('_helper_a', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def')]))
        molten = ar_archive(ar_member('mvk.o', macho_obj([('_mvk_init', 'def'), ('_helper_a', 'undef')])))
        with self.assertRaises(self.tool.ToolError) as cm:
            self.run_strip(ar_archive(a, b), molten)
        self.assertIn('_helper_a', str(cm.exception))

    def test_case5_main_left_in_accesskit_fails(self):
        a = ar_member('a.o', macho_obj([('_main', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def')]))
        access = ar_archive(ar_member('ak.o', macho_obj([('_main', 'def')])))
        with self.assertRaises(self.tool.ToolError) as cm:
            self.run_strip(ar_archive(a, b), EMPTY, access)
        self.assertIn('still defined', str(cm.exception))
        self.assertIn('_main', str(cm.exception))

    def test_case6_output_zip_shape_and_reproducible(self):
        a = ar_member('a.o', macho_obj([('_main', 'def'), ('_helper_a', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def'), ('_bar', 'undef')]))
        c = ar_member('c.o', macho_obj([('_bar', 'def')]))
        molten = ar_archive(ar_member('mvk.o', macho_obj([('_mvk_init', 'def')])))
        access = ar_archive(ar_member('ak.o', macho_obj([('_ak_init', 'def')])))
        tpz = make_tpz(os.path.join(self.tmp, 'x.tpz'), ar_archive(a, b, c), molten, access)
        out1 = os.path.join(self.tmp, 'one.zip')
        out2 = os.path.join(self.tmp, 'two.zip')
        summary = self.tool.build_engine(tpz, out1)
        self.tool.build_engine(tpz, out2)
        with open(out1, 'rb') as f:
            data1 = f.read()
        with open(out2, 'rb') as f:
            data2 = f.read()
        self.assertEqual(hashlib.sha256(data1).hexdigest(), hashlib.sha256(data2).hexdigest())
        self.assertEqual(hashlib.sha256(data1).hexdigest(), summary['sha256'])
        self.assertEqual(summary['removed'], 'a.o')
        self.assertEqual(summary['symbols'], 2)
        with zipfile.ZipFile(out1) as z:
            infos = z.infolist()
            names = [i.filename for i in infos]
            self.assertEqual(names, [
                'AccessKit.xcframework/Info.plist',
                'AccessKit.xcframework/ios-arm64/libaccesskit.a',
                'MoltenVK.xcframework/Info.plist',
                'MoltenVK.xcframework/ios-arm64/libMoltenVK.a',
                'libgodot.ios.release.xcframework/Info.plist',
                'libgodot.ios.release.xcframework/ios-arm64/libgodot.a',
            ])
            for i in infos:
                self.assertEqual(i.date_time, (1980, 1, 1, 0, 0, 0))
                self.assertEqual(i.external_attr >> 16, 0o644)
                self.assertEqual(i.create_system, 3)
                self.assertEqual(i.compress_type, zipfile.ZIP_DEFLATED)
            for xc, _lib in XC_LIBS:
                plist = plistlib.loads(z.read(xc + '/Info.plist'))
                self.assertEqual([x['LibraryIdentifier'] for x in plist['AvailableLibraries']], [SLICE])
                self.assertEqual(plist['CFBundlePackageType'], 'XFWK')
            self.assertFalse(any(SIM in n for n in names))
            godot_out = self.tool.read_ar(z.read(GODOT_XC + '/' + SLICE + '/libgodot.a'))
            self.assertEqual([m.name for m in godot_out], ['__.SYMDEF SORTED', 'b.o', 'c.o'])

    def test_case7_private_extern_listed_local_and_undefined_left_out_and_non_macho_named(self):
        # hidden-visibility (private extern, N_EXT|N_PEXT) symbols are linkable between objects, so they
        # are listed; a non-external local (bit 0x01 clear) and an undefined reference are not.
        a = ar_member('a.o', macho_obj([('_main', 'def')]))
        b = ar_member('b.o', macho_obj([('_pub', 'def'), ('_priv', 'priv'), ('_loc', 'local'),
                                        ('_undef_ref', 'undef')]))
        out, _removed, count = self.run_strip(ar_archive(a, b))
        self.assertEqual(self.tool.read_symdef(out), [('_priv', 'b.o'), ('_pub', 'b.o')])
        self.assertEqual(count, 2)
        junk = ar_member('junk.o', b'this is not a mach-o object, just text.')
        with self.assertRaises(self.tool.ToolError) as cm:
            self.run_strip(ar_archive(a, junk))
        self.assertIn('junk.o', str(cm.exception))

    def test_case8_split_zips_one_per_xcframework(self):
        a = ar_member('a.o', macho_obj([('_main', 'def'), ('_helper_a', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def'), ('_bar', 'undef')]))
        c = ar_member('c.o', macho_obj([('_bar', 'def')]))
        molten = ar_archive(ar_member('mvk.o', macho_obj([('_mvk_init', 'def')])))
        access = ar_archive(ar_member('ak.o', macho_obj([('_ak_init', 'def')])))
        tpz = make_tpz(os.path.join(self.tmp, 'x.tpz'), ar_archive(a, b, c), molten, access)
        main_zip = os.path.join(self.tmp, 'engine.zip')
        split1 = os.path.join(self.tmp, 'split1')
        split2 = os.path.join(self.tmp, 'split2')
        summary = self.tool.build_engine(tpz, main_zip, split_dir=split1)
        self.tool.build_engine(tpz, os.path.join(self.tmp, 'engine2.zip'), split_dir=split2)
        self.assertEqual(sorted(x['name'] for x in summary['split']), [
            'AccessKit.xcframework.zip',
            'MoltenVK.xcframework.zip',
            'libgodot.ios.release.xcframework.zip',
        ])
        expected = {
            'libgodot.ios.release.xcframework': ['libgodot.ios.release.xcframework/Info.plist',
                                                 'libgodot.ios.release.xcframework/ios-arm64/libgodot.a'],
            'MoltenVK.xcframework': ['MoltenVK.xcframework/Info.plist',
                                     'MoltenVK.xcframework/ios-arm64/libMoltenVK.a'],
            'AccessKit.xcframework': ['AccessKit.xcframework/Info.plist',
                                      'AccessKit.xcframework/ios-arm64/libaccesskit.a'],
        }
        with zipfile.ZipFile(main_zip) as zm:
            main_bytes = {i.filename: zm.read(i.filename) for i in zm.infolist()}
        for xc, _lib in XC_LIBS:
            name = xc + '.zip'
            with open(os.path.join(split1, name), 'rb') as f:
                d1 = f.read()
            with open(os.path.join(split2, name), 'rb') as f:
                d2 = f.read()
            self.assertEqual(hashlib.sha256(d1).hexdigest(), hashlib.sha256(d2).hexdigest())
            entry = [x for x in summary['split'] if x['name'] == name][0]
            self.assertEqual(entry['sha256'], hashlib.sha256(d1).hexdigest())
            self.assertEqual(entry['size'], len(d1))
            with zipfile.ZipFile(io.BytesIO(d1)) as z:
                infos = z.infolist()
                self.assertEqual([i.filename for i in infos], expected[xc])
                for i in infos:
                    self.assertEqual(i.date_time, (1980, 1, 1, 0, 0, 0))
                    self.assertEqual(i.external_attr >> 16, 0o644)
                    self.assertEqual(i.create_system, 3)
                    self.assertEqual(z.read(i.filename), main_bytes[i.filename])
                plist = plistlib.loads(z.read(xc + '/Info.plist'))
                self.assertEqual([x['LibraryIdentifier'] for x in plist['AvailableLibraries']], [SLICE])


    def test_case9_every_member_header_starts_at_0_mod_8(self):
        # Apple's ld wants 8-byte aligned members. Input members here are aligned (header 60 + body is a
        # multiple of 8, as ranlib writes them); the rebuilt archive must keep every header at 0 mod 8,
        # for any number of table entries and any string length.
        def aligned(name, obj):
            n = len(name)
            while (n + len(obj)) % 8 != 4:
                n += 1
            return _hdr(b'#1/%d' % n, n + len(obj)) + name.encode().ljust(n, b'\0') + obj
        for extra in range(0, 5):
            syms = [('_s%d' % i, 'def') for i in range(extra)] + [('_x' * (extra + 1), 'def')]
            a = aligned('a.o', macho_obj([('_main', 'def')]))
            b = aligned('b.o', macho_obj(syms))
            c = aligned('c.o', macho_obj([('_c', 'def')]))
            out, _removed, _count = self.run_strip(ar_archive(a, b, c))
            members = self.tool.read_ar(out)
            self.assertEqual([m.name for m in members], ['__.SYMDEF SORTED', 'b.o', 'c.o'])
            self.assertEqual([m.offset % 8 for m in members], [0, 0, 0], 'extra=%d' % extra)

    def test_case10_size_limits_warn_and_fail(self):
        a = ar_member('a.o', macho_obj([('_main', 'def')]))
        b = ar_member('b.o', macho_obj([('_foo', 'def')]))
        tpz = make_tpz(os.path.join(self.tmp, 'x.tpz'), ar_archive(a, b), EMPTY, EMPTY)
        out = os.path.join(self.tmp, 'o.zip')
        size = self.tool.build_engine(tpz, out)['size']
        self.assertGreater(size, 100)
        # the real limits are 50 MiB (warning) and 100 MiB (error)
        self.assertEqual(self.tool.WARN_BYTES, 50 * 1024 * 1024)
        self.assertEqual(self.tool.MAX_BYTES, 100 * 1024 * 1024)
        saved = (self.tool.WARN_BYTES, self.tool.MAX_BYTES)
        self.addCleanup(lambda: (setattr(self.tool, 'WARN_BYTES', saved[0]),
                                 setattr(self.tool, 'MAX_BYTES', saved[1])))
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.tool.build_engine(tpz, out)
        self.assertEqual(err.getvalue(), '')
        self.tool.WARN_BYTES = size - 1
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.tool.build_engine(tpz, out)
        self.assertIn('warning', err.getvalue())
        self.assertIn('50 MiB', err.getvalue())
        self.tool.MAX_BYTES = size - 1
        with self.assertRaisesRegex(self.tool.ToolError, '100 MiB'):
            self.tool.build_engine(tpz, os.path.join(self.tmp, 'o2.zip'))
        self.assertFalse(os.path.exists(os.path.join(self.tmp, 'o2.zip')))


def main():
    suite = unittest.TestLoader().loadTestsFromTestCase(EngineTests)
    fails = 0
    for test in suite:
        res = unittest.TestResult()
        test.run(res)
        label = test.id().rsplit('.', 1)[-1]
        bad = res.errors + res.failures
        if bad:
            fails += 1
            print('FAIL ' + label)
            for _, tb in bad:
                print(tb)
        else:
            print('PASS ' + label)
    return 1 if fails else 0


if __name__ == '__main__':
    raise SystemExit(main())
