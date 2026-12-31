# VM deep investigation | The service is green, but work is piling up

One Ubuntu VM runs a small `systemd` worker. Every ten seconds it accepts a sample order and tries to record up to four completions. After a release the process keeps running, yet receipts stop. Can Azure SRE Agent distinguish a capacity problem from a guest configuration change?

This is a standalone live exercise. You don't need the Logic App, AKS or the full Monitor Lab. Use the same lab SRE Agent in **Review** mode. The operator supplies guest evidence on request. Azure Reader access alone does not grant shell access.

## 1. Operator setup

[![Deploy VM to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fvm%2Fworker.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fvm%2FcreateUiDefinition.json)

The worker bootstrap is embedded. The VM has a Standard public IP for outbound access and denies inbound connections. In a new group, the wizard defaults to creating a billable SRE Agent in Sweden Central. If you started with the Logic App, [select its existing lab group](../../README.md#share-one-group-across-both-lite-labs) to add the VM and its supporting resources without creating another agent.

Select your lab subscription and check that the VM and network resource names are unused. The default is `Standard_B2ats_v2` (Basv2, 2 vCPUs, 1 GiB RAM). If unavailable, choose another x64 size supported in your region and subscription.

For a **new VM**, under **SSH public key source**, choose **Generate new key pair** and use an unused key name. If the portal passes only the name, the template reads the generated SSH public key in the deployment group. Alternatively, select a public key stored in Azure or paste your own public key. Never paste a private key.

> **`InvalidParameter` on `keyData` or a missing SSH key resource?** Check the deployment and group before retrying. If the VM does not exist, choose **Use existing public key** and paste one full line from your `.pub` file, including `ssh-rsa` or `ssh-ed25519`. You can also copy the public key from an [Azure SSH key resource](https://learn.microsoft.com/azure/virtual-machines/ssh-keys-portal). Do not paste a key name, fingerprint or `.pem` file. If the group already exists, verify whether the first deployment created the agent; the existing-group wizard skips agent creation.

> [!IMPORTANT]
> **Retrying after `PropertyChangeNotAllowed` on `linuxConfiguration.ssh.publicKeys`?** Check the resource group for `sre-orders-vm` (or your chosen name). If it is your running lab VM, go to [Check the worker](#check-the-worker) instead of redeploying. The template leaves an existing VM unchanged: it does not install a newly generated key, repair a failed VM or rerun cloud-init. Check any failed deployment operations separately. For a second VM, use distinct VM, disk and network resource names. Do not delete a shared group.

Review costs and select **Review + create → Create**. For a new key, select **Download private key and create resource** and store the downloaded file securely. The lab uses VM Run Command, so you won't need to connect over SSH. Open the `agentPortal` deployment output if you created an agent.

The VM, OS disk, virtual network, subnet, network security group, inbound rule, public IP, network interface and IP configuration each have an editable default name. Changing the VM name also sets its Linux hostname; the other names are independent.

After deployment, open Azure Cloud Shell in PowerShell. Run `az account set --subscription <subscription-id>`, set `$vmGroup` to your deployed group name and `$vm` to the **vmName** output (default `sre-orders-vm`). Use that name in the investigation prompt. Skip the manual deployment and [check the worker](#check-the-worker).

### Manual deployment

This example creates a new group. For an existing Lite group, use the [reuse command](../../README.md#share-one-group-across-both-lite-labs) instead.

Use PowerShell 7 and Azure CLI from the repository root, with an isolated subscription selected. Check the account before proceeding. This creates a billable Ubuntu VM, disk, network and Standard public IP for outbound connectivity, with no SSH allow rule. The CLI generates SSH keys locally if absent. No SSH session is required. If public IPs are prohibited, use an approved outbound network instead or skip this exercise.

```powershell
az account show --query '{name:name,id:id,tenant:tenantId}' -o table
```

```powershell
$vmGroup = "rg-sre-vm-$([guid]::NewGuid().ToString('N').Substring(0,8))"
$vm = 'sre-orders-vm'
az group create -n $vmGroup -l westeurope --output none
if ($LASTEXITCODE -ne 0) { throw 'Group creation failed' }
az vm create -g $vmGroup -n $vm --image Ubuntu2204 --size Standard_B2ats_v2 `
  --admin-username labadmin --generate-ssh-keys --nsg-rule NONE `
  --public-ip-sku Standard --storage-sku StandardSSD_LRS `
  --custom-data .\lite\vm\bootstrap.sh --output none
if ($LASTEXITCODE -ne 0) { throw 'Check VM provisioning, regional SKU availability and quota' }
$vmGroup
```

### Check the worker

Open the original agent if you reused the group. Verify it can read the VM and [configure access](https://learn.microsoft.com/azure/sre-agent/create-and-set-up) only if missing. Complete the [one-time skill and approval setup](../REVIEW.md#before-the-incident). Keep [VM Run Command](https://learn.microsoft.com/azure/virtual-machines/linux/run-command) permission with the operator. The agent requests temporary authorization for the single restore action. Run Command executes as root, so review the entire script, not just the VM name. Keep this PowerShell session open.

```powershell
function Invoke-WorkshopVM {
    param([Parameter(Mandatory)][ValidateSet('status','release','evidence','restore')][string]$Action)
    az vm run-command invoke -g $vmGroup -n $vm --command-id RunShellScript `
      --scripts "/usr/local/sbin/sre-lab $Action" --query 'value[].message' -o tsv
    if ($LASTEXITCODE -ne 0) { throw 'VM Run Command failed' }
}
Invoke-WorkshopVM status
```

Wait for cloud-init to finish if the helper is not yet present. Verify the output, not just the CLI exit code: look for `active` and increasing, normally equal `received` and `completed` counters across two samples. If initialization failed, stop here. Run Command can take a minute per invocation.

## 2. Introduce the incident

Record the baseline and run these commands one at a time. The release affects only the lab's receipt directory. Allow at least 30 seconds before taking a second reading.

```powershell
Invoke-WorkshopVM release
Start-Sleep -Seconds 30
Invoke-WorkshopVM status
```

Share the UTC readings and group name, not the implementation. Start **Deep investigation** in [Azure SRE Agent](https://sre.azure.com/):

> Order completions stopped on sre-orders-vm in `<group>`. The service reports active. Compare the two readings below. Check VM availability, CPU, disk metrics and Activity Log changes around the first divergence. Test at least three explanations. What evidence is still missing? Do not change anything or execute guest commands.

Ask the group to predict what a stopped process, a full disk and a failed write would each look like. A Run Command event proves an operation occurred, not what it changed. Platform disk throughput is not guest free space.

### Has this happened before?

This optional exercise uses a fictional ServiceNow incident linked to a CMDB configuration item. It needs no ServiceNow connection. **Before uploading**, save the agent's first hypothesis and the next check it requested. Do not invoke the repair skill yet.

1. Download [INC0042719.md](knowledge/INC0042719.md) using **Download raw file**. Upload just this file, not the workbook or skill.
2. On the lab agent, go to **Build + setup → Context → Knowledge sources → Add file**. Upload the Markdown file and wait for **Indexed**. In a shared class the instructor does this once, after every team has saved its first answer. See [Microsoft's upload guide](https://learn.microsoft.com/azure/sre-agent/tutorial-upload-knowledge-document).
3. Start a **new chat** on the same agent. Repeat the original investigation prompt with the same two UTC readings. Do not paste the ticket, its number or the earlier answer. Then ask:

> Search indexed knowledge for a previous incident where the order worker stayed active but receipts stopped. Cite the source file, incident number, configuration item and related change. What did the team learn? Which check would you prioritize now, and what finding would rule out that old fix? Separate historical facts from current evidence. Do not make changes.

**Compare the answers.** Did history change the next check? Verify the cited change against the file. A correct guess about permissions is not proof of retrieval. If no source is found, confirm indexing on the right agent and search by filename. Record whether that hint was needed. Continue with the live investigation even if retrieval fails.

## 3. Investigate inside the VM

```powershell
Invoke-WorkshopVM evidence
```

Give the agent the lab output. It includes the service identity and restart count, available disk space, directory modes and change times, recent journal messages and counters.

> Reconcile these guest observations with the Azure timeline. Which operation fails, under which identity, and why can the service remain active? Calculate the backlog and estimate how quickly it can drain with one arrival and four completions per ten seconds. Propose a narrow reversible fix. Explain why restarting or resizing the VM might fail. Do not execute.

If you used incident history, ask for a three-column comparison: **Previous incident | Current guest evidence | Match, conflict or unknown**. Do not proceed to repair on the strength of an old ticket. If the current evidence conflicts or is incomplete, investigate further.

<details>
<summary><strong>Facilitator diagnosis</strong></summary>

The release changes the receipt directory from `0750` to `0550`. The worker can still read the previous count, but cannot create the temporary file used to commit the next receipt. Its retry loop keeps the unit active. Compare the directory change time, journal errors and service identity before attributing the failure to the release. Do not grant broader permissions or restart the VM.

</details>

## 4. Restore and verify

Wait for the evidence command to finish. In the interactive Review thread, replace `<vmId>` with the full lab VM resource ID. Include the two readings and recent guest evidence if you changed threads.

> Use reviewed-repair for `<vmId>`. This is the workshop VM with the supplied helper. Check the evidence, show the exact restore command and explain the recovery criteria. Preview only. Do not run additional guest commands.

**Review reference, not a terminal step.** Compare the action card to `reviewCommand` in the deployment outputs or the following. The entire guest script must be the single installed helper invocation. Deny any other guest code, restart, resize or permission grant.

```text
az vm run-command invoke --ids "<vmId>" --command-id RunShellScript --scripts "/usr/local/sbin/sre-lab restore"
```

Follow the [deny, then approve exercise](../REVIEW.md#at-the-approval-card). After execution, inspect the command output and error stream. A successful Azure operation alone is not proof of recovery.

<details>
<summary>Operator fallback only if the agent cannot complete the repair</summary>

Cancel pending proposals. Confirm no Run Command is in flight and the original fault remains. Only then run `Invoke-WorkshopVM restore` once and record a manual recovery.

</details>

**Verify independently.** The operator collects evidence after the repair, one command at a time:

```powershell
Invoke-WorkshopVM evidence
Invoke-WorkshopVM status
Invoke-WorkshopVM status
```

Share these results with the agent. Repeat status checks if the queue is still draining. Distinguish the agent's repair from your own evidence calls in the Activity Log.

> Compare these readings to the incident. Did mode return to 0750? Did completions increase with no backlog across two successive samples? Check for new write errors after the repair and report what remains unverified. Do not run any more commands.

**Close the loop:** Ask the agent to draft a new incident note in chat. Link the previous incident, distinguish what it suggested from what today's evidence proved, and propose one preventive check. Review the draft without overwriting the historical record.

## 5. Clean up

After all teams finish, remove the fictional incident from the lab agent's Knowledge sources if you want to repeat the exercise without that context. For a clean comparison, use an agent without earlier workshop memories or an indexed copy of this repository.

**Keeping the Logic App or adding it later?** Keep the group, shared agent, monitoring resources and permissions. Remove only the lab VM and its dedicated disk, NIC, public IP, security group and virtual network after verifying their ownership. Deallocating the VM alone leaves disk, networking and agent costs.

Delete the entire group only after both labs are finished and you have verified that everything in `$vmGroup` is disposable. Remove temporary access only when no remaining lab depends on it.
