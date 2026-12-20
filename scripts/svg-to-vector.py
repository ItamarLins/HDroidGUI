#!/usr/bin/env python3
"""Converte ícones SVG simples de paths em Android VectorDrawable."""
import argparse
import re
import xml.etree.ElementTree as ET

SVG = "{http://www.w3.org/2000/svg}"
ANDROID = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID)

def attr(name):
    return "{" + ANDROID + "}" + name

def color(value):
    value = {"black": "#000000", "white": "#FFFFFF"}.get(value, value)
    if value == "none":
        return None
    if re.fullmatch(r"#[0-9a-fA-F]{3}", value):
        value = "#" + "".join(c * 2 for c in value[1:])
    if not re.fullmatch(r"#[0-9a-fA-F]{6}", value):
        raise ValueError("Cor não suportada: " + value)
    return value

def convert(source, destination):
    data = open(source, "rb").read()
    if b"<!DOCTYPE" in data or b"<!ENTITY" in data:
        raise ValueError("DTD e entidades não são aceitos")
    root = ET.fromstring(data)
    if root.tag != SVG + "svg" or set(root.attrib) - {"viewBox", "width", "height", "version"}:
        raise ValueError("Elemento SVG ou atributos não suportados")
    box = [float(x) for x in re.split(r"[ ,]+", root.attrib["viewBox"].strip())]
    if len(box) != 4 or box[:2] != [0, 0] or min(box[2:]) <= 0:
        raise ValueError("Use viewBox com origem 0 0 e dimensões positivas")
    w, h = (format(x, "g") for x in box[2:])
    vector = ET.Element("vector", {attr("width"): w + "dp", attr("height"): h + "dp",
                                   attr("viewportWidth"): w, attr("viewportHeight"): h})
    allowed = {"d", "fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin", "fill-opacity", "stroke-opacity"}
    for node in root:
        if node.tag != SVG + "path" or len(node):
            raise ValueError("Somente elementos path diretos são aceitos")
        props = dict(node.attrib)
        for part in props.pop("style", "").split(";"):
            if part.strip():
                key, val = part.split(":", 1)
                props[key.strip()] = val.strip()
        if set(props) - allowed or not props.get("d"):
            raise ValueError("Atributo de path não suportado")
        out = {attr("pathData"): props["d"], attr("fillColor"): color(props.get("fill", "black")) or "#00000000"}
        stroke = color(props.get("stroke", "none"))
        if stroke:
            out[attr("strokeColor")] = stroke
            out[attr("strokeWidth")] = props.get("stroke-width", "1")
        for src, dst in [("stroke-linecap", "strokeLineCap"), ("stroke-linejoin", "strokeLineJoin"),
                         ("fill-opacity", "fillAlpha"), ("stroke-opacity", "strokeAlpha")]:
            if src in props:
                out[attr(dst)] = props[src]
        ET.SubElement(vector, "path", out)
    if not len(vector):
        raise ValueError("SVG sem paths")
    ET.indent(vector)
    ET.ElementTree(vector).write(destination, encoding="utf-8", xml_declaration=True)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source")
    parser.add_argument("destination")
    args = parser.parse_args()
    try:
        convert(args.source, args.destination)
    except (ValueError, KeyError, OSError, ET.ParseError) as error:
        parser.error(str(error))
