# Disposable self-hosted runner for the OpenCE Mesa build

## Purpose and status

This document specifies a one-job, disposable Linux runner for the manual OpenCE/Mesa workflow. It does not provision a VM, register a runner, or authorize a build. The resource numbers below are workflow gates and planning recommendations; the Mesa build has not yet established measured minimum requirements.

## VM specification

**Required by the current workflow preflight:**

- Linux x86_64 / GitHub runner architecture `X64`.
- At least 8 online CPUs (`nproc`).
- At least 16 GiB available memory (`MemAvailable`, measured from `/proc/meminfo` at job start).
- At least 60 GiB free on the filesystem containing `RUNNER_TEMP`.
- Docker Engine and CLI, with permission for the runner account to use Docker. The job runs in a pinned Ubuntu 24.04 container.
- Outbound HTTPS access to GitHub, the pinned source/archive hosts, and the dated Ubuntu package snapshot.

**Recommended planning size, not a proven build minimum:** 16 x86_64 CPUs, 64 GiB RAM, and at least 150 GB free disk. The earlier hosted-build guide uses a 600 GB SSD configuration for extra workspace margin; this project has not measured actual peak disk or memory use yet. Do not reduce the workflow's 8 CPU / 16 GiB available RAM / 60 GiB free disk gate to fit a smaller VM.

The workflow installs its pinned build packages inside the job container. The VM host needs a supported Linux distribution, the GitHub Actions runner application and its documented host prerequisites, plus Docker. Do not install project secrets, JDK runtimes, PS4 files, or game files on the VM.

## GitHub labels and repository variable

GitHub assigns self-hosted runners the built-in labels `self-hosted`, `Linux`, and `X64`. Add one unique custom label, for example `orbisboid-mesa-ephemeral`. Set the repository Actions variable `ORBISBOID_MESA_RUNNER_LABEL` to that exact custom label. The workflow's custom-runner input requires this variable; if it is missing or whitespace-only, a validation job fails and the build job is skipped. The configured label must route only to the intended Linux x86_64 runner.

Use one runner instance and allow only one build job at a time. The workflow concurrency group serializes this workflow across refs. A single runner will also accept no more than one job at once.

## Verify resources before runner registration

On the disposable VM, before installing/registering the runner, check:

```bash
uname -s
uname -m
nproc
awk '/MemAvailable:/ {printf "MemAvailable=%s KiB\n", $2}' /proc/meminfo
df -PB1 /tmp
docker version
```

Confirm Linux, `x86_64`, at least 8 CPUs, at least `16777216` KiB available memory, at least `64424509440` free bytes on the filesystem that will contain `RUNNER_TEMP`, and a working Docker daemon. The workflow repeats these checks and uploads a small resource report even if this preflight fails. Do not include environment dumps, credentials, or secret values in diagnostics.

## Manual runner registration and removal

Follow GitHub's current repository-level instructions at [Adding self-hosted runners](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/add-runners). In the repository, open **Settings → Actions → Runners → New self-hosted runner**, select Linux x64, and follow the commands displayed by GitHub on the VM. Use the `--ephemeral` registration option if offered by the current runner version so GitHub removes the runner after one job; retain the custom label above.

The registration command includes a short-lived token. Obtain and use it only in the private runner setup session. Never paste it into this document, source control, workflow logs, shell history, or chat. Do not create a PAT or a repository secret for runner registration.

For manual removal, use **Settings → Actions → Runners → select runner → Remove**, or follow GitHub's generated removal instructions and the runner application's `config.sh remove` procedure. Any removal token must be handled privately and must not be recorded here. Then destroy the VM and its attached disks/snapshots. Do not reuse the image with runner credentials or build residue.

## Security rules

Treat every workflow revision and build script as arbitrary code. This repository is public, and GitHub warns that persistent self-hosted runners are vulnerable to compromise by untrusted workflow code; they generally should be avoided for public repositories. See [GitHub's secure-use guidance](https://docs.github.com/en/actions/reference/security/secure-use).

- Use a dedicated disposable VM, not the development laptop or a shared machine.
- Keep no personal files, SSH keys, cloud credentials, source-control credentials, or other secrets in the VM or its image.
- Do not allow access from the runner to the development laptop, home network, or PS4.
- Do not expose a privileged Docker socket beyond what the job container requires; destroy the VM after the single validation run.
- Review the selected branch/ref and its workflow/helper changes before dispatch. Do not dispatch an unreviewed PR or arbitrary ref.
- Keep repository workflow permissions minimal. The current workflow requests `contents: read` and does not use secrets.
- Confirm the runner label and repository variable point to this disposable runner before selecting custom-runner mode.

## Current provisioning state

No suitable runner is currently registered, and `ORBISBOID_MESA_RUNNER_LABEL` is not configured. The repository is owned by a personal account; GitHub-hosted larger runners require an eligible organization/enterprise plan. This document does not imply that either runner option is available or paid usage is authorized.
