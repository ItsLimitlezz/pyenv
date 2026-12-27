"""Print a Markdown table of what different Pythons find and load.

usage: compare.py libraries|names|packages NAME=PYTHON...
"""
import subprocess
import sys

FIND = """
import ctypes, ctypes.util, sys
path = ctypes.util.find_library(sys.argv[1])
print(path)
sys.stdout.flush()
ctypes.CDLL(path)
"""
LOAD = """
import ctypes, sys
ctypes.CDLL(sys.argv[1])
print("loaded")
"""
TABLES = {
    "libraries": [
        ("`sys.version`", "import sys; print(' '.join(sys.version.split()))"),
        ("search path", "from ctypes.macholib import dyld; print(', '.join(dyld.DEFAULT_LIBRARY_FALLBACK))"),
    ] + [("`%s`" % name, FIND, name) for name in (
        # not a part of MacOS
        "magic", "gdal", "geos_c", "MagickWand-7.Q16HDRI", "zbar", "opus", "gobject-2.0", "enchant-2", "usb-1.0",
        # a part of MacOS
        "crypto", "c", "z", "sqlite3", "ncurses", "curl", "xml2", "iconv",
    )],
    # loading by file name, without find_library()
    "names": [("`%s`" % name, LOAD, name) for name in (
        "libzbar.dylib", "libmagic.dylib", "libopus.dylib", "libgobject-2.0.0.dylib", "libpango-1.0.dylib",
    )],
    "packages": [
        ("GeoDjango", "from django.contrib.gis.geos import Point; print(Point(1, 2).wkt)"),
        ("Wand", "from wand.version import MAGICK_VERSION; print(MAGICK_VERSION)"),
        ("pyzbar", "import pyzbar.pyzbar; print('imported')"),
        ("discord.py voice", "from discord import opus; print(opus.Encoder())"),
        ("WeasyPrint", "import weasyprint; print(weasyprint.HTML(string='<p>Hi').write_pdf()[:8])"),
        ("python-magic", "import magic; print(magic.from_buffer(b'%PDF-1.4'))"),
        ("pyenchant", "import enchant; print(enchant.get_enchant_version())"),
        ("pyusb", "from usb.backend import libusb1; print(libusb1.get_backend())"),
    ],
}


def last_line(text):
    return text.strip().split("\n")[-1][:170].replace("|", "/")


def result(python, code, *args):
    p = subprocess.run([python, "-c", code, *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                       universal_newlines=True, timeout=120)
    if p.returncode == 0:
        return last_line(p.stdout)
    return "%s **fails (%d):** %s" % (last_line(p.stdout), p.returncode, last_line(p.stderr))


rows = TABLES[sys.argv[1]]
names, pythons = zip(*(arg.split("=", 1) for arg in sys.argv[2:]))
print("| | %s |" % " | ".join(names))
print("|---" * (len(names) + 1) + "|")
for label, *command in rows:
    print("| %s | %s |" % (label, " | ".join(result(python, *command) for python in pythons)))
print()
