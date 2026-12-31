# Parcel & Pine | Accepted, but never dispatched

> Companion to the [web course](https://hendriktilleman.github.io/azure-sre-agent-workshop/#dispatch). Start there.

This is an optional extension of the [storefront](webapp/README.md), not a second deployment. Follow the [interactive investigation](https://hendriktilleman.github.io/azure-sre-agent-workshop/#dispatch) for specialist instructions, KQL and the incident exercise.

**Send test order** → App Service standard quote → Storage queue `orders` → Consumption Logic App → private blob `dispatch/<requestId>.json`. HTTP 202 means the queue accepted the synthetic ID. A matching receipt represents simulated dispatch. Nothing is shipped. Normal checkout buttons are quote tests only.

## Before starting

1. In the storefront deployment wizard select **Add Parcel & Pine fulfilment** on **Basics**. Use a fresh, dedicated public Azure lab group. The feature is off by default. An existing checkout-only installation or the retired standalone workflow will not acquire the new components. Do not overwrite a running app.
2. Review cost and assignment permissions. The site gains **Storage Queue Data Message Sender** on `orders`. The worker gains **Storage Queue Data Message Processor** on `orders` and **Storage Blob Data Contributor** on `dispatch`. These roles apply even when using an existing agent. The agent receives no additional storage data roles.
3. In the parent deployment save `appUrl`, `webAppId`, `logsWorkspaceId`, `workflowId`, `fulfilmentStorage` and `fulfilmentAlert`. If any are missing or empty, stop. Use a Review-mode lab agent. Set a cleanup deadline.
4. In **App Service → Settings → Environment variables → App settings → Add**, set `FULFILMENT_CODE` to a unique random lab-only value of at least 16 letters and digits. Apply in the editor and on the page. This recycles the app. Use it only on your HTTPS storefront. Never paste it into a prompt, URL or report. It gates the demo button, not access to a production application.
5. Allow role propagation, then select the **Logic App → Overview → Enable**. Each minute it polls for one message, even when idle. Runs and storage incur charges. Check **Runs history**, not just trigger history. If the worker receives 403, check the worker identity and scoped roles. Do not enable shared keys.

## Run the incident

1. Configure the [three read-only specialists](https://hendriktilleman.github.io/azure-sre-agent-workshop/#dispatch-plan). If Azure Monitor is connected, route the exact `fulfilmentAlert` title to `pp-dispatch` with Sev2 and Review. Otherwise record a manual investigation.
2. Refresh the storefront after warm-up. Enter the lab code and select **Send test order** once. Save the 202 ID and UTC. For uncertain outcomes, reconcile app logs and receipts before submitting another order. A new press creates another ID.
3. In **Runs history**, find that ID in `Read_order`. Verify `Read_receipt` returns the same ID with status `dispatched`, then `Acknowledge_order` succeeds. Empty polls are not evidence. If permitted, cross-check the blob using Microsoft Entra authentication. Never share signed run links or pop receipts.
4. With no changes in flight, in **Logic App → Development Tools → Logic app code view**, change only `actions.Dispatch_enabled.inputs` from boolean `true` to `false`. Save and record UTC. Restore within ten minutes, even if alerts lag.
5. Send two orders at least five seconds apart. Compare their IDs with successful quote tests and failed runs at `Dispatch_paused`. Review **Monitoring → Alerts** for more than zero failed runs in five minutes. A message can be invisible for 120 seconds and then retried. Do not dequeue, clear or manually replay it. Failed runs are not unique orders.

## Recovery and shutdown

1. Stop sending. As the authorized operator, check for concurrent changes and restore only `Dispatch_enabled.inputs` to `true`. Never use the checkout repair skill here.
2. Allow for visibility delay and one order per minute. Verify both original receipts and acknowledgements, then a fresh order. A conditional create keeps a retry from overwriting a receipt. The worker verifies the stored ID and status before deleting the queue message. This does not guarantee exactly-once external shipping. Unprocessed messages expire after seven days by default.
3. Disable `dispatch-review`, retire temporary specialists and **Disable** the worker after reconciliation. Remove `FULFILMENT_CODE` and apply twice. Review the alert, storage, role assignments and hosting costs using the [cleanup checklist](REVIEW.md#after-the-lab). Disabling the worker does not delete stored data or stop plan charges.
