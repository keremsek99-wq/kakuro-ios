"""Offline checks for the App Store submission gate. Run python -m unittest pipeline.test_release."""
import importlib.util
from pathlib import Path
import sys
import unittest
from unittest.mock import Mock, patch

script = Path(__file__).resolve().parents[1] / ".github/scripts/asc_release.py"
spec = importlib.util.spec_from_file_location("asc_release", script)
release = importlib.util.module_from_spec(spec)
with patch.dict(sys.modules, {"jwt": Mock(), "requests": Mock()}):
    # The script accepts these modules at import, but no test uses credentials or a network client.
    spec.loader.exec_module(release)


def catalog(*states):
    return [{"id": str(i), "attributes": {"productId": sku, "inAppPurchaseType": kind, "state": state}}
            for i, ((sku, kind), state) in enumerate(zip(release.PRODUCTS.items(), states))]


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        self.api = self.enterContext(patch.object(release, "call"))
        self.enterContext(patch("builtins.print"))

    def test_catalog_fails_closed(self):
        good = catalog(*["APPROVED"] * 3)
        for payload in ({"error": 403}, {"data": []}, {"data": good[:-1]}, {"data": good + [good[0]]},
                        {"data": good, "links": {"next": "more"}}, {"data": catalog("REJECTED", "APPROVED", "APPROVED")}):
            with self.subTest(payload=payload):
                self.api.return_value = payload
                with self.assertRaises(SystemExit):
                    release.purchase_plan("app")

    def test_first_products_go_with_version(self):
        self.api.return_value = {"data": catalog(*["READY_TO_SUBMIT"] * 3)}
        with self.assertRaisesRegex(SystemExit, "with that version"):
            release.purchase_plan("app")
        self.assertEqual(self.api.call_count, 1)
        self.assertEqual(self.api.call_args.args[0], "GET")

    def test_queue_rejects_unconfirmed_response(self):
        for response in ({"error": 409}, {}, {"data": {}}):
            self.api.return_value = response
            with self.assertRaisesRegex(SystemExit, "No version submitted"):
                release.queue_purchases({"hints": "1"})

    def test_only_pending_game_products_are_queued(self):
        items = catalog("APPROVED", "READY_TO_SUBMIT", "IN_REVIEW")
        items.append({"id": "unrelated", "attributes": {"productId": "other", "state": "READY_TO_SUBMIT"}})
        self.api.side_effect = [{"data": items}, {"data": {"id": "submission"}}]
        ready = release.purchase_plan("app")
        self.assertEqual(ready, {"com.keremsekerci.kakuro.hints60": "1"})
        release.queue_purchases(ready)
        self.assertEqual(self.api.call_count, 2)

    def test_update_checks_before_creating_or_changing_version(self):
        for status in ("READY_TO_SUBMIT", "APPROVED"):
            with self.subTest(status=status), patch.object(release, "marketing_version", return_value="1.0.1"):
                self.api.reset_mock()
                self.api.side_effect = [{"data": []}, {"data": [{"id": "build"}]},
                                        {"data": catalog("APPROVED", status, "APPROVED")},
                                        {"error": 409}]
                with self.assertRaisesRegex(SystemExit, "pending products" if status == "READY_TO_SUBMIT" else "could not open"):
                    release.update("app")
                methods = [c.args[0] for c in self.api.call_args_list]
                self.assertEqual(methods, ["GET"] * 3 + (["POST"] if status == "APPROVED" else []))


if __name__ == "__main__":
    unittest.main()
