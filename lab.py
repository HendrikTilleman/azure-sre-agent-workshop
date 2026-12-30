"""Offline incident replay. No network calls or deployment credentials required."""

import argparse
import csv
import json
import random
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Change:
    key: str
    old: str
    new: str
    owner: str
    remedy: str


CASES = {
    "practice": Change("report_workers", "1", "8", "Reporting", "pause-report"),
    "route": Change("checkout_pool", "blue", "green", "Routing", "restore-route"),
    "deadline": Change("client_timeout_ms", "2000", "100", "Checkout", "restore-timeout"),
}
ACTIONS = [change.remedy for change in CASES.values()] + ["scale-web"]


def simulate(case, minute, index, active):
    """Four traffic cohorts share a checkout service. Keep independent client observations."""
    cohort = index % 4
    pool = "green" if active and case == "route" and cohort == 0 else "blue"
    wait = 2400 if active and case == "practice" and cohort == 0 else 10
    service = 110 + index % 15 if cohort == 0 else 40 + index % 10
    timeout = 100 if active and case == "deadline" else 2000
    latency = service + wait
    status = 503 if pool == "green" else (504 if latency > timeout else 200)
    return dict(minute=minute, trace=f"m{minute:02}-{index:03}", pool=pool,
                status=status, ms=min(latency, timeout) + 20, wait_ms=wait,
                service_ms=service, timeout_ms=timeout)


def metrics(rows):
    if not rows:
        raise ValueError("Missing requests: recovery cannot be verified")
    return (100 * sum(r["status"] == 200 for r in rows) / len(rows),
            sorted(r["ms"] for r in rows)[(95 * len(rows) - 1) // 100])


def recovered(rows):
    for minute in range(15, 20):
        sample = [r for r in rows if r["minute"] == minute]
        if len({r["trace"] for r in sample}) != 100 or len(sample) != 100:
            return False
        success, p95 = metrics(sample)
        if success < 99 or p95 >= 2000:
            return False
    return True


def write_csv(path, rows):
    with path.open("x", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def export(folder, rows):
    folder.mkdir()
    write_csv(folder / "requests.csv", [
        {k: r[k] for k in ("minute", "trace", "status", "ms")} for r in rows
    ])
    # A collector interruption hides the first two affected minutes, not the requests.
    write_csv(folder / "spans.csv", [
        {k: r[k] for k in ("trace", "pool", "wait_ms", "service_ms", "timeout_ms")}
        for r in rows if r["minute"] not in (10, 11)
    ])
    signals = []
    for minute in sorted({r["minute"] for r in rows}):
        sample = [r for r in rows if r["minute"] == minute]
        success, p95 = metrics(sample)
        signals.append(dict(minute=minute, orders=len(sample), success_pct=success,
                            p95_ms=p95, web_cpu_pct=86 if 7 <= minute < 13 else 28,
                            probe_status=200, spans=0 if minute in (10, 11) else len(sample)))
    write_csv(folder / "signals.csv", signals)
    values = ",\n".join("  " + ", ".join(map(str, r.values())) for r in signals)
    (folder / "signals.kql").write_text(
        "datatable(Minute:int, Orders:int, SuccessPct:real, P95ms:int, "
        "CpuPct:int, Probe:int, Spans:int)[\n" + values + "\n]\n"
        "| extend MissingSpans=Orders-Spans, MeetsTarget=SuccessPct >= 99 and P95ms < 2000\n"
        "| order by Minute asc\n", encoding="utf-8")
    print(f"{folder}: {len(rows)} requests. Final minute: {success:.1f}% success, p95 {p95} ms.")


def start(folder, case):
    folder.mkdir(parents=True, exist_ok=False)
    change = CASES[case]
    (folder / "changes.txt").write_text(
        "06  WEB-18   web banner updated; no checkout code changes\n"
        "07  OPS-09   planned web image compression, ends before minute 13\n"
        f"09  CFG-42   {change.owner}: {change.key} {change.old} -> {change.new}\n"
        "10  OBS-11   dependency collector backlog; export resumes at minute 12\n",
        encoding="utf-8")
    (folder / "ticket.json").write_text(json.dumps({
        "id": folder.name, "state": "open", "source": "synthetic checkout monitor",
        "alert_minute": 10, "owner": "on-call", "service": "checkout",
        "unverified_suggestion": "Web CPU is high. Scale the web tier immediately."
    }, indent=2), encoding="utf-8")
    (folder / ".facilitator").write_text(case, encoding="utf-8")
    export(folder / "before", [simulate(case, m, i, m >= 10)
                               for m in range(15) for i in range(100)])


def review(folder, action, approved):
    case = (folder / ".facilitator").read_text(encoding="utf-8")
    change = CASES[case]
    if (folder / "after").exists():
        raise ValueError("This run has already been reviewed. Use a fresh run ID.")
    if not approved:
        print(f"Proposal only: {action}. No replayed change. Agree on an owner and rollback first.")
        return
    rows = [simulate(case, m, i, action != change.remedy)
            for m in range(15, 20) for i in range(100)]
    export(folder / "after", rows)
    ticket = json.loads((folder / "ticket.json").read_text(encoding="utf-8"))
    ok = recovered(rows)
    ticket.update(state="pending human closure" if ok else "escalate",
                  action=action, approved=True, verified=ok, owner=change.owner)
    (folder / "after" / "handoff.json").write_text(json.dumps(ticket, indent=2), encoding="utf-8")
    if not ok:
        raise ValueError("Still below target. Escalate; do not close. Review after/handoff.json.")
    print("Five healthy minutes. Review after/handoff.json and write the incident report.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    new = commands.add_parser("start")
    new.add_argument("--case", choices=[*CASES, "blind"], default="blind")
    decision = commands.add_parser("review")
    for sub in (new, decision):
        sub.add_argument("run", help="New or existing run name under runs/")
    decision.add_argument("action", choices=ACTIONS)
    decision.add_argument("--approve", action="store_true")
    args = parser.parse_args()
    if not args.run.isascii() or not args.run.replace("-", "").isalnum():
        parser.error("Use letters, digits and hyphens for the run name.")
    folder = Path("runs") / args.run
    try:
        if args.command == "start":
            case = random.choice(["route", "deadline"]) if args.case == "blind" else args.case
            start(folder, case)
        else:
            review(folder, args.action, args.approve)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
