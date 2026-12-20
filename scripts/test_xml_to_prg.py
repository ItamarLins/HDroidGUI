import importlib.util
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location('converter', Path(__file__).with_name('xml-to-prg.py'))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


class ConverterTest(unittest.TestCase):
    def test_bindings_and_css(self):
        prg = mod.compile_form('<form name="Tela"><get id="nome" class="campo" /></form>',
                               '.campo { color: #123456; margin: 2 4 6 8; font-size: 18sp; }')
        self.assertIn('HDFormHasBlock( hBindings, "nome", "value" )', prg)
        self.assertIn('HDFormBlock( hBindings, "nome", "valid" )', prg)
        self.assertIn(':nMarginL := 8', prg)
        self.assertIn('HDFont():New( 0, 0, 18 )', prg)

    def test_tabs(self):
        prg = mod.compile_form('<form name="Tela"><tabs id="oTab" value="2">'
                               '<page id="tab1" title="Cadastro"><get id="nome"/></page>'
                               '<page id="tab2" title="Estoque"><text id="qtd"/></page>'
                               '</tabs></form>', '')
        self.assertIn('HDControl():New( "tab", "oTab", NIL, { "Cadastro", "Estoque" }, 2', prg)
        self.assertIn('hControls["tab1"] := HDLayout()', prg)
        self.assertIn('hControls["tab2"] := HDLayout()', prg)
        self.assertIn(':End()', prg)
        self.assertIn('HDFormBlock( hBindings, "oTab", "change" )', prg)

    def test_invalid_pages(self):
        for xml in ('<form name="Tela"><page id="p" title="A"/></form>',
                    '<form name="Tela"><tabs id="t"/></form>',
                    '<form name="Tela"><tabs id="t" value="2"><page id="p" title="A"/></tabs></form>',
                    '<form name="Tela"><tabs id="t"><text id="x"/></tabs></form>'):
            with self.subTest(xml=xml), self.assertRaises(ValueError):
                mod.compile_form(xml, '')

    def test_duplicate(self):
        with self.assertRaises(ValueError):
            mod.compile_form('<form name="Tela"><get id="x"/><text id="X"/></form>', '')

    def test_unsupported_css(self):
        with self.assertRaises(ValueError):
            mod.compile_form('<form name="Tela"/>', 'form { display: grid; }')


if __name__ == '__main__':
    unittest.main()
