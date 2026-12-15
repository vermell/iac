# Infrastructure

This repository contains two independent OpenTofu roots for local Kubernetes experiments. Run OpenTofu from one environment at a time; there is no root-level configuration.

## Environments

### `environments/dev`

Creates a KinD management cluster, installs cert-manager and the Cluster API Operator, and installs Argo CD. The KinD node maps port `30080` to `127.0.0.1:8080` on the host, so the Argo CD server is configured to be available at `http://127.0.0.1:8080` after a successful apply. The cluster kubeconfig is written to `environments/dev/kubeconfig`.

This root reads `environments/dev/secrets.enc.json` through SOPS to configure the Argo CD administrator password hash. You need the matching age private key to decrypt this existing file; a newly generated age key will not work. The corresponding plaintext password must be obtained through the project's approved channel.

### `environments/local`

Creates a Talos Kubernetes cluster in Docker: one control-plane node and two worker nodes by default. It writes `kubeconfig` and `talosconfig` under `environments/local/`, and reports the cluster endpoint, node addresses, and config paths as OpenTofu outputs. The default cluster endpoint is on the Docker bridge network and may not be reachable from every host setup.

The local root defaults to cluster name `talos-local`, Talos `v1.11.0`, Kubernetes `v1.34.0`, and network CIDR `10.50.0.0/24`. You can override `cluster_name`, `talos_version`, `kubernetes_version`, `network_cidr`, `worker_count`, or `allow_scheduling_on_controlplane` with OpenTofu variables. Choose a CIDR that does not conflict with networks already in use.

## Prerequisites

- OpenTofu and a running Docker daemon that your user can access. The local root requires OpenTofu `>= 1.8.0, < 2.0.0`; the dev root requires `>= 1.0.0`.
- A Linux host for `environments/local`: Talos containers run privileged, and `/lib/modules` is mounted read-only from the host.
- Network access to download provider plugins, container images, and Helm charts.
- For `environments/dev`, the age private key that matches the recipient configured for `secrets.enc.json`. SOPS can read a key from `SOPS_AGE_KEY_FILE`; otherwise, it uses its standard age key location.
- For repository checks, Python 3.12, `pre-commit`, and OpenTofu. CI runs the pre-commit hooks, including OpenTofu formatting and validation and TFLint.

## Usage

Initialize, review the plan, and apply each environment separately:

```sh
tofu -chdir=environments/dev init
tofu -chdir=environments/dev plan
tofu -chdir=environments/dev apply
```

```sh
tofu -chdir=environments/local init
tofu -chdir=environments/local plan
tofu -chdir=environments/local apply
```

Review the plan before applying. To see the local cluster's outputs, run:

```sh
tofu -chdir=environments/local output
```

Run the same `init`, `plan`, and `apply` workflow from the appropriate root whenever changing an environment. To remove an environment, run the matching command below and review the plan carefully first: this destroys the cluster resources, and for the local environment also removes the Docker volumes that hold node state and data.

```sh
tofu -chdir=environments/dev destroy
tofu -chdir=environments/local destroy
```

## Secrets and generated files

OpenTofu state and saved plans can contain credentials and other sensitive values. Keep them private and do not commit them. The generated `kubeconfig` files are credentials as well. In `environments/local`, `talosconfig` is also sensitive and is **not currently covered by `.gitignore`**; protect it and do not add it to version control.

Keep the SOPS age private key outside the repository and never commit it. The encrypted dev secret is already tied to its configured age recipient; do not replace the key or expose decrypted values in logs or commits.

## Checks

The CI workflow runs pre-commit on pushes to `main` and pull requests. To run those checks locally:

```sh
pre-commit run --all-files
```

After initializing an environment, you can also validate it directly:

```sh
tofu -chdir=environments/dev validate
tofu -chdir=environments/local validate
```
