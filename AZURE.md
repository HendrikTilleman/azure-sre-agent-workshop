# Azure SRE Agent | Live workshop

The replay is a separate assessment. This track uses real VM, AKS and web app signals. Neither the Mission Control screen nor the order workload is required. Do not expect the synthetic incident to appear in Azure automatically.

## 0. Instructor preflight

Use an isolated, disposable subscription with an approved budget, region and end date. The deployment includes compute, monitoring, data ingestion and an agent. Stopping compute does not end all charges. Check [current agent billing](https://learn.microsoft.com/azure/sre-agent/pricing-billing) and the Azure pricing calculator before committing. Prefer a shared instructor-operated sandbox if you cannot isolate subscriptions. Do not ask attendees to grant themselves broad roles.

With PowerShell 7, Git, Azure CLI, Bicep, npm and tar available, run from the repository root:

```powershell
.\prepare-azure.ps1
Set-Location .\azure-monitor-lab
git rev-parse HEAD
Get-Content .\docs\STAGE-SRE-AGENT.md
```

This step only prepares files. Read the pinned README prerequisites. Edit the ignored `lab.config.json`: fill `basicConfiguration` for the dedicated tenant, subscription, unused resource group, prefix and regions. Set `advancedConfiguration.stageToggles.enableStageSreAgent` to `true`. Leave unrelated optional stages off. Check the template's region availability. The deployment requires resource creation rights and subscription role assignment authority: the connector gets Monitoring Contributor at **subscription scope**. The agent's action identity is separate. If those scopes are unacceptable, use replay instead.

```powershell
az login
$c = (Get-Content .\lab.config.json -Raw | ConvertFrom-Json).basicConfiguration
az account show --query '{subscription:id,tenant:tenantId,name:name}' -o table
if ((az account show --query id -o tsv) -ne $c.subscriptionId -or
    (az account show --query tenantId -o tsv) -ne $c.tenantId) { throw 'Wrong Azure context' }
if ((az group exists --name $c.resourceGroup) -ne 'false') { throw 'Need a new, dedicated group' }
```

**Deployment starts billing.** Only the instructor runs this block after reviewing the configuration. Allow time before class. The deployment runs its own quota and SKU checks; live capacity and preview APIs can still block it.

```powershell
.\scripts\deploy.ps1
```

After a successful deployment, run `.\scripts\setup-sre-agent.ps1 -SubscriptionId $c.subscriptionId -ResourceGroup $c.resourceGroup`. Stop if required roles, identities or connectors fail verification. Open [the agent portal](https://sre.azure.com/) and the lab's Control Center. Confirm the agent, each plan's Review setting, usage limits, synthetic traffic, current telemetry and the named operator responsible for restoration. Record actual resource names.

## 1. Access, telemetry and investigations

1. Draw the path from an alert to a person and to the agent. Record what the signed-in operator, connector and action identity can each do. Ask the agent to list only lab resources and unreadable data sources without changing anything. Compare to the Azure resource inventory.
2. In the lab Log Analytics workspace run [trace-coverage.kql](trace-coverage.kql). Choose an operation known to call a dependency. Compare a failed and a healthy trace in Application Insights. If empty, check traffic, time, scope, ingestion delay and instrumentation. Child spans can also be absent because of sampling or intermediary spans. Record a baseline before proceeding.
3. The instructor starts **Simulate High CPU** in Lab Operations. Ask for three explanations and the earliest supporting evidence for each. Compare CPU time with the Azure Activity Log and actual customer symptoms. Wait for the self-expiring load to finish. A platform metric alone cannot justify a customer impact claim.

## 2. Knowledge, code and connectors

Create a lab-only skill specifying the service owner, normal request rate, escalation contact and an instruction to separate facts from assumptions. Keep the answer key out. Run the same question with and without it. Grade citations, not response length.

**GitHub:** with instructor consent, follow the [GitHub connector guide](https://learn.microsoft.com/azure/sre-agent/github-connector) using just the approved sample repository and read-only access. Ask how `scripts/break-the-lab.ps1` changes the demo frontend. Check the answer against `git log -1 --oneline -- scripts/break-the-lab.ps1` and `git show HEAD:scripts/break-the-lab.ps1` inside the pinned checkout. Record the returned revision. Compare with the deployment record; if the deployed revision is unknown, say so. Draft a proposed fix and a regression test, not a live change.

**MCP:** if permitted, add an [MCP connector](https://learn.microsoft.com/azure/sre-agent/mcp-connectors) for the Microsoft Learn endpoint `https://learn.microsoft.com/api/mcp`. Limit it to documentation lookup. Ask for the distinction between a response plan and an approval. Check the cited documentation and tool activity. If connectors are unavailable, inspect the local source and Learn pages manually and mark the connector step untested.

## 3. Live incident, guardrails and escalation

1. In the isolated agent, match a real lab alert's severity and title in a Review response plan. Compare the preview against the intended resource. Keep human routing independent. Verify a harmless proposal can be declined; verify the resource is unchanged. Test a policy using a benign lab tag proposal, not production actions.
2. The designated operator records UTC time and runs **Break Lab** once. This disrupts lab VMs, the AKS frontend and synthetic traffic. Observe the alert and thread. If no thread opens, inspect alert state, filter, cooldown, connector and scope. Do not repeatedly inject. Open a manual thread if necessary and identify it as manual.
3. Ask: *Quantify impact per component. Cite two independent signals, report the timeline and any missing data, and propose the smallest reversible response. Change nothing.* Do not accept a single explanation just because alerts arrived together.
4. The operator runs **Restore Lab** even if investigation fails. Check VM state, frontend, error rate and fresh requests against baseline. Restore Lab does not undo arbitrary changes. If still degraded, escalate to the instructor. Complete the [incident handoff](WORKSHOP.md#5-hand-over-and-learn) with actual observations, not replay numbers.
5. Preview a read-only scheduled health report and run it once. Identify its thread and associated usage, then disable the schedule. If testing an HTTP trigger, use the portal's authorized example with synthetic data and an approved identity; check one thread and disable the trigger. Never store credentials in this repo.

## 4. Production decision and cleanup

In [Incident Analytics](https://learn.microsoft.com/azure/sre-agent/track-incident-value), filter by response plan and interval. Record sample size, escalations, median mitigation time and a reviewer quality rating. Compare with the same incident class without agent help. Compute active AAU per investigation from matched usage records; keep fixed cost separate. A single run is not an ROI claim.

Draw two workload subscriptions and a central monitoring subscription. Mark each identity, data boundary, read scope, write scope and alert route. Name the human fallback if the agent or its budget is unavailable. Version one instruction change, replay all three fixtures and require human sign-off before promotion. Revert if it recommends a write without evidence, misroutes an incident or cannot escalate. State when to split production from test.

Disable test plans, hooks, triggers and schedules. Remove temporary integrations and permissions. Export sanitized findings. Inventory the dedicated group and verify subscription and ownership again. Only the owner may run the pinned sample's interactive `.\scripts\teardown.ps1 -ResourceGroup $c.resourceGroup` after verifying that **the entire group** is disposable. Do not opt into shared Network Watcher deletion. Confirm group and agent removal, check subscription-level role assignments and review residual costs. If retaining the environment, document the billing owner and expiry.
