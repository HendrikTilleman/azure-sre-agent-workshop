# Web App deep dive | The store is up. Why can't I check out?

Parcel & Pine sells a fictional notebook. You can load the storefront and place a standard order. Customers choosing express delivery report a timeout. Can SRE Agent explain why a healthy App Service is losing orders?

This standalone lab uses **real HTTP requests** and a **simulated shipping quote** inside the app. It stores no orders, takes no payment and calls no third-party shipping service. One operator introduces the fault. The public site has no controls that change Azure settings.

## 1. Deploy the storefront

[![Deploy Web App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json)

1. Use an isolated subscription that allows a public HTTPS app, a **Linux Basic B1 App Service plan**, a Log Analytics workspace and a metric alert. All can incur charges. Pick a region with B1 capacity. The app name gets a unique suffix. Use unused names for the dedicated plan, workspace and rule.
2. In a new group, leave agent creation on unless you already have one. New agents run in Sweden Central and require role assignment permissions. To [share your Logic App group](../../README.md#share-one-group-across-both-lite-labs), select that existing group and use its agent. If you already have a lab agent and group, the CLI alternative is `.\lite\deploy.ps1 -Lab webapp -ResourceGroup rg-sre-workshop -ReuseResourceGroup` from your clone. Substitute your group. Use only one deployment method.
3. Review the resources and select **Create**. Save `appUrl`, `webAppId`, `logsWorkspaceId` and `alertRuleName` from **Deployment > Outputs**. Open `agentPortal` or your existing [SRE Agent](https://sre.azure.com/). Verify the agent can read the site and query the **checkout workspace**, which is separate from the agent's own telemetry. Connect that workspace in the agent's log sources if necessary.
4. Complete the [approval setup](../REVIEW.md#before-the-incident). Keep the agent read-only and use **Review**. If you already installed the skill, update it to the Web App version. Never use production data, credentials or customer settings in this public demo.

**Optional automatic investigation:** Before the fault, connect Azure Monitor following the [incident connection guide](https://learn.microsoft.com/azure/sre-agent/azure-monitor-alerts) only with approval for subscription-level Monitoring Contributor. Match your alert rule title and Sev2 in one Review-mode response plan. Otherwise start a chat manually. The alert itself has no notification action group.

## 2. Establish a healthy baseline

Open `appUrl` and wait for the **Parcel & Pine** page. Choose **Run 10 checkouts**. The browser alternates five standard and five express requests. Save the UTC interval and one request ID from each route. Expect 10 confirmations, with express taking longer. If the site cannot start, check the App Service logs and outbound access to the pinned GitHub package before changing any settings.

In the checkout workspace, run [checkout.kql](checkout.kql). Wait for ingestion and match the request IDs to the page. If unavailable, check the site's diagnostic settings and workspace access. Share only the relevant lab results with the agent. Do not mistake an empty table for successful requests.

> Inspect only `<webAppId>` and its checkout logs at `<logsWorkspaceId>`. For this UTC interval, compare the health probe and both checkout routes. Show request counts, latency and errors. Identify a signal that could stay green during a customer outage. Make no changes.

## 3. Introduce the incident

The designated operator changes one app setting in the **lab site**. In **Settings > Environment variables > App settings**, verify `CHECKOUT_TIMEOUT_MS` is `1200`, note UTC time, change it to `300` and apply. Alternatively use Azure Cloud Shell PowerShell:

```powershell
$site = Read-Host 'Paste the webAppId deployment output'
az resource show --ids "$site" --query '{id:id,workshop:tags.workshop}' -o table
```

Confirm the lab subscription, group, site and `sre-lite-checkout` tag before continuing.

```powershell
az webapp config appsettings set --ids "$site" --settings CHECKOUT_TIMEOUT_MS=300 --output none
```

App Service recycles the application. Wait for the homepage to return, then select **Run 10 checkouts** once. Save the new UTC interval and request IDs. Check **Monitor > Alerts** for `sre-checkout-5xx` or your chosen name. It fires on at least three site-wide HTTP 5xx responses within five minutes. Evaluation and log ingestion can lag. Do not generate continuous traffic.

In the alert thread, or a new **Deep investigation** chat, ask:

> Customers report intermittent checkout failures on `<webAppId>`. Compare standard and express outcomes with `/health` in the incident and baseline windows. Correlate the request IDs, console logs, HTTP 5xx metric and Activity Log. Test a site outage, slower quotes and a configuration change. What would disprove your leading hypothesis? Do not change anything.

### Has this happened before?

Save the initial hypothesis. Upload [INC0058312.md](knowledge/INC0058312.md) under **Build + setup > Context > Knowledge sources > Add file** on the lab agent. Wait for **Indexed**. This fictional ServiceNow record needs no ServiceNow connection. In a new chat, repeat the investigation with the same evidence, then ask:

> Search indexed knowledge for an express checkout timeout. Cite the incident, configuration item and change ID. Compare historical facts with today's traces. What would rule out the historical fix? Do not execute it.

Confirm the citation and compare the next diagnostic step with the first chat. If the agent cannot see the current timeout, have the operator confirm just that value in the portal. An old approval does not authorize a new action.

<details>
<summary>Facilitator diagnosis</summary>

The standard quote takes about 80 ms. Express needs about 650 ms. Reducing the deadline from 1200 ms to 300 ms affects only express. Expect five HTTP 200 and five HTTP 504 responses with `quote_timeout`. The dependency did not slow down. `/health` never requests a quote. The app registers real HTTP failures, not fabricated metric values.

</details>

## 4. Restore and verify

In the interactive Review thread, give SRE Agent the incident evidence and the actual `webAppId`:

> Use reviewed-repair for `<webAppId>`. Compare the baseline and current timeout, cite a failed express and healthy standard request, and preview a change to the timeout only. Explain the recycle and how to prove recovery. Do not execute yet.

Compare the proposal with the deployment's `reviewCommand`. This is a **review reference**, not a terminal step:

```text
az webapp config appsettings set --ids "<webAppId>" --settings CHECKOUT_TIMEOUT_MS=1200 --output none
```

Follow the [deny, then approve exercise](../REVIEW.md#at-the-approval-card). Refuse other settings, package changes, scaling or explicit restarts. Once the agent executes the approved action, wait for warm-up and run one fresh batch. Ask:

> Compare the ten new IDs with the failed batch. Show each route's success count, observed budget and latency. Separate the agent's action, the platform recycle and the alert's current state. Is recovery verified?

Verify five standard and five express successes, all with fresh IDs, and the restored 1200 ms budget. The alert may take longer to clear. **Fallback:** if no action is pending, the fault persists and the agent cannot act, the operator restores the setting to `1200` in the portal. Repeat the same checks and record this as manual recovery.

## 5. Clean up

Disable the test response plan, remove the fictional ticket when everyone finishes and review agent usage. Keep shared resources until the last exercise ends. If retaining the Logic App, remove only the dedicated web app, alert, checkout workspace and unused App Service plan. **Stopping the app does not stop plan charges.** Delete the group only if everything in it is disposable.

## Running the app locally

With Node.js 24+ in this folder, run `node --test checkout.test.js` or `node app/server.js` and open `http://localhost:8080`. No dependencies are needed. The Azure template uses [run from package](https://learn.microsoft.com/azure/app-service/deploy-run-package) with a version-pinned `checkout.zip`. When updating the app, package `server.js` and `index.html` at the ZIP root, commit the archive with its source, then point `main.bicep` to that commit and run `lite/build-portal.ps1` before publishing both commits.
