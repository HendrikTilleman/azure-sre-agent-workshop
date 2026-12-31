# VM deep investigation | The service is green, but work is piling up

One Ubuntu VM runs a small `systemd` worker. Every ten seconds it accepts a sample order and tries to record up to four completions. After a release the process keeps running, yet receipts stop. Can Azure SRE Agent distinguish a capacity problem from a guest configuration change?

This is a standalone live exercise. You don't need the Logic App, AKS or the full Monitor Lab. Use the same lab SRE Agent in **Review** mode. The operator supplies guest evidence on request. Azure Reader access alone does not grant shell access.

## 1. Operator setup

[![Deploy VM to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fvm%2Fworker.json/createUIDefinitionUri/https%3A%2F%2Fraw.githubusercontent.com%2FHendrikTilleman%2Fazure-sre-agent-workshop%2Fmain%2Flite%2Fvm%2FcreateUiDefinition.json)

The worker bootstrap is embedded. The VM has a Standard public IP for outbound access and denies inbound connections. In a new group, the wizard defaults to creating a billable SRE Agent in Sweden Central. If you started with the Logic App, [select its existing lab group](../../README.md#share-one-group-across-both-lite-labs) to add the VM and its supporting resources without creating another agent.

Select your lab subscription and check that the VM and network resource names are unused. The default is `Standard_B2ats_v2` (Basv2, 2 vCPUs, 1 GiB RAM). If unavailable, choose another x64 size supported in your region and subscription.

For a **new VM**, under **SSH public key source**, choose **Generate new key pair** and keep or change `sre-orders-vm-key`. Alternatively, select a public key stored in Azure or paste your own public key. Never paste a private key.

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

Open the original agent if you reused the group. Verify it can read the VM and [configure access](https://learn.microsoft.com/azure/sre-agent/create-and-set-up) only if missing. Keep the [VM Run Command](https://learn.microsoft.com/azure/virtual-machines/linux/run-command) permission with the operator. It executes as root. Use only the fixed lab commands below, not agent-generated scripts. Keep this PowerShell session open.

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

## 3. Investigate inside the VM

```powershell
Invoke-WorkshopVM evidence
```

Give the agent the lab output. It includes the service identity and restart count, available disk space, directory modes and change times, recent journal messages and counters.

> Reconcile these guest observations with the Azure timeline. Which operation fails, under which identity, and why can the service remain active? Calculate the backlog and estimate how quickly it can drain with one arrival and four completions per ten seconds. Propose a narrow reversible fix. Explain why restarting or resizing the VM might fail. Do not execute.

<details>
<summary><strong>Facilitator diagnosis</strong></summary>

The release changes the receipt directory from `0750` to `0550`. The worker can still read the previous count, but cannot create the temporary file used to commit the next receipt. Its retry loop keeps the unit active. Compare the directory change time, journal errors and service identity before attributing the failure to the release. Do not grant broader permissions or restart the VM.

</details>

## 4. Restore and verify

The operator restores the original setting even if the investigation stalls. No restart is needed.

```powershell
Invoke-WorkshopVM restore
Invoke-WorkshopVM evidence
```

Ask the agent to compare successive readings. Pending orders should decrease by up to three per tick. Repeat `Invoke-WorkshopVM status` until two consecutive samples show increasing completions and no backlog. Check for **new** errors after restoration, not old journal entries. Have the agent summarize the evidence and propose an alert on stalled completions rather than process state.

**Keeping the Logic App or adding it later?** Keep the group, shared agent, monitoring resources and permissions. Remove only the lab VM and its dedicated disk, NIC, public IP, security group and virtual network after verifying their ownership. Deallocating the VM alone leaves disk, networking and agent costs.

Delete the entire group only after both labs are finished and you have verified that everything in `$vmGroup` is disposable. Remove temporary access only when no remaining lab depends on it.
