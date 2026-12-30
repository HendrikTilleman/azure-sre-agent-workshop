# Azure SRE Agent Workshop | Night Shift

A checkout probe is green. One quarter of orders are failing. The incident ticket confidently recommends scaling the web tier. Can you show whether that will help?

**Start locally.** Python 3.10+ and a terminal are enough. No install, Azure access, account keys or running services. The clock advances in simulated minutes, not wall time.

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
python lab.py start first --case practice
```

Open `runs/first/before/signals.csv`. You should see ten healthy minutes and five degraded minutes. Follow [the workshop](WORKSHOP.md) before opening the instructor material. `python lab.py start exam` picks a different kind of incident for independent assessment.

| Track | Use it for | What it does not do |
|---|---|---|
| [Replay](WORKSHOP.md) | Trace correlation, incomplete telemetry, approval, incident handoff and blind assessment | Does not call an AI service, change infrastructure or open a live ticket |
| [Azure](AZURE.md) | Real Azure Monitor telemetry, agent permissions, incident response plans, investigation and audit | Does not ingest the replay or require a Mission Control UI. Azure consumption is billable |
| [Facilitator](FACILITATOR.md) | Answers, alternative outcomes, classroom setup and grading | Keep separate during the assessment |

Use a new alphanumeric run ID each time. A run cannot overwrite another. Only `runs/` holds generated data; remove individual run folders after debrief. Run `python -m unittest -q` to check the simulator.

The cloud track uses the public [Azure Monitor Lab fork](https://github.com/HendrikTilleman/azure-monitor-lab/tree/a8c2d9d5e7f087a971dc400bdbd5eca17ff949f7) of [Azure-Samples/azure-monitor-lab](https://github.com/Azure-Samples/azure-monitor-lab). It is fetched separately and remains under its own license. This repository contains original exercises and synthetic examples only.
