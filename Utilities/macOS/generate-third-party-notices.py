#!/usr/bin/env python3
"""Writes Docs/macOS/ThirdPartyNotices.txt, the licence notices that ship inside the macOS app bundle.

Run it again whenever a dependency is added, removed or updated, and commit the result. The build itself doesn't
need Python: it installs the generated file, plus every licence file the downloaded dependencies bring along (see
cmake/ncine_installation.cmake), so components whose copyright holder isn't recorded here are covered by their own
licence file at the exact version that was built.

Copyright lines are taken from the sources in this repository. Where the repository has none, the entry says where
the component's own licence file is instead of a line written from memory.
"""
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LICENSES = os.path.join(ROOT, "Docs", "macOS", "Licenses")
OUTPUT = os.path.join(ROOT, "Docs", "macOS", "ThirdPartyNotices.txt")

# Short licences are printed in full with each component, long ones once at the end
LONG_LICENSES = {"Apache-2.0", "LGPL-2.0-or-later", "LGPL-2.1-only", "MPL-2.0", "OFL-1.1"}

APP, FRAMEWORK, OPTIONAL, TOOLS = "compiled into the app", "framework in Contents/Frameworks", "only in builds that enable it", "not in the app (build tools only)"

# name, source, SPDX id, copyright (None: see the component's own licence file), in-tree licence file, where it's used
COMPONENTS = [
	("Corrade (parts)", "https://github.com/mosra/corrade", "MIT",
		"Copyright (c) 2007-2024 Vladimír Vondruš <mosra@centrum.cz> and contributors", None, APP),
	("nCine (parts)", "https://github.com/nCine/nCine", "MIT", None, None, APP),
	("Quill (parts)", "https://github.com/odygrd/quill", "MIT",
		"Copyright (c) 2020-2024 Odysseas Georgoudis & contributors", None, APP),
	("xxHash", "https://github.com/Cyan4973/xxHash", "BSD-2-Clause", "Copyright (C) 2012-2023 Yann Collet", None, APP),
	("jsoncpp", "https://github.com/open-source-parsers/jsoncpp", "MIT",
		"Copyright 2007-2010 Baptiste Lepilleur and The JsonCpp Authors", None, APP),
	("The Parallel Hashmap", "https://github.com/greg7mdp/parallel-hashmap", "Apache-2.0",
		"Copyright (c) 2019, Gregory Popovitch - greg7mdp@gmail.com", None, APP),
	("Pattern-defeating quicksort", "https://github.com/orlp/pdqsort", "Zlib", "Copyright (c) 2021 Orson Peters", None, APP),
	("AngelScript", "https://www.angelcode.com/angelscript/", "Zlib", None,
		"Sources/Dependencies/angelscript/LICENSE.md", APP),
	("ENet", "https://github.com/lsalzman/enet", "MIT", "Copyright (c) 2002-2016 Lee Salzman", None, APP),
	("IXWebSocket", "https://github.com/machinezone/IXWebSocket", "BSD-3-Clause",
		"Copyright (c) 2017-2018 Machine Zone, Inc. All rights reserved.", None, APP),
	("WebSocket++ (part of IXWebSocket)", "https://github.com/zaphoyd/websocketpp", "BSD-3-Clause",
		"Copyright (c) 2015, Peter Thorson. All rights reserved.", None, APP),
	("libretro API header", "https://github.com/libretro/RetroArch", "MIT",
		"Copyright (C) 2010-2024 The RetroArch team", None, APP),
	("LZ4 1.10.0", "https://github.com/lz4/lz4", "BSD-2-Clause", None, None, APP),
	("libopenmpt 0.7.1", "https://lib.openmpt.org/libopenmpt/", "BSD-3-Clause", None, None, APP),
	("metal-cpp", "https://developer.apple.com/metal/cpp/", "Apache-2.0", None, None, APP + " (Metal builds)"),
	("SDL2", "https://www.libsdl.org/", "Zlib", "Copyright (C) 1997-2026 Sam Lantinga <slouken@libsdl.org>", None, FRAMEWORK),
	("OpenAL Soft", "https://github.com/kcat/openal-soft", "LGPL-2.0-or-later", None, None, FRAMEWORK),
	("libmpg123", "https://www.mpg123.de/", "LGPL-2.1-only", None, None, FRAMEWORK),
	("zlib", "https://www.zlib.net/", "Zlib", "(C) 1995-2026 Jean-loup Gailly and Mark Adler", None, FRAMEWORK),
	("GLFW", "https://www.glfw.org/", None, None, None, "only in GLFW builds"),
	("GLEW", "https://glew.sourceforge.net/", None, None, None, "only in OpenGL builds"),
	("libvorbis and libogg", "https://github.com/xiph/vorbis", "BSD-3-Clause", None, None, OPTIONAL),
	("libwebp", "https://github.com/webmproject/libwebp", "BSD-3-Clause", None, None, OPTIONAL),
	("Dear ImGui", "https://github.com/ocornut/imgui", "MIT", None, None, OPTIONAL + " (level editor)"),
	("stb_truetype", "https://github.com/nothings/stb", "MIT", "Copyright (c) 2017 Sean Barrett", None,
		OPTIONAL + " (level editor); also available as public domain"),
	("Roboto font", "https://github.com/googlefonts/roboto-classic", "OFL-1.1", None, None, OPTIONAL + " (level editor)"),
	("libxm", "https://github.com/Artefact2/libxm", "WTFPL", "Author: Romain \"Artefact2\" Dalmaso <artefact2@gmail.com>",
		None, TOOLS),
	("ulc-codec and libfourier", "https://github.com/Aikku93/ulc-codec", "Unlicense", None,
		"Sources/Dependencies/ulc/LICENSE", TOOLS),
	("VADPCM", "https://github.com/depp/vadpcm", "MPL-2.0", None, "Sources/Dependencies/vadpcm/LICENSE.txt", TOOLS),
]

HEADER = """Jazz² Resurrection for macOS - third-party notices
===================================================

Jazz² Resurrection is free software, licensed under the GNU General Public License v3.0 (LICENSE.txt next to this
file). Its complete source code is available at https://github.com/deathkiller/jazz2-native

The original Jazz Jackrabbit 2 game files are not included and are not covered by any licence below. Jazz
Jackrabbit is a trademark of its respective owner. This project is not affiliated with or endorsed by it.

The components below are included in the app or used to build it. The licence files of LZ4 and libopenmpt, which
are compiled from source, are copied into the "Licenses" folder next to this file from the exact versions built.
OpenAL Soft and libmpg123 are covered by the LGPL texts at the end of this file; their copyright notices are at the
source addresses given. Where another entry has no copyright line, see its source address. libcurl is used from
macOS itself and isn't included.

Frameworks in Contents/Frameworks can be replaced with other builds of the same library, as the LGPL requires.
Write to the address of the source repository above for the source code of the LGPL components as they were built.

"""


def read(path):
	with open(path, encoding="utf-8") as f:
		return f.read().strip("\n")


def short_text(spdx, copyright):
	text = read(os.path.join(LICENSES, spdx + ".txt"))
	lines = text.split("\n")
	for i, line in enumerate(lines):
		if "<copyright holders>" in line or "<owner>" in line:
			if copyright:
				lines[i] = copyright
			else:
				del lines[i]
			return "\n".join(lines)
	# zlib, WTFPL and the Unlicense carry no placeholder; the holder goes on top
	return (copyright + "\n\n" + text) if copyright else text


def main():
	out = [HEADER]
	out.append("Summary\n-------\n")
	width = max(len(c[0]) for c in COMPONENTS)
	for name, url, spdx, _, _, used in COMPONENTS:
		out.append(f"{name.ljust(width)}  {(spdx or 'see source').ljust(17)}  {used}")
	out.append("")

	long_used = []
	for name, url, spdx, copyright, local, used in COMPONENTS:
		out.append("\n" + "=" * 118)
		out.append(f"{name}\n{url}\nLicence: {spdx or 'see the licence file in Licenses/'}\nUsed: {used}\n")
		if local:
			out.append(read(os.path.join(ROOT, local)))
		elif spdx is None:
			out.append("Not used by the standard macOS build (SDL2 with Metal). Its licence is at the source address above.")
		elif spdx in LONG_LICENSES:
			out.append((copyright + "\n\n" if copyright else "") +
				f"Licensed under {spdx}, the full text is at the end of this file.")
			if spdx not in long_used:
				long_used.append(spdx)
		else:
			out.append(short_text(spdx, copyright))

	for spdx in long_used:
		out.append("\n" + "=" * 118)
		out.append(f"Full text of {spdx}\n")
		out.append(read(os.path.join(LICENSES, spdx + ".txt")))

	with open(OUTPUT, "w", encoding="utf-8", newline="\n") as f:
		f.write("\n".join(out) + "\n")
	print(f"Wrote {os.path.relpath(OUTPUT, ROOT)}: {len(COMPONENTS)} components, full texts of {', '.join(long_used)}")


if __name__ == "__main__":
	sys.exit(main())
