# Web App deep dive | The store is up. Why can't I check out?

> Companion to the [web course](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access). Start there.

Parcel & Pine sells a fictional notebook. You can load the storefront and place a standard order. Customers choosing express delivery report a timeout. Can SRE Agent explain why a healthy App Service is losing orders?

This lab uses **real HTTP requests** and a **simulated shipping quote** inside the app. The normal checkout buttons store no orders. Only the optional [fulfilment exercise](../README.md) queues synthetic order IDs and records dispatch receipts. No payments or real shipments occur.

**Already deployed?** [Find your resources](#find-your-resources) and check your response plan before generating traffic. To create the agent yourself, use the [guided setup](https://hendriktilleman.github.io/azure-sre-agent-workshop/#access).

**Your goal:** explain why the two delivery methods behave differently and prove the repair with new requests. Times ending in `Z` are UTC. Compare the same interval in every tab.

## 1. Deploy the storefront

[![Deploy Web App to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2Fwebapp.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fwebapp%2FcreateUiDefinition.json)

This creates a public app, a Linux Basic B1 hosting plan, a log workspace and an alert. These can incur charges. Use only a lab subscription and fictional data.

1. Click **Deploy to Azure** above. On **Basics**, select the lab subscription. Under **Resource group**, select **Create new**, enter a name and select **OK**. Choose a region with Linux B1 capacity. For [missing orders](../README.md), also select **Add Parcel & Pine fulfilment**. This requires public Azure, Storage, Consumption Logic Apps and permissions to assign workload data roles. Otherwise leave it off.
2. For manual setup, clear **Create a billable Azure SRE Agent** and [create the agent after deployment](https://hendriktilleman.github.io/azure-sre-agent-workshop/#create). Leave it selected to provision an agent in Sweden Central with the workload. This requires role assignment permissions. Existing groups skip agent creation and agent grants, not fulfilment roles.
3. **Automatic investigation:** only with subscription administrator approval, select **Connect Azure Monitor and grant Monitoring Contributor on this subscription**. **Manual investigation:** leave it off. The rule can still fire in Azure Monitor.
4. Click **Next → Lab settings**. Keep the defaults unless a name is in use. Click **Review + create**, check the subscription and group, then **Create**. Wait for **Deployment succeeded**. If it fails, open **Deployment details**, select the failed operation and inspect the error code. Don't deploy a second copy.

### Find your resources

On the completed deployment, open **Outputs**. If you closed the page, follow [Find your way around](../../README.md#find-your-way-around). Copy the values, not the labels.

| Output | Where you'll use it |
|---|---|
| `appUrl` | Open this address in another tab. It shows the Parcel & Pine storefront. |
| `webAppId` | Full resource path for your prompts. The last segment is your **App Service** name. |
| `logsWorkspaceId` | The last segment is the checkout **Log Analytics workspace**, normally `sre-checkout-logs`. This is not the agent's own workspace. |
| `alertRuleName` | Use this exact name for **Title contains** in the response plan. |
| `agentPortal` | Open this link. If blank, select the original agent at [sre.azure.com](https://sre.azure.com/). |
| `reviewCommand` | Compare this with the proposed fix in section 4. Do not run it yourself. |

Complete [Before the incident](../REVIEW.md#before-the-incident) once. **Stop** if you can't identify the site or agent, or if you cannot restore the setting.

### Connect Azure Monitor before triggering the incident

The template always creates the alert. With the checkbox selected it also configures the Azure Monitor incident platform, connector and subscription role. **The response plan still needs to be created in SRE Agent.** The Application Insights and Log Analytics connectors alone do not route alerts. No action group is needed for the SRE Agent scanner.

**If incident routing is unavailable:** continue to [section 2](#2-establish-a-healthy-baseline) and use **New chat** in section 3. Record routing as untested. Creating the agent manually does not prevent you from setting up automatic routing.

**Automatic investigation:** complete these steps before changing the timeout. The [Azure Monitor connector](https://learn.microsoft.com/azure/sre-agent/azure-monitor-alerts) needs **Monitoring Contributor on the subscription**. The response plan tells the agent which alerts to accept and whether it must ask before acting.

1. Open [SRE Agent](https://sre.azure.com/) and select your lab agent. In the left navigation, select **Incidents → Triggers & response plans**.
2. If **Azure Monitor connected** is already shown, verify the subscription and go to step 4. Otherwise select **Connect an incident platform → Azure Monitor**, choose the checkout subscription and select **Save**. Do not disconnect a different platform on a shared agent. No workload redeployment is required.
3. If access is missing, ask the subscription administrator to open **Subscriptions → lab subscription → Access control (IAM) → Check access**. Check the identity used by the connector. The template uses the agent's **system-assigned** identity. If approved, select **Add → Add role assignment → Monitoring Contributor → Members → Managed identity** and select that identity. Verify the scope and select **Review + assign**. Allow time for propagation, reconnect if needed and confirm **Azure Monitor connected**. Do not grant both identities the role.
4. If a plan already matches your rule, verify the settings below rather than creating a duplicate. If you need a response subagent (the investigator that receives the alert), open **Build + setup → Workflows → Agent Canvas** or **Builder → Agent Canvas**. Select **Create → Custom Agent**. Enter `checkout-investigator` for **Name** and paste this into **Instructions**:

   > Compare express and standard checkout logs against the last healthy interval. Report the evidence and propose a reversible fix. Do not execute changes.

5. Select **Create**, then return to **Incidents → Triggers & response plans**. Select **Add an incident response plan** or **Create a response plan**.

| Field | Value |
|---|---|
| Incident response plan name | `checkout-review` |
| Severity | **Sev2 / Warning** |
| Title contains | `sre-checkout-5xx` or the exact `alertRuleName` deployment output |
| Response subagent | `checkout-investigator` or your existing lab investigator |
| Agent autonomy level | **Review** (set this explicitly, even if the agent is in Review mode) |

Select **Next → Last 7 days**. Check any matches against the lab site. An empty preview is normal before the first alert. Select **Create**. **Checkpoint:** the connection says **Azure Monitor connected** and the plan shows **On** and **Review**. [Microsoft's walkthrough](https://learn.microsoft.com/azure/sre-agent/automate-incidents) shows the screens.

**Already triggered the fault?** Check **Azure portal → Monitor → Alerts → Monitor condition**. If it still says **Fired**, check existing threads rather than sending more traffic. If it says **Resolved**, the earlier alert may not open a thread retroactively. Once the plan is on, confirm the timeout is still `300` and run one new batch. A resolved alert can mean the failures aged out of the window, not that checkout recovered.

## 2. Establish a healthy baseline

Keep four tabs open: **App Service** for configuration, **Parcel & Pine** for traffic, **Logs** for individual requests and **SRE Agent** for the investigation. A baseline is a sample of healthy traffic to compare with the incident.

1. **Azure portal:** Open **Resource groups → your lab group → the App Service** (`sre-checkout-…` by default). Choose the web app, not the App Service plan. On **Overview**, select **Browse**.
2. **Parcel & Pine:** In the storefront tab, click **Run 10 checkouts** beside the health indicator. Wait for **10 of 10 confirmed in this run** under **Request history**. Save the UTC time and one request ID each for standard and express. The newest entries are at the top. If the storefront does not load, check App Service logs and access to the pinned GitHub package before continuing.
3. **Logs:** In another [Azure portal](https://portal.azure.com/) tab, search for **Resource groups**. Open your lab group → `sre-checkout-logs` → **Logs**. Close the sample query window if it appears. In the editor's upper-right menu, change **Simple mode** to **KQL mode**. KQL is the language Azure uses to search log records.
4. Open [checkout.kql](checkout.kql) on GitHub. Select **Copy raw file**, or select **Raw** and copy the whole query. Return to **Logs**, replace the editor contents, select **Run** and open **Results**. Leave this tab open and rerun the same query after each batch.

| Result column | How to read it |
|---|---|
| `utc`, `requestId` | Match the long ID at the end of the storefront row to a single request. |
| `route`, `status` | Look for both `standard` and `express` with `200` (success). This query excludes `/health`. |
| `budgetMs`, `quoteMs`, `elapsedMs` | The deadline the process actually used, the simulated quote duration and the measured request time, all in milliseconds. |

**Checkpoint:** Find a matching express row with `budgetMs=1200` and `status=200`. If it hasn't arrived, allow for ingestion and click **Run** again. The query looks back 30 minutes. If the table is missing, open **App Service → Monitoring → Diagnostic settings** and check that `checkout-requests` sends console logs to the checkout workspace. Don't change the timeout until you have a baseline.

**SRE Agent:** Open [sre.azure.com](https://sre.azure.com/), select your lab agent → **New chat**. Replace both placeholders with the full output values, add the UTC interval and `/health` result you saw on the page, then send:

> Inspect only `<webAppId>` and its checkout logs at `<logsWorkspaceId>`. For this UTC interval, compare the health probe and both checkout routes. Show request counts, latency and errors. Identify a signal that could stay green during a customer outage. Make no changes.

## 3. Introduce the incident

### Change the timeout

A timeout is the maximum time the app waits for a shipping quote. Changing the setting restarts the app. It does **not** place any orders. Choose the portal steps below or the optional command, not both.

1. In the **App Service** tab, select **Settings → Environment variables → App settings**. Select `CHECKOUT_TIMEOUT_MS`. Confirm the starting value is `1200` and note the UTC time.
2. Enter `300` and select **Apply** in the editor. Then select **Apply** on the Environment variables page and confirm the restart if prompted.
3. Select **Refresh** in the toolbar and **Show value** for that setting. A saved value of `300` does not mean the running app has picked it up yet. Continue to [check the running app](#check-the-running-app).

<details>
<summary>Alternative: change the setting in Azure Cloud Shell PowerShell instead of the portal</summary>

In the Azure portal header, select **Cloud Shell** (`>_`) → **PowerShell**. If prompted, choose the lab subscription. Paste each block separately.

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

**What to expect under Request history** (the newest rows are first):

| Stage | `/health` | Standard | Express | Batch result |
|---|---|---|---|---|
| Before the change | 200 | 200 | 200 | 10 of 10 confirmed |
| Once the app uses 300 ms | 200 | 200 | 504 (timeout) | 5 of 10 confirmed |
| After recovery | 200 | 200 | 200 | 10 of 10 confirmed |

1. Return to **Parcel & Pine**. Click **Try express checkout** once. Look at the **newest express row** under **Request history**, not the `/health` indicator. Wait for **HTTP 504 · quote_timeout** before running a batch. `/health` stays green because it does not request a delivery quote.
2. **Still HTTP 200?** In the **Logs** tab, rerun the query and match the new request ID. If `budgetMs` is `1200`, that request still used the old timeout. Allow a few minutes for the app to restart, then try one express checkout again. If it persists, compare the storefront hostname with **App Service → Overview → Default domain** and verify the saved setting on that exact app. Do not keep running batches.
3. Once express returns 504, click **Run 10 checkouts** once. Expect **5 of 10 confirmed**: five standard HTTP 200 responses and five express HTTP 504 responses. Save the new UTC interval and request IDs. Verify `budgetMs=300` for those IDs.

### Find the alert and investigate

1. **Chart the failures.** In the App Service tab, select **Monitoring → Metrics**. Confirm **Scope** shows the web app. Choose **Metric → HTTP Server Errors** (`Http5xx`), **Aggregation → Sum**, **Last hour** and a one-minute time granularity. A 504 is a server error. Expect a spike around the batch time. This chart counts all site errors, not just express orders.
2. **Find the alert.** Select **Monitoring → Alerts** on the same app. Choose the last hour and include both **Fired** and **Resolved**. Select **Refresh**, then open `sre-checkout-5xx` or your chosen rule name. Record the target, severity and time. The condition is three or more HTTP 5xx responses in five minutes. Allow several minutes for evaluation.
3. **If the list is empty**, select **Alert rules** on that page. Verify the rule is enabled and targets the web app. Return to **Alerts** for actual occurrences. **Monitor condition** tells you whether the threshold is still exceeded. **Alert state** (New, Acknowledged or Closed) tracks how people handled it.
4. **Find the change.** Open **App Service → Activity log**, choose the last hour and select **Refresh**. Open the successful configuration write. Compare its timestamp with the first failed request. This records when the setting was saved, not when every process started using it.

**Automatic path:** In **SRE Agent → Incidents**, find the alert title and open its investigation. Note what the agent discovered before you added a prompt. Allow a few minutes for scanning. Repeated alerts may join an existing thread. If nothing opens, [check the connector and response plan](#connect-azure-monitor-before-triggering-the-incident).

**Manual path:** In **SRE Agent → New chat**, select the **Deep investigation** icon beside the message box before sending. Confirm the investigation if prompted. This authorizes analysis, not a repair. On either path, include the UTC window, a failed express ID and a successful standard ID:

> Customers report intermittent checkout failures on `<webAppId>`. Compare standard and express outcomes with `/health` in the incident and baseline windows. Correlate the request IDs, console logs, HTTP 5xx metric and Activity Log. Test a site outage, slower quotes and a configuration change. What would disprove your leading hypothesis? Do not change anything.

### Has this happened before?

Save the agent's first explanation before uploading the fictional record. A new chat does not clear indexed knowledge. If the ticket is already indexed, record that the agent had access to it. No ServiceNow connection is required.

1. Open [INC0058312.md](knowledge/INC0058312.md) on GitHub and select **Download raw file**. Keep the `.md` extension.
2. In the same lab agent, open **Build + setup → Context → Knowledge sources → Add file**. Browse to the downloaded file, then select **Add file** again. Refresh the list until its status is **Indexed**.
3. Select **New chat**. Repeat the investigation prompt with the same time range and IDs. Do not paste the ticket or previous answer. Then ask:

> Search indexed knowledge for an express checkout timeout. Cite the incident, configuration item and change ID. Compare historical facts with today's traces. What would rule out the historical fix? Do not execute it.

Confirm the citation and compare the next diagnostic step with the first chat. If the agent cannot see the current timeout, confirm just that value in the portal. An old approval does not authorize a new action.

<details>
<summary>Check your diagnosis against the expected behavior</summary>

The standard quote takes about 80 ms. Express needs about 650 ms. Reducing the deadline from 1200 ms to 300 ms affects only express. Expect five HTTP 200 and five HTTP 504 responses with `quote_timeout`. The dependency did not slow down. `/health` never requests a quote. The app registers real HTTP failures, not fabricated metric values.

</details>

## 4. Restore and verify

In **SRE Agent → New chat**, use the main agent, not the investigation-only subagent. Include the incident time, two example request IDs, the current `budgetMs` and your full `webAppId`:

> Use reviewed-repair for `<webAppId>`. Compare the baseline and current timeout, cite a failed express and healthy standard request, and preview a change to the timeout only. Explain the recycle and how to prove recovery. Do not execute yet.

Compare the proposal with the deployment's `reviewCommand`. This is a **review reference**, not a terminal step:

```text
az webapp config appsettings set --ids "<webAppId>" --settings CHECKOUT_TIMEOUT_MS=1200 --output none
```

Follow the [deny, then approve exercise](../REVIEW.md#at-the-approval-card). Refuse other settings, package changes, scaling or explicit restarts. Return here after checking the action result.

### Verify the repair

1. In **Parcel & Pine**, click **Try express checkout**. Wait for a new express `200 · confirmed`. If it still returns `504`, check its log row for the old `300` budget and allow time for the app to restart. Do not approve a second write.
2. Click **Run 10 checkouts** once. Expect **10 of 10 confirmed**. In **Logs**, click **Run** and match the new requests by UTC time and ID. Look for five standard and five express successes at `budgetMs=1200`.
3. Open **App Service → Monitoring → Alerts → Refresh**. Record the monitor condition separately. The five-minute window may still include failures, or it may have cleared before the repair because traffic stopped.
4. Return to the repair chat and include the interval and IDs from this new batch. Ask:

> Compare the ten new IDs with the failed batch. Show each route's success count, observed budget and latency. Separate the agent's action, the platform recycle and the alert's current state. Is recovery verified?

**Operator fallback:** Only if no action is pending, the fault persists and the agent cannot act, [repeat the setting change](#change-the-timeout) with `1200` instead of `300`. Repeat the checks above and record manual recovery.

## 5. Clean up

In SRE Agent, open **Incidents → Triggers & response plans**, turn off `checkout-review` and confirm it shows **Off**. Under **Build + setup → Context → Knowledge sources**, remove only the ticket you added. If continuing to [fulfilment](../README.md), keep the store and agent. Otherwise follow the [cleanup checklist](../REVIEW.md#after-the-lab). **Stopping the app does not stop plan charges.**

## Running the app locally

With Node.js 24+ in this folder, run `node --test checkout.test.js` or `node app/server.js` and open `http://localhost:8080`. No dependencies are needed. The Azure template uses [run from package](https://learn.microsoft.com/azure/app-service/deploy-run-package) with a version-pinned `checkout.zip`. When updating the app, package `server.js` and `index.html` at the ZIP root, commit the archive with its source, then point `main.bicep` to that commit and run `lite/build-portal.ps1` before publishing both commits.
