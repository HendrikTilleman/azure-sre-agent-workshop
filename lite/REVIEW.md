# Review one repair in Azure SRE Agent

Set this up once per lab agent. If you installed an earlier version of `reviewed-repair`, replace its contents with the current skill before the workshop.

## Before the incident

1. Choose one reviewer with **SRE Agent Administrator** and a work or school account. The reviewer must be able to update the lab workflow (`Microsoft.Logic/workflows/write`) or read and update app settings on the specific lab site (`Microsoft.Web/sites/config/list/action` and `Microsoft.Web/sites/config/write`). Keep the agent's workload identity read-only. If you lack permission, ask the designated lab administrator to review instead.
2. Confirm [Review mode](https://learn.microsoft.com/azure/sre-agent/run-modes) on the agent **and** any incident response plan. Check [tool policies](https://learn.microsoft.com/azure/sre-agent/tool-access-policies) for the Azure CLI write tool. Do not proceed with a matching **Allow** rule (can skip review), a **Deny** rule, an autonomous plan or a write-capable agent identity. Use the manual exercise if review cannot be guaranteed.
3. In **Agent Canvas > Create > Skill**, copy the complete [reviewed-repair SKILL.md](reviewed-repair/SKILL.md), including its front matter, into the editor. Save it and use a new interactive chat with the main agent. See [Create a skill](https://learn.microsoft.com/azure/sre-agent/create-skill). For an alert investigation, carry the evidence into this chat if the responding custom agent is investigation-only.
4. Identify the exact lab resource from the deployment's `workflowId` or `webAppId` output, or copy **Resource ID** from that resource's Azure portal properties. Check the subscription, group and name independently. Never target the whole resource group. The `reviewCommand` output is a comparison aid, **not a command to run yourself**.

## At the approval card

The skill describes the procedure. Azure's native approval and permissions enforce the decision. The first prompt in each lab asks for a read-only preview. After reviewing it, send this second prompt:

> Recheck the same lab target and fault. If unchanged, submit only the previewed repair for one-time Azure approval. After approval, execute it once and verify recovery. Stop if denied, blocked or uncertain. Do not try another tool.

1. Compare the **actual** action card with the lab's expected command. Reject a different ID, extra commands, changed validation, explicit restart commands, new roles or any unrelated write. App Service recycles automatically after an app setting changes. Never choose an always-allow option.
2. For the exercise, **Deny** the first proposal. Confirm no repair ran and the fault persists. Only then explicitly request a fresh proposal. Recheck it, then select **Approve** once. Complete [on-behalf-of authorization](https://learn.microsoft.com/azure/sre-agent/permissions#on-behalf-of-obo) if requested for that operation. Authorization uses the reviewer's Azure permissions; it is not a substitute for reviewing the action.
3. Record the thread, approval decision, tool result and matching Activity Log operation and time. Verify workload evidence independently. A successful command alone does not establish recovery.

**If blocked:** stop. Do not relax policies or grant broad access. If the result is ambiguous, first check the thread, Activity Log and actual resource state. Only after confirming no action is pending and the fault remains may the authorized operator use the documented fallback. Label that outcome *operator recovery*, not *agent remediation*. Remove the lab skill when the last exercise is finished.
