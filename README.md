# OpenStack Security Group OpenTofu Module

> [!IMPORTANT]
> `2.0.0` needs [OpenTofu](https://opentofu.org/) `>= 1.12.12` and OpenStack
> provider `3.4.0`. On `1.x`? Read
> [Upgrading from 1.x to 2.0.0](#upgrading-from-1x-to-200) before you change
> `?ref=`.
>
> Terraform: not recommended, not tested, may work. `1.1.0` is the last
> release tested with Terraform and gets no further fixes.

This OpenTofu module creates and configures an OpenStack Security Group with either common predefined or custom-defined set of rules. It is designed to be reusable, flexible, and aligned with OpenTofu best practices for OpenStack deployments.

## Features

* Creates an OpenStack Security Group with customizable name and description.
* Attaches an arbitrary number of
rules from:
  * one of the [predefined security groups](#predefined-security-groups)

    **OR**
  * custom-defined rules, to said security group

## Upgrading from 1.x to 2.0.0

<!-- BEGIN MIRRORED UPGRADE CORE: identical in ewc-tf-module-openstack-compute
     and ewc-tf-module-openstack-security-group. Change both together. -->

Release `2.0.0` of both EWC modules moves from Terraform to
[OpenTofu](https://opentofu.org/), and from OpenStack provider `1.53.0` to
`3.4.0`. Follow every step below, in order, for each configuration (root
module) that calls one of these modules. Start with your smallest or least
valuable configuration.

Tested in EWC with OpenTofu **TODO(EWC): tested OpenTofu versions** and
provider `3.4.0`. Please report how your upgrade went, good or bad, in the
[upgrade reports issue](https://github.com/ewcloud/ewc-tf-module-openstack-compute/issues/TODO-upgrade-reports-issue).

### Before you start

* **Be on compute `1.6.0` and security group `1.1.0`, with a clean plan.** If
  you are on an older tag, move to these tags first, and change your inputs
  until `terraform plan` shows "No changes". Never apply a plan on the way that
  replaces or destroys anything: [Stop, do not apply](#stop-do-not-apply)
  applies here too. One exception: from compute `1.2.0` or older, `1.6.0`
  always adds the `app_name` key to the server's metadata, adds `app_name` and
  every `instance_metadata` key to the extra volumes' metadata, sets
  `enable_online_resize = true` on extra volumes created with `1.1.1` or
  older, and adds tags to the floating IP. These show as `~ update in-place`
  and no input removes them. If they are the only changes left, with no `-/+`,
  no destroy, and no change to `image_id`, `port_id`, `address` or `pool`,
  apply them with Terraform, then plan again until it shows "No changes".
  **TODO(EWC):** confirm with a `1.2.0` to `1.6.0` plan.
* **Compute users** must first read the compute README's
  [Compute-specific steps](https://github.com/ewcloud/ewc-tf-module-openstack-compute#compute-specific-steps)
  marked "Before Stage 0": older tags, servers that boot from a volume, and
  `image_name`. Before Stage 2, also back up each server's disk: see
  [Finding the boot volume ID](https://github.com/ewcloud/ewc-tf-module-openstack-compute#finding-the-boot-volume-id).
* **Stage 0 and Stage 1 run on your current versions.** Do not change `?ref=`
  until Stage 2.
* **Both modules move together.** A configuration can load only one version of
  the OpenStack provider. Change the `?ref=` of every call to either module in
  the same step. If you miss one, `tofu init` fails with the error below. It
  does not change the state or `.terraform.lock.hcl` (it may already have
  downloaded the new module into `.terraform/`). Set the missed `?ref=` to
  `2.0.0` as well.

  ```text
  Error: Failed to resolve provider packages

  Could not resolve provider terraform-provider-openstack/openstack: no
  available releases match the given constraints 1.53.0, 3.4.0
  ```

  Any other module in the same configuration whose OpenStack provider
  constraint excludes `3.4.0` (for example `1.53.0`, `~> 1.53.0` or `< 3.0`)
  blocks `tofu init` in the same way.
* **Your whole configuration moves to provider `3.4.0`**, including your own
  OpenStack resources. Provider versions 2 and 3 removed resource types and
  arguments. See the provider's
  [version 2](https://github.com/terraform-provider-openstack/terraform-provider-openstack/blob/main/docs/guides/upgrade-guide-version-2.md)
  and
  [version 3](https://github.com/terraform-provider-openstack/terraform-provider-openstack/blob/main/docs/guides/upgrade-guide-version-3.md)
  upgrade guides. Never "fix" an error by deleting a resource block: that
  destroys the resource.
* **Everyone who uses the same state switches at once**: colleagues, CI jobs
  and `terraform_remote_state` readers. Once Stage 2 has started, nobody runs
  Terraform on this state again, except to go back to Terraform with the last
  row of [Rollback](#rollback).
* **File names stay the same.** OpenTofu keeps using `.terraform/`,
  `.terraform.lock.hcl`, `terraform.tfstate` and `terraform.tfstate.backup`.
* **State backups contain secrets**, for example cloud-init `user_data` in
  plain text. Store them with the same care as the state itself.
* **Terraform: not recommended, not tested, may work.** Compute `1.6.0` and
  security group `1.1.0` are the last releases tested with Terraform. They get
  no further fixes.

**Never "fix" a plan** with any of the following. Each one can destroy the
floating IP, whose public address is then lost for good, or other resources:

* `-replace`;
* switching `instance_has_fip` off and on again;
* `tofu state rm` on any address other than the old floating IP association;
* deleting a resource or module block.

### Pre-flight check

On your current versions, before Stage 0 (steps 3 and 8 change your code, and
the Stage 0 plan checks them):

1. Install OpenTofu `1.12.12` or later
   ([installation guide](https://opentofu.org/docs/intro/install/)), and check
   it with `tofu version`.
2. Check that every machine and CI runner that runs OpenTofu for this
   configuration can download the provider. In a new empty directory, create
   `main.tf` with
   `terraform { required_providers { openstack = { source = "terraform-provider-openstack/openstack", version = "3.4.0" } } }`
   and run `tofu init`. It must end with
   `OpenTofu has been successfully initialized!`.
3. If your own code spells out
   `source = "registry.terraform.io/terraform-provider-openstack/openstack"`,
   change it to the short form `terraform-provider-openstack/openstack`.
4. Search your own `*.tf` files for the resource types, data sources and
   arguments removed in the two provider upgrade guides linked above. For
   example, all `openstack_compute_floatingip_*` and
   `openstack_compute_secgroup_v2` resources are gone in `3.x`. **If you find
   any, stop: do not start the upgrade.** This README does not cover how to
   migrate your own resources, and changing such a block to the new type, as
   the guides' examples do, destroys the old resource and creates a new one
   (for a floating IP, the address is lost for good). Plan each one with the
   upgrade guides, or see [Asking for help](#asking-for-help).
   **TODO(EWC):** document the migration of users' own removed resources.
5. Check that `OS_NOVA_NETWORK` is not set (`env | grep OS_NOVA_NETWORK`
   prints nothing).
6. CI pipelines that run `terraform init -lockfile=readonly` (or, after the
   switch, `tofu init -lockfile=readonly`) fail at both stages, because both
   stages change `.terraform.lock.hcl`. Remove the flag for the upgrade, or
   commit the new lock file before the CI job runs.
7. Do not turn on OpenTofu state encryption until Stage 2 is complete.
8. Pin every other module source in this configuration to the exact version
   it uses now, not a newer one (a `?ref=` tag, or `version = "x.y.z"`; for
   registry modules, `.terraform/modules/modules.json` shows the installed
   `Version`). Stage 2 runs `tofu init -upgrade`, which also updates modules
   without an exact version, and the lock file does not record modules, so a
   rollback could not bring them back.

### Stage 0: clean plan and backups

With the tool you use today (Terraform), in the configuration's directory.

**If you use workspaces**, all of them share the same `*.tf` files, so every
stage must be done in every workspace before the next stage starts:

* Stage 0: run it in every workspace (`terraform workspace select <name>`).
* Stage 1: run `tofu init` once, then the plan check in every workspace
  (`tofu workspace select <name>`).
* Stage 2: do steps 1 and 2 in every workspace, then steps 3 to 5 once, then
  step 6 in every workspace. Apply (steps 7 to 9, one workspace at a time) only
  if every workspace's plan is as expected. Apply each `stage2-<name>.tfplan`
  only in its own workspace. If apply says
  `Saved plan does not match the given state`, you are in the wrong workspace.
* Only workspaces that hold resources take part. A workspace where
  `terraform state list` prints nothing (often `default`) has nothing to
  upgrade: skip it in every stage, and never run `apply` in it during the
  upgrade.
* Add the workspace name to every file the commands write, for example
  `before-opentofu-<name>.tfstate`, `ids-before-<name>.txt` and
  `stage2-<name>.tfplan`, and use those names when you roll back.
* Before every `state pull`, `state rm`, `state push`, `plan` and `apply`,
  check the selected workspace with `terraform workspace show` or
  `tofu workspace show`.

1. Run a plan and save its output. Continue only if `stage0-plan.txt` shows
   `No changes. Your infrastructure matches the configuration.`

   ```sh
   terraform plan -no-color > stage0-plan.txt
   ```

2. Back up the state (this works with every backend), the lock file and your
   `*.tf` files:

   ```sh
   terraform state pull > before-opentofu.tfstate
   cp .terraform.lock.hcl lock-before-opentofu.hcl
   mkdir -p tf-before-opentofu && cp ./*.tf tf-before-opentofu/
   ```

   If the directory is under version control, committing your `*.tf` files is
   enough. Check the state backup:
   `grep -c -E '"mode": *"managed"' before-opentofu.tfstate` must print a
   number greater than `0`. If it prints `0` or an error, stop: you are in the
   wrong workspace or the pull failed.

3. Record the ID of every managed resource (server, floating IP address,
   volumes, security groups and rules). The resource addresses stay the same
   when a resource is replaced, so only the IDs show a replacement.

   ```sh
   terraform state list | grep -v -E '^(module\.[^.[]+(\[[^]]*\])?\.)*data\.' | while read -r a; do
     echo "$a"; terraform state show -no-color "$a" | grep -E '^ +(id|address) +='
   done > ids-before.txt
   ```

### Stage 1: switch to OpenTofu on your current versions

Read OpenTofu's [migration guide](https://opentofu.org/docs/intro/migration/migration-guide/)
for background, but **do not run `tofu apply`** (its steps 5 and 6). Stage 0
above replaces its step 1. Here, Stage 1 ends at a clean plan, so OpenTofu
writes no state yet.

```sh
tofu init
tofu providers
tofu plan -detailed-exitcode
echo $?
```

* Under "Providers required by configuration", every OpenStack entry must read
  `provider[registry.opentofu.org/terraform-provider-openstack/openstack]`.
  Under "Providers required by state", `registry.terraform.io/...` is expected
  until Stage 2 writes the state.
* If an entry under "Providers required by configuration" reads
  `registry.terraform.io/...`, the module that line is under still spells out
  the full address. Stop and undo Stage 1 (see [Rollback](#rollback)). If it
  is your own code, redo [Pre-flight check](#pre-flight-check) step 3 and start
  again at Stage 0. If it is another module, or if `tofu init` fails, see
  [Asking for help](#asking-for-help).
* The exit code must be `0`, which means "No changes". `2` means changes and
  `1` means an error: in both cases, stop and see [Rollback](#rollback).
* Deprecation warnings that Terraform already printed are expected.
* `tofu init` replaces the `registry.terraform.io/terraform-provider-openstack/openstack`
  entry in `.terraform.lock.hcl` with a `registry.opentofu.org/...` entry. If
  you keep the lock file in version control, commit that change. Terraform
  needs `lock-before-opentofu.hcl` back: see [Rollback](#rollback).

Stage 1 wrote only `.terraform/` and `.terraform.lock.hcl`. If days pass before
Stage 2, run `tofu plan -detailed-exitcode` again first.

**TODO(EWC test 1):** Stage 1 on state written by Terraform (Terraform `1.5.7`
and the latest Terraform, local and `s3` backend) is not yet tested in EWC.

### Stage 2: both modules to 2.0.0

Do all of these steps in one session.

1. Back up the state and the lock file again:

   ```sh
   tofu state pull > before-2.0.0.tfstate
   cp .terraform.lock.hcl lock-before-2.0.0.hcl
   ```

   Check it as in Stage 0: `grep -c -E '"mode": *"managed"' before-2.0.0.tfstate`
   must print a number greater than `0`. With a compute floating IP,
   `grep -c openstack_compute_floatingip_associate_v2 before-2.0.0.tfstate`
   must also print a number greater than `0`. Otherwise, stop.

2. **Compute with `instance_has_fip = true` only:** still on compute `1.6.0`,
   [remove the old floating IP association from state](https://github.com/ewcloud/ewc-tf-module-openstack-compute#stage-2-remove-the-old-floating-ip-association).
   **This is the point of no return**: the first command that changes the
   state. From here on, you can undo only by pushing the state backup from
   step 1 (see [Rollback](#rollback)). Without a floating IP, the point of no
   return is the apply in step 7.
3. Change the `?ref=` of every call to either module to `2.0.0`.
4. Run `tofu init -upgrade`.
5. Review the lock file change (`git diff .terraform.lock.hcl`, or compare it
   with `lock-before-2.0.0.hcl`). `-upgrade` moves every provider in the lock
   file to the newest version your code allows, not only OpenStack. The
   OpenStack entry must show `version = "3.4.0"`. If another provider moved to
   a version you do not want, roll back with the `?ref=` row of
   [Rollback](#rollback), pin that provider in your code to its version in
   `lock-before-2.0.0.hcl`, and start Stage 2 again.
6. Create the plan, save it, and read it. Compare it with
   [Expected plan changes](#expected-plan-changes) and
   [Stop, do not apply](#stop-do-not-apply).

   ```sh
   tofu plan -out=stage2.tfplan
   tofu show -no-color stage2.tfplan > stage2-plan.txt
   ```

7. Apply exactly the plan you reviewed. A plain `tofu apply` would plan again.

   ```sh
   tofu apply stage2.tfplan
   ```

8. Check that the next plan is empty:

   ```sh
   tofu plan -detailed-exitcode
   echo $?
   ```

   It must print `0`. If it prints `2` or `1`, do not apply anything: see
   [Stop, do not apply](#stop-do-not-apply) and
   [Asking for help](#asking-for-help).
9. Record the IDs again and compare them with Stage 0:

   ```sh
   tofu state list | grep -v -E '^(module\.[^.[]+(\[[^]]*\])?\.)*data\.' | while read -r a; do
     echo "$a"; tofu state show -no-color "$a" | grep -E '^ +(id|address) +='
   done > ids-after.txt
   diff -b ids-before.txt ids-after.txt
   ```

   `-b` ignores differences in spacing only: provider `3.4.0` stores new
   attributes, which can shift the alignment of an `id =` line without changing
   the ID. If you removed floating IP associations in step 2, the only
   differences allowed are those entries: for each one, the line with its
   resource address and the `id` line under it. Every `address = ...` line of `openstack_networking_floatingip_v2`
   must be unchanged. Without a floating IP, `diff` must print nothing. Any
   other difference means a resource was replaced or removed: do not apply
   anything more, and see [Asking for help](#asking-for-help).

### Expected plan changes

The Stage 2 plan of a correct upgrade contains only the changes in this table.
If yours shows anything else, see [Stop, do not apply](#stop-do-not-apply).

| Setup | Expected in the Stage 2 plan |
| --- | --- |
| Compute with a floating IP, `os_volume` off, no extra volumes (EWC test) | No resource changes, and no "Plan:" line. If your root module outputs the compute module's `instance` or `instance-data` output, the plan shows "Changes to Outputs" that remove `floating_ip = ""` from each entry of `networks` (see the [compute notes](https://github.com/ewcloud/ewc-tf-module-openstack-compute#output-change-in-200-networksfloating_ip)). |
| Compute without a floating IP, `os_volume` off, no extra volumes | **TODO(EWC test 6)**: expected no resource changes, and the same "Changes to Outputs" for `networks[].floating_ip` |
| Compute with `os_volume` on | **TODO(EWC test 6)** |
| Compute with extra volumes | **TODO(EWC test 6)**: expected is an in-place update that adds `volume_retype_policy = "never"` to each extra volume |
| Security group, predefined or custom | **TODO(EWC test 6)** |

Also expected:

* Compute with a floating IP only: in the terminal output of
  `tofu plan -out=stage2.tfplan` (not in `stage2-plan.txt`), a new line
  containing `data.openstack_networking_port_v2.fip_port[0]: Read complete`.
  This is how the compute module now finds the server's port.
* `tofu plan -detailed-exitcode` exits with `2` when the plan has "Changes to
  Outputs", even if no resource changes. The plan then says
  "You can apply this plan to save these new output values to the OpenTofu
  state, without changing any real infrastructure", and the apply ends with
  `Resources: 0 added, 0 changed, 0 destroyed.`

### Stop, do not apply

If any plan in this procedure shows one of the following, do not apply it.
See [Rollback](#rollback) and [Asking for help](#asking-for-help).

| What you see | What applying it would lose |
| --- | --- |
| `must be replaced`, `-/+` or `+/-` on a server | The server and its boot disk. The boot volume has `delete_on_termination = true`, and no plan line names it. |
| `will be destroyed`, or a destroy count above zero in the `Plan:` line | That resource and its data. |
| Any change to `openstack_networking_floatingip_v2` | Possibly the public IP address, for good, and the DNS records and allow-lists that use it. |
| A floating IP `port_id` of `(known after apply)` | The floating IP attachment. The port lookup was deferred, usually because the server itself is changing. See the compute README's [`port_id` steps](https://github.com/ewcloud/ewc-tf-module-openstack-compute#stage-2-stop-if-port_id-is-known-after-apply). |
| A change to a server's `image_id`, even shown as `~ update in-place` | Everything on the boot disk: changing it rebuilds the server from the image. |
| Any other change to a server, volume, security group or rule that is not in [Expected plan changes](#expected-plan-changes) | Unknown: data, the OS disk or a firewall rule. |
| `Error: Invalid resource type` ... `does not support resource type` | Nothing yet. Your own code uses a type that provider `3.x` removed ([Pre-flight check](#pre-flight-check) step 4). Roll back (see [Rollback](#rollback)) and ask for help. Do not delete the block and do not `state rm` it. |
| `Error: no schema available for ...openstack_compute_floatingip_associate_v2...` | Nothing yet. The compute floating IP step was skipped: see [the compute README](https://github.com/ewcloud/ewc-tf-module-openstack-compute#stage-2-remove-the-old-floating-ip-association). |

### Rollback

Keep the backup files until the upgrade is complete and the next plan is
empty. To roll back during Stage 2, do only the undo in the row of the last
step you ran: each row already includes what the steps before it need. Steps
that write only your own files have no row: use the last row before them (for a
stop at the Stage 2 plan, the `?ref=` change row). To go back to Terraform
instead, use only the last row, "Back to Terraform".

**TODO(EWC test 2):** the rollback after the `state rm` and after the Stage 2
apply is not yet tested in EWC.

| Step | What it writes | How to undo it | The undo works until |
| --- | --- | --- | --- |
| Stage 0: `terraform plan`, `terraform state pull` | Only your backup files | Nothing to undo | - |
| Stage 1: `tofu init` | `.terraform/`, `.terraform.lock.hcl` | Copy `lock-before-opentofu.hcl` back to `.terraform.lock.hcl`, delete `.terraform/`, run `terraform init` (with the `-backend-config` options you normally use). With workspaces, select yours again (`terraform workspace select <name>`): deleting `.terraform/` selects `default`. | Any time: OpenTofu has not written state |
| Stage 1: `tofu plan` | Nothing | Nothing to undo | - |
| Stage 2: `tofu state rm` (compute floating IP step) | The state: the old association is gone | With every `?ref=` still on `1.6.0` / `1.1.0`: `tofu state push before-2.0.0.tfstate` (see the note on `-force` below) | The Stage 2 apply |
| Stage 2: `?ref=` change, `tofu init -upgrade` | Your `*.tf` files, `.terraform/`, `.terraform.lock.hcl` | Set every `?ref=` back, copy `lock-before-2.0.0.hcl` back to `.terraform.lock.hcl`, run `tofu init`. If you ran the `state rm`, also undo the row above. | The Stage 2 apply. After it, use the next row. |
| Stage 2: `tofu apply stage2.tfplan` | The state, now written by provider `3.4.0`, and the changes in the plan | Set every `?ref=` back, copy `lock-before-2.0.0.hcl` back, run `tofu init` and `tofu state push before-2.0.0.tfstate` (see the note on `-force` below). Then `tofu plan -detailed-exitcode` must exit with `0`. | Only while nothing in OpenStack has changed since the backup: the apply held only the expected changes, and nothing has been applied since |
| Back to Terraform, after any step | - | If you ran `tofu state rm` or any `tofu apply`, first restore the state with OpenTofu: set every `?ref=` back, copy `lock-before-2.0.0.hcl` back to `.terraform.lock.hcl`, run `tofu init`, check the workspace with `tofu workspace show`, and run `tofu state push before-opentofu.tfstate` (see the note on `-force` below). Then, or straight away if you ran neither: set every `?ref=` back, copy `lock-before-opentofu.hcl` back, delete `.terraform/`, run `terraform init` (with the `-backend-config` options you normally use), select your workspace again (`terraform workspace select <name>`), and check that `terraform plan` shows "No changes". | Only while nothing in OpenStack has changed since the Stage 0 backup, apart from the expected Stage 2 changes |

* **`-force`.** After a `state rm` or an apply, `state push` refuses the backup
  on every backend, local or remote, with
  `cannot import state with serial N over newer state with serial M`. Only for
  this error: check the selected workspace and that you are pushing that
  workspace's file, then run the same `state push` again with `-force`.
* If the error says `over unrelated state with lineage`, you are pushing a file
  from another workspace or configuration. **Never add `-force` in that case.**
  Select the right workspace or file and try again.
* **Workspaces.** Setting `?ref=` back affects every workspace. Undo the
  `state rm` and apply rows in every workspace where they ran, each with its
  own `before-2.0.0-<name>.tfstate`. For "Back to Terraform", push
  `before-opentofu-<name>.tfstate` in every workspace where `tofu state rm` or
  `tofu apply` ran, before you delete `.terraform/`. In each workspace, check
  that the plan exits with `0`.
* If a restored plan does not exit with `0`, do not apply anything: see
  [Asking for help](#asking-for-help).

### Asking for help

* **Public, no secrets:** comment in the
  [upgrade reports issue](https://github.com/ewcloud/ewc-tf-module-openstack-compute/issues/TODO-upgrade-reports-issue).
  Include:
  * `tofu version`, and the Terraform version you came from;
  * the backend type (for example local or `s3`);
  * the `?ref=` of every module call;
  * the output of `tofu providers`;
  * the plan's summary line, and the plan lines for each resource that
    changes;
  * the exact error text.
* **Remove before you post:** credentials and tokens, `user_data`, passwords,
  and anything else you would not publish, such as IP addresses or project
  names.
* **Private:** send state files, saved plans (`*.tfplan`, which contain state
  values) and debug logs (`TF_LOG`) only to
  [support@europeanweather.cloud](mailto:support@europeanweather.cloud). Never
  attach them to a GitHub issue.

<!-- END MIRRORED UPGRADE CORE -->

### Security-group notes

* **If the same configuration also calls the compute module with a floating
  IP**, do the compute module's
  [floating IP step](https://github.com/ewcloud/ewc-tf-module-openstack-compute#stage-2-remove-the-old-floating-ip-association)
  in the same session, as Stage 2 step 2.
* **Nothing else changes in this module.** Its resources, variables and outputs
  are the same as in `1.1.0`. It moves to `2.0.0` only because both modules
  must pin the same provider version.

## Authentication

Before proceeding, if you lack OpenStack Application Credentials or do not know
how to make them available in your local environment, make sure
to check out the 
[EWC documentation](https://confluence.ecmwf.int/x/TiRNH).

## Usage

>⚠️ Set exactly one of `security_group_rules` or `predefined_security_group`.

The module creates either one of the **predefined** EWC security groups, by name, or a **custom** security group, from your own list of
rules.



### Choose a predefined security group

>💡 For a full list of available options, see the [Predefined Security Groups section](#predefined-security-groups) below.

>✅ The security group is named after the predefined group (`ipa` in the example below), unless you also set `security_group_name`.

```hcl
module "ipa_security_group" {
  source = "github.com/ewcloud/ewc-tf-module-openstack-security-group?ref=2.0.0"

  predefined_security_group = "ipa"
  federee                   = "ECMWF" # Defaults to EUMETSAT if not set

  tags = {
    environment       = "production"
    project           = "ewc"
    provisioning-tool = "terraform" # names the HCL language; do not change during the upgrade
  }
}
```

**OR**

### Define a custom security group

```hcl
module "postgres_security_group" {
  source = "github.com/ewcloud/ewc-tf-module-openstack-security-group?ref=2.0.0"

  security_group_name        = "postgres"
  security_group_description = "PostgreSQL from the private subnet"

  security_group_rules = [
    {
      direction        = "ingress"
      ether_type       = "IPv4"
      protocol         = "tcp"
      port_range_min   = 5432
      port_range_max   = 5432
      remote_ip_prefix = "10.0.0.0/24"
    },
    {
      direction        = "ingress"
      ether_type       = "IPv4"
      protocol         = "tcp"
      port_range_min   = 22
      port_range_max   = 22
      remote_ip_prefix = "0.0.0.0/0"
    }
  ]

  tags = {
    environment       = "production"
    project           = "ewc"
    provisioning-tool = "terraform" # names the HCL language; do not change during the upgrade
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `security_group_name` | Name of the security group. Required with `security_group_rules`; defaults to the `predefined_security_group` name otherwise. Example: `ipa` | `string` | `null` | no |
| `security_group_description` | Description of the security group | `string` | `null` | no |
| `security_group_rules` | List of security group rules for a custom security group. Mutually exclusive with `predefined_security_group` | `list(object({direction = string, ether_type = string, protocol = string, port_range_min = number, port_range_max = number, remote_ip_prefix = string}))` | `null` | no |
| `predefined_security_group` | Name of a predefined security group to create, one of the available[predefined security groups](#predefined-security-groups). Mutually exclusive with `security_group_rules` | `string` | `null` | no |
| `federee` | EWC federee hosting the deployment, `EUMETSAT` or `ECMWF`. When applicable, defines the private subnet IP range for a predefined security groups | `string` | `"EUMETSAT"` | no |
| `tags` | Map of tags to assign to the security group | `map(string)` | `{}` | no |


### Predefined Security Groups

| Name | Rules (protocol/port from source) |
|------|-----------------------------------|
| `ssh` | tcp/22 ingress from `0.0.0.0/0` |
| `ssh-https` | tcp/22, tcp/80, tcp/443 ingress from `0.0.0.0/0` (same as `ssh-http-https`, useful for EWC site harmonization) |
| `ssh-http-https` | tcp/22, tcp/80, tcp/443 ingress from `0.0.0.0/0` (same as `ssh-https`, useful for EWC site harmonization) |
| `nginx-proxy-manager` | tcp/443 (HTTPS), tcp/80 (HTTP), tcp/22 (SSH), tcp/8200 (NPM admin frontend) ingress from the `<private subnet>` IP range (automatically set according to `federee`) |
| `eumetcast` | udp/2268, tcp/8500 ingress from `0.0.0.0/0` |
| `ipa` | tcp/22 (SSH) from `0.0.0.0/0`; tcp/443 (HTTPS), tcp/80 (HTTP), tcp/389 (LDAP), tcp/636 (LDAPS), tcp+udp/88 (Kerberos auth), tcp+udp/464 (Kerberos password change), tcp+udp/53 (DNS), udp/123 (NTP) ingress from `<private subnet>` (automatically set according to `federee`) |
| `htcondor` | tcp/9618 ingress from `0.0.0.0/0` |

### Custom Security Group Rules Input Structure

Each rule in the `security_group_rules` list is an object with the following attributes:

- `direction`: The direction of the rule (`ingress` or `egress`).
- `ether_type`: The ether type (`IPv4` or `IPv6`).
- `protocol`: The protocol (e.g., `tcp`, `udp`, `icmp`, or `null` for any).
- `port_range_min`: The minimum port number (1-65535, or `null` for protocols like `icmp`).
- `port_range_max`: The maximum port number (1-65535, or `null` for protocols like `icmp`).
- `remote_ip_prefix`: The remote IP prefix in CIDR notation (e.g., `10.0.0.0/24`).


## Outputs

| Name | Description |
|------|-------------|
| `security_group_id` | ID of the created security group |
| `security_group_name` | Name of the created security group |
| `security_group_rules` | List of created security group rule IDs |

## Best Practices

### Resource Tagging

This module supports tagging of the security group using the `tags` variable. Tags are applied as a list of strings to the `openstack_networking_secgroup_v2` resource.

Example:

```hcl
tags = {
  environment       = "production"
  project           = "ewc"
  provisioning-tool = "terraform" # names the HCL language; do not change during the upgrade
}
```

The above results in the security group being tagged with `environment=production`, `project=ewc` and `provisioning-tool=terraform`.

## SW Bill of Materials (SBoM)
Third-party components used in the working environment.

The following components will be included in the working environment:
| Component | Version | License | Home URL |
|------|---------|---------|--------------|
| OpenTofu | >= 1.12.12 | MPL-2.0 | https://github.com/opentofu/opentofu |
| terraform-provider-openstack | 3.4.0 |  MPL-2.0 |  https://github.com/terraform-provider-openstack/terraform-provider-openstack   |

## Changelog
All notable changes (i.e. fixes, features and breaking changes) are documented
in the [CHANGELOG.md](./CHANGELOG.md).

## Contributing

Thanks for taking the time to join our community and start contributing!
Please make sure to:
* Familiarize yourself with our [Code of Conduct](./CODE_OF_CONDUCT.md) before
contributing.
* See [CONTRIBUTING.md](./CONTRIBUTING.md) for instructions on how to request
or submit changes.

## Copyright and License
Copyright © EUMETSAT 2025.

The provided code and instructions are licensed under the [MIT license](./LICENSE).
They are intended to automate the setup of an environment that includes
third-party software components.
The usage and distribution terms of the resulting environment are
subject to the individual licenses of those third-party libraries.

Users are responsible for reviewing and complying with the licenses of
all third-party components included in the environment.

Contact [EUMETSAT](http://www.eumetsat.int) for details on the usage and distribution terms.

## Authors

[European Weather Cloud](http://support.europeanweather.cloud/)
<[support@europeanweather.cloud](mailto:support@europeanweather.cloud)>
