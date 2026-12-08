"""Genera AbyssSurge.rbxlx (archivo de lugar de Roblox Studio) desde src/.

Uso:  python tools/build_rbxlx.py
Alternativa profesional: `rojo build -o AbyssSurge.rbxlx` o `rojo serve` (ver README).
"""
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
_ref = [0]


def ref():
    _ref[0] += 1
    return "RBX%08X" % _ref[0]


def script_item(path):
    fname = os.path.basename(path)
    if fname.endswith(".server.lua"):
        cls, name = "Script", fname[: -len(".server.lua")]
    elif fname.endswith(".client.lua"):
        cls, name = "LocalScript", fname[: -len(".client.lua")]
    else:
        cls, name = "ModuleScript", fname[: -len(".lua")]
    with open(path, encoding="utf-8") as f:
        source = f.read()
    if "]]>" in source:
        sys.exit("El código contiene ']]>' y rompería el CDATA: " + path)
    extra = '<bool name="Disabled">false</bool>' if cls != "ModuleScript" else ""
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>{extra}'
        f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
        f"</Properties></Item>"
    )


def dir_children(rel):
    d = os.path.join(SRC, rel)
    out = []
    for fname in sorted(os.listdir(d)):
        if fname.endswith(".lua"):
            out.append(script_item(os.path.join(d, fname)))
    return "".join(out)


def item(cls, name, children="", props=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>{props}</Properties>{children}</Item>'
    )


def build():
    body = "".join(
        [
            item("ReplicatedStorage", "ReplicatedStorage", item("Folder", "AbyssShared", dir_children("shared"))),
            item("ServerScriptService", "ServerScriptService", dir_children("server")),
            item(
                "StarterPlayer",
                "StarterPlayer",
                item("StarterPlayerScripts", "StarterPlayerScripts", dir_children("client"))
                + item("StarterCharacterScripts", "StarterCharacterScripts", dir_children("character")),
                '<bool name="EnableMouseLockOption">false</bool>',
            ),
        ]
    )
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        f"{body}</roblox>"
    )
    out = os.path.join(ROOT, "AbyssSurge.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(xml)
    print("OK ->", out)


if __name__ == "__main__":
    build()
