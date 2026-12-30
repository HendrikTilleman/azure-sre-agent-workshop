<h1 align="center">
  <img src="docs/night-shift.svg" width="100%" alt="Azure SRE Agent Workshop | Night Shift. Checkout success falls from 100% to 75% at minute 10. Web CPU peaks earlier and returns to normal while orders still fail.">
</h1>

**You're on call.** The health probe returns `200 OK`, but one in four checkout attempts fails. The ticket says, *"Web CPU is high. Scale the web tier immediately."* Would you approve the change?

Start with the evidence below. Then run the incident locally or work with **Azure SRE Agent** in a live Azure lab. In both tracks, your job is to explain what happened, decide what to change and prove whether customers recovered.

| Start here | What you'll do | What you need |
|---|---|---|
| **[Take the on-call challenge](#would-you-scale-the-web-tier)** | Make your first decision in two minutes. | Just this page |
| **[Run Night Shift](#run-night-shift)** | Investigate a guided incident, then take a blind assessment. | 90 minutes, Python 3.10+, no Azure account |
| **[Work with Azure SRE Agent](#work-with-azure-sre-agent)** | Follow a real alert into an investigation in Review mode. | An isolated Azure lab with billing enabled |
| **[Lead a workshop](#lead-a-workshop)** | Run a paired exercise and score the handoff. | An investigator and an approver per team |

## Prerequisites

**The [on-call challenge](#would-you-scale-the-web-tier) needs only a browser.** For hands-on exercises, choose the setup that matches your role.

- **Local replay:** Install [Python 3.10 or later](https://www.python.org/downloads/) and check `python --version` in a terminal. Use [Git](https://git-scm.com/downloads) to clone the repository or get the files from your instructor. No Azure account or extra Python packages are required.
- **Instructor-provided Azure lab:** Sign in with your assigned account. Confirm you can open the lab agent at [sre.azure.com](https://sre.azure.com/) and run a query in the lab's Log Analytics workspace. Ask your instructor for access if either step fails. You can skip the deployment tools below.

<details>
<summary><strong>Deploying your own Azure lab? Check tools and permissions</strong></summary>

- **Tools:** Git, PowerShell 7+, Azure CLI 2.60+, Bicep CLI, `kubectl`, .NET 8 SDK, `npm` and `tar`.
- **Azure:** Use an isolated subscription with an approved budget and a cleanup owner. You need permission to deploy resources, create custom roles and assign roles at subscription scope.
- **Microsoft Entra:** Confirm you can manage the Control Center application and service principal and validate operator accounts. Azure subscription ownership alone does not grant these permissions.

Review the [pinned lab requirements](https://github.com/HendrikTilleman/azure-monitor-lab/tree/a8c2d9d5e7f087a971dc400bdbd5eca17ff949f7#prerequisites) and complete the [instructor preflight](AZURE.md#0-instructor-preflight) before deploying billable resources.

</details>

## Would you scale the web tier?

Here are four snapshots from the practice run. The checkout service receives 100 orders a minute. A dependency span records work done downstream for an order.

| Minute | Web CPU | Successful orders | Dependency spans | Health probe |
|---:|---:|---:|---:|---|
| 06 | 28% | 100 | 100 | `200 OK` |
| 08 | 86% | 100 | 100 | `200 OK` |
| 10 | 86% | 75 | 0 | `200 OK` |
| 14 | 28% | 75 | 100 | `200 OK` |

Pick your response, then expand it to see the consequence.

<details>
<summary><strong>Approve the scale-out</strong></summary>

In the replay, 25 orders per minute still fail. At minute 08, checkout worked at 86% CPU. By minute 14, CPU had returned to 28% without any improvement in checkout. What else changed between minutes 08 and 10?

</details>

<details>
<summary><strong>Wait for the missing spans before reporting impact</strong></summary>

You already have enough evidence to report impact. The client recorded 25 failed attempts at minute 10. Missing spans limit what you can say about the cause, not what customers experienced. Report the failures and flag the telemetry gap separately.

</details>

<details>
<summary><strong>Hold the change and compare two orders</strong></summary>

At minute 12, both requests reached the same pool. One waited **2,400 ms** in the queue; the other waited **10 ms**. The client deadline was **2,000 ms**. That's a reason to investigate queue contention before adding web capacity. It still doesn't tell you who filled the queue.

In the [trace exercise](WORKSHOP.md#2-trace-an-order-across-a-blind-spot-20-minutes), compare `m12-000` and `m12-001` with their healthy counterparts. Then look for a change that explains the difference.

</details>

## Run Night Shift

Clone the repository and generate your first incident. The simulator uses the Python standard library and makes no network calls. The PowerShell examples in the [operator workbook](WORKSHOP.md) are optional if you prefer to inspect the CSV files directly.

```powershell
git clone https://github.com/HendrikTilleman/azure-sre-agent-workshop.git
cd azure-sre-agent-workshop
python lab.py start first --case practice
```

You should see **1,500 requests** in `runs/first/before/requests.csv`. The first ten minutes are healthy. The next five contain 125 failed attempts. The simulator writes all 15 minutes immediately.

### Scenario guide

| Exercise | Time | Your deliverable |
|---|---:|---|
| [01 / Read the alert](WORKSHOP.md#1-read-the-page-not-just-the-alert-10-minutes) | 10 min | A two-sentence customer update based on `ticket.json` and `before/signals.csv` |
| [02 / Find the missing evidence](WORKSHOP.md#2-trace-an-order-across-a-blind-spot-20-minutes) | 20 min | A comparison of failed and healthy requests, including those without spans |
| [03 / Challenge the recommendation](WORKSHOP.md#3-challenge-the-recommendation-15-minutes) | 15 min | Two competing explanations checked against `changes.txt` |
| [04 / Review one action](WORKSHOP.md#4-make-one-decision-10-minutes) | 10 min | A decision with an owner, a rollback and a recovery check |
| [05 / Hand over the incident](WORKSHOP.md#5-hand-over-and-learn-10-minutes) | 10 min | A closure or escalation note based on `after/handoff.json` |
| [06 / Take the blind assessment](WORKSHOP.md#6-blind-assessment-25-minutes) | 25 min | An independent diagnosis of one of two new faults |

<details>
<summary><strong>Operator commands, recovery criteria and reset</strong></summary>

```powershell
# Preview the ticket's suggestion without approving it
python lab.py review first scale-web

# Start a separate blind case when you're ready
python lab.py start exam

# Check the simulator
python -m unittest -q
```

Each run accepts **one** approved action. The [decision exercise](WORKSHOP.md#4-make-one-decision-10-minutes) explains how to approve it. Check `after/signals.csv` for five consecutive minutes with 100 orders each, at least 99% success and p95 latency below two seconds. If a check fails, escalate rather than trying another action on the same run.

To repeat, replace `first` with a fresh ID such as `team-02`. Delete only the completed run's folder under `runs/` after the debrief.

</details>

## Work with Azure SRE Agent

The live lab uses virtual machines, Azure Kubernetes Service (AKS) and a web app. It generates its own alerts. The local checkout replay never sends data to Azure.

```mermaid
flowchart LR
    W["Lab VMs, AKS and web app"] --> M["Azure Monitor"]
    M -->|Alert| P["Response plan in Review mode"]
    M -->|Logs and metrics| A["Azure SRE Agent"]
    P --> A
    A -->|Evidence and proposal| H["On-call engineer"]
    M -->|Independent alert route| H
    H -->|Verify recovery| M
```

**Already have an instructor-provided lab?** Start with [access and telemetry](AZURE.md#1-access-telemetry-and-investigations). Run [the trace coverage query](trace-coverage.kql) in Log Analytics, then compare your findings with the agent's explanation.

**Preparing a lab?** From the cloned repository, run this in PowerShell 7. It downloads a pinned lab revision and prepares a local configuration. It does **not** deploy resources.

```powershell
.\prepare-azure.ps1
```

> [!IMPORTANT]
> Follow the [instructor preflight](AZURE.md#0-instructor-preflight) before deploying. The connector requires subscription-level Monitoring Contributor access. Deployment incurs charges. Use a dedicated subscription and agree on a cleanup owner first.

| Live exercise | Question to answer |
|---|---|
| [Simulate high CPU](AZURE.md#1-access-telemetry-and-investigations) | Can you trace the spike to an operation in the Activity Log? |
| [Connect GitHub and Microsoft Learn](AZURE.md#2-knowledge-code-and-connectors) | Can you distinguish what the source says from what was deployed? |
| [Break and restore the lab](AZURE.md#3-live-incident-guardrails-and-escalation) | Can the agent separate simultaneous faults and show that each recovered? |
| [Review results and clean up](AZURE.md#4-production-decision-and-cleanup) | Which actions should remain under human review? What is still billable? |

## Lead a workshop

Give one person the incident and the other authority to approve a change. Swap roles for the blind assessment. For a short demo, ask the room to vote on the [opening decision](#would-you-scale-the-web-tier) before revealing minute 12's trace comparison.

<details>
<summary><strong>Facilitators only: case selection and scoring</strong></summary>

Use the [instructor guide](FACILITATOR.md) to assign different faults, run an escalation drill and score the handoff. For a blind exercise, distribute only `before/`, `ticket.json` and `changes.txt`. Keep the simulator and answer key with the facilitator.

</details>

The Azure track uses a [pinned fork](https://github.com/HendrikTilleman/azure-monitor-lab/tree/a8c2d9d5e7f087a971dc400bdbd5eca17ff949f7) of [Azure-Samples/azure-monitor-lab](https://github.com/Azure-Samples/azure-monitor-lab), downloaded separately under its own license.
