"""Check CLI encoding and invocation without launching a browser."""
import importlib.machinery
import importlib.util
import pathlib
import sys
import tempfile
import unittest
import urllib.parse
from unittest.mock import patch

path = pathlib.Path(__file__).with_name("linkpilot")
loader = importlib.machinery.SourceFileLoader("linkpilot_cli", str(path))
spec = importlib.util.spec_from_loader(loader.name, loader)
cli = importlib.util.module_from_spec(spec)
loader.exec_module(cli)


class CLITests(unittest.TestCase):
    def test_callback_and_profile_are_encoded_without_shell(self):
        with tempfile.TemporaryDirectory() as directory:
            app = pathlib.Path(directory) / "LinkPilot.app"
            binary = app / "Contents/MacOS/LinkPilot"
            binary.parent.mkdir(parents=True)
            binary.touch()
            url = "https://example.com/callback?code=abc&state=x%26y#part"
            with patch.object(sys, "argv", ["linkpilot", "--app", str(app), "--profile", "Profile 1", url]), patch.object(cli.subprocess, "run") as run:
                run.return_value.returncode = 0
                self.assertEqual(cli.main(), 0)
                command = run.call_args.args[0]
                self.assertEqual(command[:3], ["/usr/bin/open", "-a", str(app)])
                query = urllib.parse.parse_qs(urllib.parse.urlsplit(command[3]).query)
                self.assertEqual(query, {"url": [url], "profile": ["Profile 1"]})
                self.assertNotIn("shell", run.call_args.kwargs)

    def test_unsafe_url_never_launches(self):
        for url in ["file:///etc/passwd", "https://user:secret@example.com", "https://example.com\n--incognito"]:
            with self.subTest(url=url), patch.object(sys, "argv", ["linkpilot", url]), patch.object(cli.subprocess, "run") as run, patch.object(sys, "stderr"):
                with self.assertRaises(SystemExit) as error:
                    cli.main()
                self.assertEqual(error.exception.code, 2)
                run.assert_not_called()

    def test_conflicting_options_never_launch(self):
        with patch.object(sys, "argv", ["linkpilot", "--ask", "--profile", "Default", "https://example.com"]), patch.object(cli.subprocess, "run") as run, patch.object(sys, "stderr"):
            with self.assertRaises(SystemExit):
                cli.main()
            run.assert_not_called()


if __name__ == "__main__":
    unittest.main()
