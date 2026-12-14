#!/usr/bin/env python3
import sys
import xml.etree.ElementTree as ET

gp4 = sys.argv[1]
tree = ET.parse(gp4)
root = tree.getroot()
rootdir = root.find("rootdir")
if rootdir is None:
    raise SystemExit("GP4 has no rootdir")
java = ET.SubElement(rootdir, "dir", {"targ_name": "java"})
ET.SubElement(java, "dir", {"targ_name": "smoke"})
tree.write(gp4, encoding="utf-8", xml_declaration=True)
