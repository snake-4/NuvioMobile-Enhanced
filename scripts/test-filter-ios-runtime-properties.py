import subprocess
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).with_name("FilterIosRuntimeProperties.java")


class FilterIosRuntimePropertiesTest(unittest.TestCase):
    def test_only_public_runtime_properties_are_retained(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "local.properties"
            path.write_text(
                "NUVIO_SUPABASE_URL=https://example.test\n"
                "TRAKT_CLIENT_SECRET=public-client-value\n"
                "NUVIO_RELEASE_STORE_FILE=private.jks\n"
                "NUVIO_RELEASE_KEY_PASS\\u0057ORD:private-password\n"
                "SENTRY_AUTH_TOKEN=private-token\n"
                "OTHER_SECRET=private-other\n",
                encoding="ascii",
            )
            subprocess.run(["java", str(SCRIPT), str(path)], check=True)
            result = path.read_text(encoding="ascii")
            self.assertIn("NUVIO_SUPABASE_URL=https\\://example.test\n", result)
            self.assertIn("TRAKT_CLIENT_SECRET=public-client-value\n", result)
            self.assertNotIn("private", result)
            self.assertNotIn("SENTRY_AUTH_TOKEN", result)

            subprocess.run(["java", str(SCRIPT), str(path)], check=True)
            self.assertEqual(result, path.read_text(encoding="ascii"))


if __name__ == "__main__":
    unittest.main()
