#!/usr/bin/env python3
"""Add the parent directory entries required for the LWJGL diagnostic JAR."""
import sys
import xml.etree.ElementTree as ET

tree = ET.parse(sys.argv[1])
rootdir = tree.getroot().find("rootdir")
if rootdir is None:
    raise SystemExit("GP4 has no rootdir")
java = ET.SubElement(rootdir, "dir", {"targ_name": "java"})
ET.SubElement(java, "dir", {"targ_name": "lwjgl-version"})
tree.write(sys.argv[1], encoding="utf-8", xml_declaration=True)
