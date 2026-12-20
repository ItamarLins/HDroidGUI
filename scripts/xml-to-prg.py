#!/usr/bin/env python3
"""Gera Harbour a partir de um formulário HDroidGUI e CSS simples."""
import argparse
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def literal(s):
    return ' + Chr(34) + '.join('"' + part.replace('\n', '" + Chr(10) + "') .replace('\r', '') + '"' for part in s.split('"'))


def ident(s):
    if not re.fullmatch(r'[A-Za-z_][A-Za-z_0-9]*', s):
        raise ValueError(f"Identificador inválido: {s}")
    return s


def declarations(s):
    result = {}
    for item in s.split(';'):
        if not item.strip():
            continue
        key, sep, value = item.partition(':')
        if not sep:
            raise ValueError(f"Declaração CSS inválida: {item}")
        result[key.strip().lower()] = value.strip()
    return result


def css_rules(s):
    s = re.sub(r'/\*.*?\*/', '', s, flags=re.S)
    rules = []
    while s.strip():
        m = re.match(r'\s*([^{}]+)\{([^{}]*)\}', s)
        if not m:
            raise ValueError("CSS inválido ou regra não suportada")
        sel = m[1].strip()
        if not re.fullmatch(r'(?:[a-z]+|[.#][A-Za-z_][\w-]*)', sel):
            raise ValueError(f"Seletor não suportado: {sel}")
        rules.append((sel, declarations(m[2])))
        s = s[m.end():]
    return rules


def number(s):
    m = re.fullmatch(r'(\d+)(?:dp|px|sp)?', s)
    if not m:
        raise ValueError(f"Medida inválida: {s}")
    return int(m[1])


def import_hwgui(root):
    """Converte partes simples em linhas responsivas, sem executar código XML."""
    def properties(part):
        return {p.get('name', '').lower(): (p.text or '').strip()
                for p in part.findall('./style/property')}
    def unbox(value):
        return value[1:-1] if value.startswith('[') and value.endswith(']') else value
    def warn(message):
        print('HwGUI: ' + message, file=sys.stderr)

    props = properties(root)
    name = unbox(props.get('name', '[FormImportado]'))
    form = ET.Element('form', name=ident(name), id='formulario')
    for method in root.findall('method'):
        warn('evento ' + str(method.get('name')) + ' deve ser ligado no PRG')
    serial = 0

    def convert_parts(parts, parent):
        nonlocal serial
        rows = {}
        for part in parts:
            kind = part.get('class', '').lower()
            mapping = {'label': 'text', 'editbox': 'get', 'button': 'button',
                       'ownerbutton': 'button', 'checkbox': 'checkbox'}
            if kind not in mapping and kind != 'page':
                raise ValueError(f'Classe HwGUI não suportada: {kind}')
            p = properties(part)
            geometry = re.fullmatch(r'\{\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\}', p.get('geometry', ''))
            if not geometry:
                raise ValueError('Geometry numérica obrigatória na importação HwGUI')
            x, y, w, h = map(int, geometry.groups())
            serial += 1
            cid = ident(unbox(p.get('varname', '') or p.get('name', '')) or f'controle{serial}')
            node = ET.Element('tabs' if kind == 'page' else mapping[kind], id=cid)
            if 'caption' in p:
                node.set('text', unbox(p['caption']))
            if kind == 'editbox' and 'cpicture' in p:
                node.set('picture', unbox(p['cpicture']))
            for method in part.findall('method'):
                warn(f"{cid}: evento {method.get('name')} deve ser ligado no PRG")
            if kind == 'page':
                match = re.fullmatch(r'\{(.*)\}', p.get('tabs', ''))
                if not match:
                    raise ValueError(f'{cid}: propriedade Tabs inválida')
                titles = [unbox(t.strip()) for t in match[1].split(',')]
                sheets = part.findall('part')
                if not titles or any(not t for t in titles) or len(sheets) != len(titles):
                    raise ValueError(f'{cid}: títulos e páginas devem corresponder')
                numbered = {}
                for sheet in sheets:
                    if sheet.get('class', '').lower() != 'pagesheet':
                        raise ValueError(f'{cid}: esperado PageSheet')
                    try:
                        index = int(sheet.attrib['page'])
                    except (KeyError, ValueError):
                        raise ValueError(f'{cid}: número de página inválido')
                    if index in numbered:
                        raise ValueError(f'{cid}: página duplicada')
                    numbered[index] = sheet
                if set(numbered) != set(range(1, len(titles) + 1)):
                    raise ValueError(f'{cid}: numeração de páginas inválida')
                for index, title in enumerate(titles, 1):
                    page = ET.SubElement(node, 'page', id=f'{cid}_{index}', title=title)
                    convert_parts(numbered[index].findall('part'), page)
            elif part.findall('part'):
                raise ValueError('Partes HwGUI aninhadas ainda não suportadas')
            rows.setdefault(y, []).append((x, node))
        for y, items in sorted(rows.items()):
            target = parent
            if len(items) > 1:
                serial += 1
                target = ET.SubElement(parent, 'layout', id=f'_linha{serial}', orientation='horizontal')
            for _, node in sorted(items, key=lambda item: item[0]):
                target.append(node)

    convert_parts(root.findall('part'), form)
    warn('Geometria convertida em linhas; revise o layout e os vínculos.')
    return form


def compile_form(xml, css):
    root = ET.fromstring(xml)
    if root.tag == 'part' and root.get('class') == 'form':
        root = import_hwgui(root)
    if root.tag != 'form':
        raise ValueError("A raiz deve ser form")
    name = ident(root.attrib['name'])
    rules = css_rules(css)
    lines = [f'FUNCTION {name}( hBindings )',
             '   LOCAL hControls := {=>}, oParent := HDGUIObject():oDefaultParent']
    body = []
    ids = set()
    required = []
    layouts = []

    def visit(el, parent=None):
        tag = el.tag
        if tag == 'option':
            raise ValueError("option deve estar dentro de combobox ou radiogroup")
        if tag not in ('form', 'layout', 'tabs', 'page', 'text', 'get', 'checkbox', 'combobox', 'radiogroup', 'button'):
            raise ValueError(f"Controle não suportado: {tag}")
        if tag == 'page' and parent != 'tabs':
            raise ValueError("page deve estar dentro de tabs")
        if parent == 'tabs' and tag != 'page':
            raise ValueError("tabs aceita apenas page")
        cid = ident(el.attrib.get('id', name if tag == 'form' else ''))
        if cid.upper() in ids:
            raise ValueError(f"ID duplicado: {cid}")
        ids.add(cid.upper())
        props = {}
        for specificity in (0, 1, 2):
            for sel, values in rules:
                match = (sel == tag if specificity == 0 else
                         sel.startswith('.') and sel[1:] in el.get('class', '').split() if specificity == 1 else
                         sel == '#' + cid)
                if match:
                    props.update(values)
        props.update(declarations(el.get('style', '')))
        allowed = {'width', 'height', 'color', 'background-color', 'margin', 'padding', 'font-family', 'font-size', 'font-weight', 'font-style'}
        if props.keys() - allowed:
            raise ValueError(f"Propriedades CSS não suportadas: {props.keys() - allowed}")
        w = number(props['width']) if 'width' in props else None
        h = number(props['height']) if 'height' in props else None
        qid = literal(cid)
        dest = f'hControls[{qid}]'
        text = literal(el.get('text', ''))
        def bind(key):
            return f'HDFormBlock( hBindings, {qid}, "{key}" )'
        def color(key):
            if key not in props:
                return 'NIL'
            if not re.fullmatch(r'#[0-9a-fA-F]{6}', props[key]):
                raise ValueError(f"Cor inválida: {props[key]}")
            return literal(props[key])
        width = str(w) if w is not None else 'NIL'
        height = str(h) if h is not None else 'NIL'
        if tag == 'tabs':
            pages = list(el)
            if not pages or any(page.tag != 'page' or not page.get('title') for page in pages):
                raise ValueError("tabs exige páginas com title")
            selected = el.get('value', '1')
            if not selected.isdigit() or not 1 <= int(selected) <= len(pages):
                raise ValueError("Página inicial inválida")
            var = f'oTab{len(layouts) + 1}'
            layouts.append(var)
            titles = '{ ' + ', '.join(literal(page.attrib['title']) for page in pages) + ' }'
            body.append(f'   {dest} := HDControl():New( "tab", {qid}, NIL, {titles}, {int(selected)}, {bind("change")} ):Begin()')
            body.append(f'   {var} := {dest}')
        elif tag in ('form', 'layout', 'page'):
            orientation = el.get('orientation', 'vertical')
            if orientation not in ('vertical', 'horizontal'):
                raise ValueError("Orientação inválida")
            var = f'oLayout{len(layouts) + 1}'
            layouts.append(var)
            body.append(f'   {dest} := HDLayout():New( {qid}, {".T." if orientation == "horizontal" else ".F."}, {width}, {height}, {color("background-color")}, NIL )')
            body.append(f'   {var} := {dest}')
        else:
            if len(el) and tag not in ('combobox', 'radiogroup'):
                raise ValueError(f"{tag} não aceita filhos")
            if tag == 'text':
                expr = f'HDTextView():New( {qid}, {text}, {width}, {height}, {color("color")}, {color("background-color")}, NIL )'
            elif tag == 'button':
                required.append((cid, 'click'))
                expr = f'HDButton():New( {qid}, {text}, {width}, {height}, {color("color")}, {color("background-color")}, NIL, {bind("click")} )'
            else:
                required.append((cid, 'value'))
                b = f'{bind("value")}, {bind("when")}, {bind("valid")}'
                if tag == 'get':
                    password = el.get('password', 'false')
                    if password not in ('true', 'false'):
                        raise ValueError("password deve ser true ou false")
                    def attr(key):
                        return literal(el.attrib[key]) if key in el.attrib else 'NIL'
                    expr = f'HDBoundEdit():New( {qid}, {bind("value")}, {attr("picture")}, {bind("when")}, {bind("valid")}, {attr("hint")}, {width}, {height}, {".T." if password == "true" else ".F."}, {attr("inputtype")} )'
                elif tag == 'checkbox':
                    expr = f'HDBoundCheck():New( {qid}, {bind("value")}, {text}, {bind("when")}, {bind("valid")} )'
                else:
                    if any(c.tag != 'option' or len(c) for c in el):
                        raise ValueError("Apenas option é permitido")
                    options = '{ ' + ', '.join(literal(c.text or '') for c in el) + ' }'
                    kind = 'cmb' if tag == 'combobox' else 'rad'
                    expr = f'HDBoundSelect():New( "{kind}", {qid}, {bind("value")}, {options}, {bind("when")}, {bind("valid")} )'
            body.append(f'   {dest} := {expr}')
        for prop, member in (('color', 'tColor'), ('background-color', 'bColor')):
            if prop in props:
                body.append(f'   {dest}:{member} := {color(prop)}')
        for prop, prefix in (('margin', 'nMargin'), ('padding', 'nPadd')):
            if prop in props:
                parts = props[prop].split()
                if len(parts) == 1:
                    parts *= 4
                if len(parts) != 4:
                    raise ValueError("Use uma ou quatro medidas CSS")
                for side, value in zip(('T', 'R', 'B', 'L'), parts):
                    body.append(f'   {dest}:{prefix}{side} := {number(value)}')
        fontprops = {'font-family', 'font-size', 'font-weight', 'font-style'}
        if fontprops & props.keys():
            faces = {'sans-serif': 1, 'serif': 2, 'monospace': 3, 'default': 0}
            face = props.get('font-family', 'default')
            weight = props.get('font-weight', 'normal')
            style = props.get('font-style', 'normal')
            if face not in faces or weight not in ('normal', 'bold') or style not in ('normal', 'italic'):
                raise ValueError("Fonte CSS não suportada")
            size = number(props.get('font-size', '0'))
            flags = int(weight == 'bold') + 2 * int(style == 'italic')
            body.append(f'   {dest}:oFont := HDFont():New( {faces[face]}, {flags}, {size} )')
        if tag in ('form', 'layout', 'page', 'tabs'):
            for child in el:
                visit(child, tag)
            if tag == 'tabs':
                body.append(f'   {var}:End()')
            else:
                body.append(f'   HDGUIObject():oDefaultParent := {var}:oParent')

    visit(root)
    if layouts:
        lines[1] += ', ' + ', '.join(layouts)
    for cid, key in required:
        lines += [f'   IF !HDFormHasBlock( hBindings, {literal(cid)}, "{key}" )',
                  '      RETURN NIL', '   ENDIF']
    lines += body + ['   HDGUIObject():oDefaultParent := oParent', '   RETURN hControls', '']
    return '\n'.join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('xml', type=Path)
    ap.add_argument('output', type=Path)
    ap.add_argument('--css', type=Path)
    args = ap.parse_args()
    try:
        output = compile_form(args.xml.read_text(encoding='utf-8'),
                              args.css.read_text(encoding='utf-8') if args.css else '')
        args.output.write_text(output, encoding='utf-8')
    except (ValueError, KeyError, ET.ParseError, OSError) as exc:
        ap.exit(1, f"Erro: {exc}\n")


if __name__ == '__main__':
    main()
