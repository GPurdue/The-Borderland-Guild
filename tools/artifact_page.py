#!/usr/bin/env python3
"""Makes the claude.ai artifact version of web/play.html.

The artifact host serves files without query strings, so this drops the
cache-busting hash and the ?v= suffix. Usage:
  python3 tools/artifact_page.py web/play.html export/site/borderland-guild.html
"""
import re, sys

src, dst = sys.argv[1], sys.argv[2]
html = open(src).read()
html, n1 = re.subn(r", hash: '[0-9a-f]*'", "", html)
old = re.compile(
    r"    // The size in the address makes each new build fetch fresh files, not cached old ones\.\n"
    r"    const target = url\.replace\(name, f\.src\);\n"
    r"    return realFetch\(target \+ \(target\.includes\('\?'\) \? '&' : '\?'\) \+ 'v=' \+ \(f\.hash \|\| f\.size\), init\)")
html, n2 = old.subn("    return realFetch(url.replace(name, f.src), init)", html)
if n1 != 1 or n2 != 1:
    sys.exit("play.html has changed shape; update tools/artifact_page.py")
open(dst, "w").write(html)
