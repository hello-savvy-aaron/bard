# G2 Cloudflare Configuration & Terraform Workflow

## Overview

At G2, all Cloudflare DNS, firewall, and ruleset configurations are managed declaratively using Terraform. This ensures changes are auditable, version-controlled, and reproducible. All Cloudflare-related infrastructure code resides in the following repository path:

https://github.com/g2crowd/infrastructure/tree/main/terraform/cloudflare

## Terraform Workflow for Cloudflare Changes

1. Make your changes in the appropriate Terraform files (e.g., add/edit a record or ruleset).
2. Commit and push your changes to a branch.
3. Create a Pull Request (PR).
4. Terraform Plan will run automatically and display the proposed changes.
5. Review the plan carefully to identify any unintended changes.
6. Merge and apply the changes to sync with Cloudflare.

## Handling Console vs Terraform Conflicts

Sometimes users make changes directly in the Cloudflare web console. However, these are not tracked in Terraform and can get overridden during the next apply cycle. Terraform treats its configuration as the source of truth, which may lead to console-made changes being **reverted**.

👉 **Always review the Terraform Plan output carefully.**

If you detect unexpected changes:

* Confirm whether those changes were done via the console.
* Update the Terraform code with any necessary console-side changes **before applying**.
* This avoids rollback of intentional but undocumented console modifications.

## Resolving Large or Complex Conflicts

If the differences between console and code are significant, manual reconciliation can be time-consuming. In such cases, you can re-import the affected Cloudflare resource using tooling like `cf-terraforming` or `mingcf`.

Example (using cf-terraforming):

```shell
cf-terraforming generate --email your-email@g2.com --token $token -z $api-token --resource-type cloudflare_ruleset > importing-example.tf
```

This will generate Terraform configuration based on the existing Cloudflare setup.

## Best Practices

* Avoid making direct changes in the Cloudflare console unless absolutely necessary.
* Always review the Terraform plan output for any unexpected changes.
* Sync any console-side changes to Terraform before applying the plan.
* Use consistent naming conventions and tagging for clarity.
* Use import tooling like `cf-terraforming` for large resource sets or hard-to-resolve diffs.
