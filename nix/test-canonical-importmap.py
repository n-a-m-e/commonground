import json
import unittest
from importlib.machinery import SourceFileLoader
from pathlib import Path

module = SourceFileLoader("canonical_importmap", str(Path(__file__).with_name("canonical-importmap.py"))).load_module()


class ImportMapTest(unittest.TestCase):
    def loader(self, body):
        return module.PREFIX + body + module.SUFFIX + "\n"

    def test_order(self):
        a = self.loader('{"imports":{"sql.js":"./sql","@js-joda/core":"./joda"}}')
        b = self.loader('{"imports":{"@js-joda/core":"./joda","sql.js":"./sql"}}')
        self.assertEqual(module.canonicalize(a), module.canonicalize(b))
        self.assertEqual(module.canonicalize(a), module.canonicalize(module.canonicalize(a)))
        self.assertEqual(json.loads(module.canonicalize(a)[len(module.PREFIX):-len(module.SUFFIX)-1]), {"imports":{"sql.js":"./sql","@js-joda/core":"./joda"}})

    def test_reject_duplicate(self):
        with self.assertRaises(ValueError):
            module.canonicalize(self.loader('{"imports":{"x":"./a","x":"./b"}}'))

    def test_reject_unexpected_script(self):
        with self.assertRaises(ValueError):
            module.canonicalize(self.loader('{"imports":{}}') + "alert(1);")

    def test_mapping_change_not_hidden(self):
        self.assertNotEqual(module.canonicalize(self.loader('{"imports":{"x":"./a"}}')),
                            module.canonicalize(self.loader('{"imports":{"x":"./b"}}')))


if __name__ == "__main__":
    unittest.main()
