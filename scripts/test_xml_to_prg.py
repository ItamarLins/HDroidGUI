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

    def test_duplicate(self):
        with self.assertRaises(ValueError):
            mod.compile_form('<form name="Tela"><get id="x"/><text id="X"/></form>', '')

    def test_unsupported_css(self):
        with self.assertRaises(ValueError):
            mod.compile_form('<form name="Tela"/>', 'form { display: grid; }')


if __name__ == '__main__':
    unittest.main()
