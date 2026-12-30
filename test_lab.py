import csv
import json
import unittest
from unittest.mock import patch
from pathlib import Path
from tempfile import TemporaryDirectory

import lab


class ReplayTests(unittest.TestCase):
    def test_documented_review_order(self):
        with patch("sys.argv", ["lab.py", "review", "first", "pause-report", "--approve"]), \
                patch.object(lab, "review") as review:
            lab.main()
            review.assert_called_once_with(Path("runs/first"), "pause-report", True)

    def test_evidence_and_approval(self):
        for case, action in [("practice", "pause-report"), ("route", "restore-route"),
                             ("deadline", "restore-timeout")]:
            with self.subTest(case=case), TemporaryDirectory() as temp:
                root = Path(temp) / "case"
                lab.start(root, case)
                with (root / "before" / "signals.csv").open(newline="") as f:
                    rows = list(csv.DictReader(f))
                self.assertEqual([float(r["success_pct"]) for r in rows], [100]*10 + [75]*5)
                self.assertEqual([int(r["minute"]) for r in rows if r["spans"] == "0"], [10, 11])
                lab.review(root, action, False)
                self.assertFalse((root / "after").exists())
                lab.review(root, action, True)
                self.assertTrue(json.loads((root / "after" / "handoff.json").read_text())["verified"])
                with self.assertRaises(ValueError):
                    lab.review(root, action, True)

    def test_correlation_is_not_causation(self):
        with TemporaryDirectory() as temp:
            root = Path(temp) / "case"
            lab.start(root, "route")
            with self.assertRaisesRegex(ValueError, "Escalate"):
                lab.review(root, "scale-web", True)
            self.assertEqual(json.loads((root / "after" / "handoff.json").read_text())["state"],
                             "escalate")

    def test_missing_duplicate_or_slow_requests_prevent_recovery(self):
        rows = [lab.simulate("practice", m, i, False) for m in range(15, 20) for i in range(100)]
        self.assertFalse(lab.recovered(rows[:-1]))
        self.assertFalse(lab.recovered(rows[:-1] + [rows[0]]))
        for row in rows[:6]:
            row["ms"] = 2000
        self.assertFalse(lab.recovered(rows))
