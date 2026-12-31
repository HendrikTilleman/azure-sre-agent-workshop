# Review one repair in Azure SRE Agent

This page has two visits. **Before the fault**, set up the skill once and return to your lab. **After diagnosis**, return to [the approval card](#at-the-approval-card). A skill is a set of instructions for the agent. It does not grant permission to change Azure.

## Before the incident

**Instructor or reviewer:** use a work or school account with **SRE Agent Administrator**. In the [Azure portal](https://portal.azure.com/), open the lab agent resource → **Access control (IAM) → View my access**. If you lack the role, ask the designated reviewer to operate the approval cards. The reviewer also needs permission to edit the specific workflow or web app settings. Keep the agent's workload identity read-only.

1. In [SRE Agent](https://sre.azure.com/), select your lab agent → **Settings → Basics**. Check **Review** mode. If using alerts, also check **Incidents → Triggers & response plans**. The plan must say **Review**, even if the agent already does.
2. Open **Build + setup → Extensions → Tools → Advanced permissions**. Have the administrator check [tool policies](https://learn.microsoft.com/azure/sre-agent/tool-access-policies) for `RunAzCliWriteCommands`. A matching **Allow** can skip review. If a policy blocks the operation or approval cannot be guaranteed, use the operator fallback. Never relax a policy for the demo.
3. Open [SKILL.md](reviewed-repair/SKILL.md) in another tab. On GitHub select **Raw**, then copy the whole file, including the lines between the two `---` markers and all instructions below them.
4. Return to SRE Agent → **Build + setup → Workflows → Agent Canvas** (some versions say **Builder → Agent Canvas**). Select **Create → Skill**. Replace the sample text in the `SKILL.md` editor with what you copied. Verify the name is `reviewed-repair` and select **Create**. If it already exists, select it → **Edit**, replace the contents and save. [Microsoft's skill walkthrough](https://learn.microsoft.com/azure/sre-agent/create-skill) shows the editor.
5. In Azure, [find the deployment outputs](../README.md#find-your-way-around). Copy `workflowId` for Logic App or `webAppId` for Web App. The final segment should match your app's name. Save `reviewCommand` for comparison. **Do not run it yourself.**

**Checkpoint:** `reviewed-repair` appears on Agent Canvas and the reviewer knows which resource can change. Return to [Logic App incident setup](README.md#connect-azure-monitor-before-triggering-the-incident) or [Web App incident setup](webapp/README.md#connect-azure-monitor-before-triggering-the-incident) to choose manual or automatic investigation. Do not submit a repair during setup.

## At the approval card

**Only after the lab's repair preview.** If you were following an automatic investigation, the investigator is deliberately read-only. Open **New chat** with the main agent. Paste the failed run or checkout evidence, the target ID and the preview prompt from section 4 of your lab. Wait for the proposed command. A text recommendation is not an approval card.

Compare the preview with `reviewCommand`. If the target and single change match, send:

> Recheck the same lab target and fault. If unchanged, submit only the previewed repair for one-time Azure approval. After approval, execute it once and verify recovery. Stop if denied, blocked or uncertain. Do not try another tool.

1. In the chat, expand the proposed Azure action to read the entire command. Compare the subscription, resource group, app and value. Reject extra commands, schema changes, explicit restarts or new permissions. Do not select an always-allow option.
2. Select **Deny** on the first action card. Check the next workflow run or try one express checkout. The fault should still be present. If it cleared, stop and investigate who changed it.
3. Ask for a fresh proposal: *The first action was denied. Recheck the evidence and submit the same single repair for review if it is still needed.* Compare the new card again, then select **Approve** once. If asked for [on-behalf-of authorization](https://learn.microsoft.com/azure/sre-agent/permissions#on-behalf-of-obo), the reviewer temporarily authorizes use of their Azure permissions. Check the target and operation before granting it. Typing “yes” in chat does not replace the action card.
4. Expand the tool result. In Azure, open the **Logic App** or **App Service → Activity log**. Set **Timespan** to the last hour and select **Refresh**. Match the successful workflow or site configuration write to the approved time. Allow for log delay. Note the operation, UTC time and agent thread link. Do not infer who approved from the Activity log alone.
5. Return to [Logic App verification](README.md#verify-the-repair) or [Web App verification](webapp/README.md#verify-the-repair). A successful command only proves the write ran, not that customers recovered.

**If blocked:** stop. Do not relax policies or grant broad access. If the result is ambiguous, first check the thread, Activity Log and actual resource state. Only after confirming no action is pending and the fault remains may the authorized operator use the documented fallback. Label that outcome *operator recovery*, not *agent remediation*. Remove the lab skill when the last exercise is finished.

## After the lab

**Participants:** Save the UTC incident window, the evidence that changed your diagnosis, the decision and the result. Do not delete shared resources.

**Instructor or owner:**

1. In SRE Agent → **Incidents → Triggers & response plans**, switch off only the test plan. In **Build + setup → Monitor → Agent consumption**, check usage for the exercise. If another class still needs the agent, leave its shared configuration in place.
2. **Keeping the other lab?** Return to your lab's cleanup section. In Azure → **Resource groups → your lab group → Overview**, check each resource's name and type before removing anything. Keep the group, shared agent, identities, agent workspace and any required permissions.
3. **Finished with both labs?** Have the subscription administrator open **Subscriptions → lab subscription → Access control (IAM) → Role assignments**, filter to **Monitoring Contributor** and verify the lab connector identity. Remove only the temporary assignment created for this workshop if no longer needed. Group deletion does not remove subscription-scoped assignments.
4. Only if the **whole group** is disposable, open **Resource groups → your lab group → Overview → Delete resource group**. Recheck the subscription and inventory, enter the group name, then confirm. Verify the group is gone. Check separately for any billable agent or hosting plan outside the group.
