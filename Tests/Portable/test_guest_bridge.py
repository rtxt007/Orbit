import importlib.util
from pathlib import Path
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[2] / "Guest/orbit_guest.py"
spec = importlib.util.spec_from_file_location("orbit_guest", SOURCE)
guest = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guest)

class GuestBridgeTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.addCleanup(self.directory.cleanup)

    def request(self, kind, **kwargs):
        return guest.dispatch({"id":"one", "nonce":"session", "kind":kind, **kwargs}, "session", self.root)

    def test_real_file_round_trip_and_no_overwrite(self):
        result = self.request("writeFile", target="hello.txt", value="Local ✓")
        self.assertEqual(result["output"], "Saved hello.txt")
        self.assertEqual(self.request("readFile", target="hello.txt")["output"], "Local ✓")
        self.assertIn("error", self.request("writeFile", target="hello.txt", value="changed"))
        self.assertEqual((self.root/"hello.txt").read_text(encoding="utf-8"), "Local ✓")

    def test_nonce_mismatch_never_dispatches_command(self):
        calls = []
        response = guest.dispatch({"id":"x", "nonce":"wrong", "kind":"command", "value":"test"}, "session", self.root, calls.append)
        self.assertIn("error", response)
        self.assertEqual(calls, [])

    def test_command_is_forwarded_without_host_execution(self):
        calls = []
        response = guest.dispatch({"id":"x", "nonce":"session", "kind":"command", "value":"printf hello"}, "session", self.root,
                                  lambda value: calls.append(value) or "exit=0\nhello")
        self.assertEqual(calls, ["printf hello"])
        self.assertEqual(response["output"], "exit=0\nhello")

    def test_traversal_is_rejected(self):
        for name in ("../escape", "/etc/passwd", "nested/../../escape", "C:\\escape"):
            self.assertIn("error", self.request("writeFile", target=name, value="no"))

    def test_symlink_escape_is_rejected(self):
        outside = tempfile.TemporaryDirectory()
        self.addCleanup(outside.cleanup)
        try:
            (self.root/"link").symlink_to(outside.name, target_is_directory=True)
        except OSError:
            self.skipTest("Windows symlink permission unavailable")
        self.assertIn("error", self.request("writeFile", target="link/escape.txt", value="no"))

    def test_size_limits_and_invalid_utf8(self):
        self.assertIn("error", self.request("writeFile", target="large", value="x"*(guest.MAX_BYTES+1)))
        (self.root/"large").write_bytes(b"x"*(guest.MAX_BYTES+1))
        self.assertIn("error", self.request("readFile", target="large"))
        (self.root/"binary").write_bytes(b"\xff")
        self.assertIn("error", self.request("readFile", target="binary"))

    def test_unknown_tools_fail_closed(self):
        self.assertIn("error", self.request("grant-all-permissions"))
        self.assertEqual(self.request("ping")["output"], "ready")

if __name__ == "__main__": unittest.main()
