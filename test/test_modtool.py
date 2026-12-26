# modtool.py on a made-up card, without any of Maschine's files: python3 -m unittest discover test
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOST = "stylesheets/Maschine/HW/MaschineMH1071/ExpandYourSoundPage.txt"
OWN = "Maschine/HW/MH1071/Mods/a-pic/"


class ModTool(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.dir = Path(temp.name)
        self.custom = self.dir / "Custom/1.0"
        self.builtin = self.dir / "Built-in/1.0"
        self.put(self.builtin / HOST, "Factory { }\n")
        self.put(self.custom / "Scripts/Other.lua", "other mod")
        self.put(self.dir / "a-plain/mod.lua", 'return { id = "a-plain" }')
        self.put(self.dir / "a-pic/mod.lua", 'return { id = "a-pic" }')
        self.put(self.dir / "a-pic/style.txt", f'A {{ image: url("{OWN}x.png"); }}')
        self.put(self.dir / "a-pic/pictures/x.png", "png")

    def put(self, path, text):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def run_tool(self, command, *mods, ok=True):
        done = subprocess.run([sys.executable, ROOT / "modtool.py", command, self.custom, *mods],
                              capture_output=True, text=True)
        self.assertEqual(done.returncode == 0, ok, done.stdout + done.stderr)
        return done.stdout + done.stderr

    def files(self):
        return {str(p.relative_to(self.custom)): p.read_bytes() for p in self.custom.rglob("*") if p.is_file()}

    def test_install_update_remove(self):
        self.run_tool("install", self.dir / "a-pic", self.dir / "a-plain")
        first = self.files()
        self.assertIn("Scripts/Maschine/Controllers.lua", first)
        self.assertIn("pictures/" + OWN + "x.png", first)
        self.assertNotIn("Scripts/Mods/a-pic/style.txt", first)
        host = first[HOST].decode()
        self.assertIn('MaschineMH1071/Mods/a-pic.txt"', host)
        self.assertNotIn("a-plain", host)
        self.assertTrue(host.endswith("Factory { }\n"))
        self.run_tool("install", self.dir / "a-pic")
        self.assertEqual(self.files(), first)
        self.assertIn("mods: a-pic, a-plain", self.run_tool("list"))
        self.run_tool("remove", "a-pic")
        left = self.files()
        self.assertFalse([name for name in left if "a-pic" in name])
        self.assertEqual(left[HOST], b"Factory { }\n")
        self.assertEqual(left["Scripts/Other.lua"], b"other mod")

    def test_update_drops_old_files(self):
        self.put(self.dir / "a-plain/old.lua", "")
        self.run_tool("install", self.dir / "a-plain")
        (self.dir / "a-plain/old.lua").unlink()
        self.run_tool("install", self.dir / "a-plain")
        self.assertNotIn("Scripts/Mods/a-plain/old.lua", self.files())

    def test_keeps_changes_by_others(self):
        self.put(self.custom / HOST, "Changed { }\n")
        self.run_tool("install", self.dir / "a-pic")
        self.assertTrue(self.files()[HOST].endswith(b"Changed { }\n"))

    def refused(self, *mods):
        before = self.files()
        self.run_tool("install", *mods, ok=False)
        self.assertEqual(self.files(), before)

    def test_refuses_and_changes_nothing(self):
        plain = self.dir / "a-plain"
        self.put(self.dir / "a-dot/mod.lua", 'return { id = "a.dot" }')
        self.refused(plain, self.dir / "a-dot")
        self.put(self.dir / "a-other/mod.lua", 'return { id = "a-name" }')
        self.refused(self.dir / "a-other")
        self.put(self.dir / "a-pic/style.txt", "A {")
        self.refused(self.dir / "a-pic")
        self.put(self.dir / "a-pic/style.txt", f'A {{ image: url("{OWN}missing.png"); }}')
        self.refused(self.dir / "a-pic")
        self.put(self.dir / "a-pic/style.txt", "A { }")
        (self.builtin / HOST).unlink()
        self.refused(self.dir / "a-pic")
        self.put(self.custom / "Scripts/Maschine/Controllers.lua", "someone else's")
        self.refused(plain)


if __name__ == "__main__":
    unittest.main()
