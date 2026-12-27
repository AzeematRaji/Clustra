# .github/workflows

GitHub Actions workflows for building the application images and for Terraform. Nothing is defined yet; this file records what belongs here so the boundaries are settled before the first workflow is written.

## Planned workflows

| Workflow | File (proposed) | Trigger | Purpose |
|---|---|---|---|
| Mirror images | `app-mirror-images.yml` | manual dispatch | Mirror the pinned upstream AKS Store Demo images into the shared ACR with commit-SHA tags. No building from source. |
| Terraform PR checks | `terraform-pr.yml` | pull request | `fmt -check` and `validate` for every changed root, then a plan for each changed production root, posted as a PR comment. A change under `terraform/modules/` checks every root. Staging is checked but never planned. |
| Terraform apply/destroy | `terraform-apply.yml` | manual dispatch | Plan one root (apply or destroy, optionally limited to space-separated targets such as `module.documentdb`), publish the plan to the run summary, then apply that exact plan in the same run. `dry_run` stops after the plan. Only the five deployed roots are selectable. |
| Observability deploy | `observability-deploy.yml` | push to `main` touching `docker/`, manual dispatch | Sync `docker/` configuration to the observability VM and run Docker Compose. |

## Setup these workflows need

Nothing runs against Azure until all of this exists. Until the repo variables are set, PR checks run fmt and validate only, and the apply workflow stops at its precondition step.

| Item | Kind | Value | From |
|---|---|---|---|
| `terraform/.terraform-version` | File | Pinned Terraform version | In the repo |
| `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | Repo secrets | The CI identity used for OIDC | Set (#11) |
| `TF_STATE_RESOURCE_GROUP`, `TF_STATE_STORAGE_ACCOUNT`, `TF_STATE_CONTAINER` | Repo variables | Where the state lives. Names only, not secrets | `terraform output` in `terraform/bootstrap` |

The CI identity needs a federated credential for each subject the workflows use. GitHub puts the numeric owner and repo IDs in the subject for this repo, so copy these exactly:

- `repo:AzeematRaji@105204813/Clustra@1458109597:pull_request` for PR plans.
- `repo:AzeematRaji@105204813/Clustra@1458109597:ref:refs/heads/main` for the apply workflow.

## Rules

- One workflow invocation targets one Terraform root. The seven roots have independent state and must not be applied together.
- Apply is manual, runs only from `main`, takes the root name as an input, and applies the exact plan shown in the run summary. The plan file is never uploaded as an artifact, because it can contain sensitive values and this repo is public.
- Azure authentication uses OpenID Connect workload identity federation. No client secrets or storage account keys are stored in the repository.
- Real `.tfvars` values and state credentials come from GitHub environment secrets or Azure, never from committed files.
- Module targets are for tearing down and recreating one component on purpose (cost control, drills). They are not a substitute for scoped roots, and every targeted run needs a reviewed plan.
- The observability deploy workflow only ships `docker/` configuration to the VM. It never changes Terraform-managed infrastructure.
- Image tags must be immutable (commit SHA). Do not rely on a moving `latest` tag for deployment.

## Not here

- Application runtime configuration and secrets. Those come from Key Vault through workload identity.
- Manual `terraform apply` from a workstation against production. Local applies are acceptable for staging and for the bootstrap step only.

## Deferred: approval gate

While the project is in active development there is no approval step: starting the apply workflow with `dry_run` off changes Azure straight away, including for `destroy`. Review the plan on the PR or with a dry run first.

Add the gate back before the platform holds anything that matters (Phase 8, #56):

- Create a `production` environment with required reviewers, limited to `main`, and a federated credential for `repo:AzeematRaji@105204813/Clustra@1458109597:environment:production`.
- Split the apply step into its own job with `environment: production`, and encrypt the plan file passed between the jobs.
- Protect `main` with required reviews and status checks.
