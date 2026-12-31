# Web App deep dive | The store is up. Why can't I check out?

Parcel & Pine sells a fictional notebook. You can load the storefront and place a standard order. Customers choosing express delivery report a timeout. Can SRE Agent explain why a healthy App Service is losing orders?

This standalone lab uses **real HTTP requests** and a **simulated shipping quote** inside the app. It stores no orders, takes no payment and calls no third-party shipping service. One operator introduces the fault. The public site has no controls that change Azure settings.

## 1. Deploy the storefront

[![Deploy Web App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json)

1. Use an isolated subscription that allows a public HTTPS app, a **Linux Basic B1 App Service plan**, a Log Analytics workspace and a metric alert. All can incur charges. Pick a region with B1 capacity. The app name gets a unique suffix. Use unused names for the dedicated plan, workspace and rule.
2. In a new group, leave agent creation on unless you already have one. New agents run in Sweden Central and require role assignment permissions. To [share your Logic App group](../../README.md#share-one-group-across-both-lite-labs), select that existing group and use its agent. If you already have a lab agent and group, the CLI alternative is `.\lite\deploy.ps1 -Lab webapp -ResourceGroup rg-sre-workshop -ReuseResourceGroup` from your clone. Substitute your group. Use only one deployment method.
3. **For automatic investigations with a new agent:** on **Basics**, select **Connect Azure Monitor and grant Monitoring Contributor on this subscription** only with subscription administrator approval. It is off by default. This option needs subscription deployment and role assignment permissions. Existing groups skip this step.
4. Review the resources and select **Create**. Save `appUrl`, `webAppId`, `logsWorkspaceId`, `alertRuleName` and `incidentSetup` from **Deployment > Outputs**. Open `agentPortal` or your existing [SRE Agent](https://sre.azure.com/). Verify the agent can read the site and query the **checkout workspace**, which is separate from the agent's own telemetry. Connect that workspace in the agent's log sources if necessary.
5. Complete the [approval setup](../REVIEW.md#before-the-incident). Keep workload access read-only and use **Review**. If you already installed the skill, update it to the Web App version. Never use production data, credentials or customer settings in this public demo.

### Connect Azure Monitor before triggering the incident

The template always creates the alert. With the checkbox selected it also configures the Azure Monitor incident platform, connector and subscription role. **The response plan still needs to be created in SRE Agent.** The Application Insights and Log Analytics connectors alone do not route alerts. No action group is needed for the SRE Agent scanner.

For automatic investigation, complete these steps once per agent and subscription. The [Azure Monitor connector](https://learn.microsoft.com/azure/sre-agent/azure-monitor-alerts) needs **Monitoring Contributor on the subscription** for its managed identity. This is broader than reading the lab group. Only proceed with administrator approval in an isolated subscription. Otherwise use **New chat** in step 3 and label the investigation manual.

1. Open [SRE Agent](https://sre.azure.com/) and select your lab agent. In the left navigation, select **Incidents → Triggers & response plans**.
2. If **Azure Monitor connected** is already shown, verify the subscription and go to step 4. Otherwise select **Connect an incident platform → Azure Monitor**, choose the checkout subscription and select **Save**. Do not disconnect a different platform on a shared agent. No workload redeployment is required.
3. If access is missing, ask the subscription administrator to open **Subscriptions → lab subscription → Access control (IAM) → Check access**. Check the identity used by the connector. The template uses the agent's **system-assigned** identity. If approved, select **Add → Add role assignment → Monitoring Contributor → Members → Managed identity** and select that identity. Verify the scope and select **Review + assign**. Allow time for propagation, reconnect if needed and confirm **Azure Monitor connected**. Do not grant both identities the role.
4. Check for overlapping plans. If you need a response subagent, go to **Builder → Agent Canvas → Create → Custom Agent**, name it `checkout-investigator`, enter `Compare express and standard checkout logs against the last healthy interval. Report the evidence and propose a reversible fix. Do not execute changes.` and select **Create**. Return to **Incidents → Triggers & response plans** and select **Add an incident response plan** or **Create a response plan**.

| Field | Value |
|---|---|
| Incident response plan name | `checkout-review` |
| Severity | **Sev2 / Warning** |
| Title contains | `sre-checkout-5xx` or the exact `alertRuleName` deployment output |
| Response subagent | `checkout-investigator` or your existing lab investigator |
| Agent autonomy level | **Review** (set this explicitly, even if the agent is in Review mode) |

5. Select **Next → Last 7 days**. Check any matches against the lab site. An empty preview is normal before the first alert. Select **Create** and verify the plan shows **On** and **Review**. [Microsoft's walkthrough](https://learn.microsoft.com/azure/sre-agent/automate-incidents) shows the screens.

**Already triggered the fault?** Check **Azure portal → Monitor → Alerts → Monitor condition**. If it still says **Fired**, check existing threads rather than sending more traffic. If it says **Resolved**, the earlier alert may not open a thread retroactively. Once the plan is on, confirm the timeout is still `300` and run one new batch. A resolved alert can mean the failures aged out of the window, not that checkout recovered.

## 2. Establish a healthy baseline

Keep these tabs open so you can switch between configuration, customer traffic and evidence:

1. **Azure portal:** Open **Resource groups → your lab group → the App Service** (`sre-checkout-…` by default). Choose the web app, not the App Service plan. On **Overview**, select **Browse**.
2. **Parcel & Pine:** In the storefront tab, click **Run 10 checkouts** beside the health indicator. Wait for **10 of 10 confirmed in this run** under **Request history**. Save the UTC time and one request ID each for standard and express. The newest entries are at the top. If the storefront does not load, check App Service logs and access to the pinned GitHub package before continuing.
3. **Logs:** In another Azure portal tab, open **Resource groups → your lab group → `sre-checkout-logs` → Logs**. Use the checkout workspace, not the agent workspace. Switch to **KQL mode** if needed, paste [checkout.kql](checkout.kql) and select **Run**. Match a request ID from the page and confirm `budgetMs` is `1200`. If the row hasn't arrived, wait for ingestion and rerun the query.
4. **SRE Agent:** Open [sre.azure.com](https://sre.azure.com/), select your lab agent and choose **New chat**. Replace the IDs in the prompt with the deployment outputs and include the UTC interval from step 2.

> Inspect only `<webAppId>` and its checkout logs at `<logsWorkspaceId>`. For this UTC interval, compare the health probe and both checkout routes. Show request counts, latency and errors. Identify a signal that could stay green during a customer outage. Make no changes.

## 3. Introduce the incident

### Change the timeout

1. In the **App Service** tab, select **Settings → Environment variables → App settings**. Select `CHECKOUT_TIMEOUT_MS`. Confirm the starting value is `1200` and note the UTC time.
2. Enter `300` and select **Apply** in the editor. Then select **Apply** on the Environment variables page and confirm the restart if prompted.
3. Select **Refresh** in the toolbar and **Show value** for that setting. A saved value of `300` does not mean the running app has picked it up yet. Continue to [check the running app](#check-the-running-app).

<details>
<summary>Alternative: change the setting in Azure Cloud Shell PowerShell instead of the portal</summary>

```powershell
$site = Read-Host 'Paste the webAppId deployment output'
az resource show --ids "$site" --query '{id:id,workshop:tags.workshop}' -o table
```

Confirm the lab subscription, group, site and `sre-lite-checkout` tag before continuing.

```powershell
az webapp config appsettings set --ids "$site" --settings CHECKOUT_TIMEOUT_MS=300 --output none
```

</details>

### Check the running app

1. Return to **Parcel & Pine**. Click **Try express checkout** once. Look at the **newest express row** under **Request history**, not the `/health` indicator. Wait for **HTTP 504 · quote_timeout** before running a batch. `/health` stays green because it does not request a delivery quote.
2. **Still HTTP 200?** In the **Logs** tab, rerun the query and match the new request ID. If `budgetMs` is `1200`, that request still used the old timeout. Allow a few minutes for the app to restart, then try one express checkout again. If it persists, compare the storefront hostname with **App Service → Overview → Default domain** and verify the saved setting on that exact app. Do not keep running batches.
3. Once express returns 504, click **Run 10 checkouts** once. Expect **5 of 10 confirmed**: five standard HTTP 200 responses and five express HTTP 504 responses. Save the new UTC interval and request IDs. Verify `budgetMs=300` for those IDs.

### Find the alert and investigate

In the Azure portal, open **Monitor → Alerts**, filter to the lab resource group and the last hour, then select `sre-checkout-5xx` or your chosen alert name. The threshold is three site-wide HTTP 5xx responses in five minutes. One failed express request alone is not enough. Allow time for evaluation and select **Refresh**.

In **SRE Agent → Incidents**, look for the alert title and open the matching investigation. Allow a few minutes for scanning. Repeated alerts may join an existing thread. If you see a fired alert but no investigation, [check the connector and response plan](#connect-azure-monitor-before-triggering-the-incident). For manual investigation, select **New chat**, turn on **Deep investigation** and ask:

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

Disable the test response plan, remove the fictional ticket when everyone finishes and review agent usage. Before deleting the agent, have the administrator remove the lab-only subscription role assignment if no other lab needs it. Deleting a resource group does not remove subscription-scoped grants. If retaining the Logic App, remove only the dedicated web app, alert, checkout workspace and unused App Service plan. **Stopping the app does not stop plan charges.** Delete the group only if everything in it is disposable.

## Running the app locally

With Node.js 24+ in this folder, run `node --test checkout.test.js` or `node app/server.js` and open `http://localhost:8080`. No dependencies are needed. The Azure template uses [run from package](https://learn.microsoft.com/azure/app-service/deploy-run-package) with a version-pinned `checkout.zip`. When updating the app, package `server.js` and `index.html` at the ZIP root, commit the archive with its source, then point `main.bicep` to that commit and run `lite/build-portal.ps1` before publishing both commits.
