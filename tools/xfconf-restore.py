#!/usr/bin/env python3
"""Put an xfconf channel back to the state saved in its XML file.

Clears the channel in the running xfconfd, then sets every property from the
saved file, so the change applies live without logging out.

usage: xfconf-restore.py CHANNEL SAVED.xml
"""
import subprocess
import sys
import xml.etree.ElementTree as ET

TYPES = {'string', 'int', 'uint', 'bool', 'double', 'int64', 'uint64'}


def walk(node, prefix):
    for prop in node.findall('property'):
        path = f"{prefix}/{prop.get('name')}"
        ptype = prop.get('type')
        if ptype == 'array':
            values = [(v.get('type'), v.get('value')) for v in prop.findall('value')
                      if v.get('type') in TYPES]
            if values:
                yield path, values, True
        elif ptype in TYPES:
            yield path, [(ptype, prop.get('value'))], False
        yield from walk(prop, path)


def main():
    channel, saved = sys.argv[1], sys.argv[2]
    root = ET.parse(saved).getroot()
    subprocess.run(['xfconf-query', '-c', channel, '-p', '/', '-r', '-R'],
                   stderr=subprocess.DEVNULL)
    failed = 0
    for path, values, is_array in walk(root, ''):
        cmd = ['xfconf-query', '-c', channel, '-p', path, '-n']
        if is_array:
            cmd.append('-a')
        for t, v in values:
            cmd += ['-t', t, '-s', v if v is not None else '']
        if subprocess.run(cmd, stderr=subprocess.DEVNULL).returncode != 0:
            failed += 1
    if failed:
        print(f'  {channel}: {failed} properties could not be restored', file=sys.stderr)


if __name__ == '__main__':
    main()
