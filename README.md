[![CI - Test, Build & Push](https://github.com/dr-musa-bala/quote-board-devops/actions/workflows/ci.yml/badge.svg)](https://github.com/dr-musa-bala/quote-board-devops/actions)

# Quote Board DevOps — End-to-End Cloud-Native CI/CD & GitOps Pipeline

A production-patterned FastAPI microservice deployed on Kubernetes with automated container builds via **GitHub Actions**, immutable image tagging on **GitHub Container Registry (GHCR)**, declarative pull-based continuous delivery via **ArgoCD**, and **Prometheus** telemetry instrumentation.

---

## Architecture & Pipeline Flow

```text
Developer (git push)
   │
   ▼
GitHub Repository (dr-musa-bala/quote-board-devops)
   │
   ├──► [1. CI: GitHub Actions]
   │      ├── Build multi-stage Python/FastAPI container
   │      ├── Tag image with immutable Git Commit SHA
   │      ├── Push image to ghcr.io/dr-musa-bala/quote-board:<sha>
   │      └── Commit updated image tag to k8s/deployment.yaml ([skip ci])
   │
   └──► [2. CD: ArgoCD Pull Reconciler (Minikube)]
          ├── Watches k8s/ path on main branch
          ├── Detects manifest revision delta (Git = Single Source of Truth)
          ├── Executes zero-downtime rolling update (replicas: 2)
          └── Enforces selfHeal: true & prune: true against configuration drift

```

### Why These Architectural Choices?

* **Pull-Based GitOps over Push-Based `kubectl`:** ArgoCD runs *inside* the cluster and initiates outbound HTTPS connections to GitHub. No inbound firewall ports are opened on the cluster, and admin `kubeconfig` credentials are never stored as CI secrets.
* **Immutable Commit-SHA Image Tags:** Every build is pinned to `ghcr.io/dr-musa-bala/quote-board:<git-sha>` rather than `:latest`, guaranteeing deterministic rollbacks and auditable state between Git commits and running Pods.
* **Automated Drift Remediation (`selfHeal: true` & `prune: true`):** Manual out-of-band `kubectl` mutations are reverted automatically, and manifests removed from `k8s/` are garbage-collected cleanly.

---

## Repository Structure

```text
quote-board-devops/
├── .github/workflows/       # CI pipeline: build, GHCR push, and GitOps manifest bump
├── app/
│   └── main.py              # FastAPI service (/, /health, /metrics)
├── k8s/
│   ├── deployment.yaml      # Kubernetes Deployment (replicas: 2, liveness/readiness probes)
│   └── service.yaml         # ClusterIP Service exposing port 80 -> 8000
├── argocd/
│   └── application.yaml     # Declarative ArgoCD Application manifest
├── Dockerfile               # Container build definition
└── README.md

```

---

## API Endpoints

| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/` | Returns a randomized engineering/DevOps quote in JSON format |
| `GET` | `/health` | Liveness and readiness probe target (`200 OK`) for Kubernetes health checks |
| `GET` | `/metrics` | Exposes Prometheus-compatible application telemetry |

---

## Quickstart & Local Verification

### 1. Register the ArgoCD Application

```bash
kubectl apply -f argocd/application.yaml
kubectl get applications -n argocd

```

### 2. Verify Deployment & Running Image Tag

```bash
kubectl get pods -l app=quote-board
kubectl get deployment quote-board -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'

```

### 3. Port-Forward & Test Live Endpoints

```bash
kubectl port-forward svc/quote-board-service 8000:80 &
curl http://localhost:8000/
curl http://localhost:8000/health

```

### 4. Test Self-Healing Drift Correction

```bash
# Simulate manual configuration drift
kubectl scale deployment quote-board --replicas=1

# Watch ArgoCD automatically reconcile back to replicas: 2
kubectl get pods -l app=quote-board -w

```

---

## Operational Troubleshooting Runbook

Real-world issues diagnosed and resolved while engineering this pipeline:

1. **Bot-Driven Git Push Rejections (`! [rejected] main -> main (fetch first)`):**
* **Root Cause:** Automated CI commits (`chore(cd): bump image tag... [skip ci]`) advance `origin/main` ahead of the local working tree.
* **Resolution:** Reconcile local commits linearly via `git pull --rebase origin main` before pushing.


2. **Stale `kubectl port-forward` Connections (`curl: (52) Empty reply from server`):**
* **Root Cause:** During zero-downtime ArgoCD rolling updates, the backend Pod pinned to an active local port-forward tunnel is terminated.
* **Resolution:** Terminate the orphaned port-forward PID (`ss -tlnp | grep 8000`) and re-establish `kubectl port-forward svc/quote-board-service 8000:80`.


3. **ArgoCD Multi-Tenancy & UI Scoping:**
* **Root Cause:** Multiple `Application` resources coexist inside the `argocd` control-plane namespace; viewing a single application's resource tree (`/applications/argocd/<other-app>`) hides sibling tiles until returning to the `/applications` grid.

# Quote Board — Cloud-Native DevOps & GitOps Microservice

A containerized FastAPI microservice deployed on Kubernetes (Minikube) using **GitHub Actions CI**, **GitHub Container Registry (GHCR)**, **ArgoCD GitOps**, and **Prometheus + Grafana** observability.

---

## Architecture & Delivery Flow

```text
Developer Push (GitHub)
        │
        ▼
GitHub Actions CI ──► Build & Push Docker Image ──► GHCR (ghcr.io/dr-musa-bala/qoute-board-devops)
        │
        ▼
ArgoCD (GitOps Controller) ──► Detects Manifest / Image Tag Drift ──► Syncs to Minikube Cluster
        │
        ▼
FastAPI Pods (/health, /metrics, /) ◄── Scraped via ServiceMonitor ──► Prometheus ──► Grafana Dashboard
```

### Tech Stack
* **Application:** Python, FastAPI, Uvicorn, `prometheus-fastapi-instrumentator`
* **Containerization & Registry:** Docker, GitHub Container Registry (`ghcr.io`)
* **CI/CD & GitOps:** GitHub Actions, Kubernetes (Minikube), ArgoCD
* **Observability:** `kube-prometheus-stack` (Prometheus Operator, `ServiceMonitor`, Grafana)

---

## Repository Structure

```text
qoute-board-devops/
├── app/                         # FastAPI application source code & requirements
├── k8s/                         # Kubernetes Deployment, Service, and ServiceMonitor manifests
├── monitoring/
│   └── grafana-dashboard.json   # Exported Grafana dashboard JSON model
├── .github/workflows/           # CI pipeline for building and pushing container images
├── Dockerfile                   # Production container build definition
└── README.md
```

---

## Local Cluster & Service Access

### 1. Start Persistent Port-Forward Tunnels

Expose ArgoCD, Prometheus, Grafana, and the FastAPI service locally:

```bash
(
  while true; do kubectl port-forward --address 0.0.0.0 svc/argocd-server -n argocd 8081:443 >/dev/null 2>&1; sleep 1; done &
  while true; do kubectl port-forward --address 0.0.0.0 svc/prometheus-kube-prometheus-prometheus -n monitoring 9090:9090 >/dev/null 2>&1; sleep 1; done &
  while true; do kubectl port-forward --address 0.0.0.0 svc/prometheus-grafana -n monitoring 3030:80 >/dev/null 2>&1; sleep 1; done &
  while true; do kubectl port-forward --address 0.0.0.0 svc/quote-board-service -n default 8000:80 >/dev/null 2>&1; sleep 1; done &
)
```

### 2. Service Endpoints

| Service | Local URL | Purpose |
| :--- | :--- | :--- |
| **Quote Board API** | `http://127.0.0.1:8000` | Random engineering quotes (`/`), health probe (`/health`), Prometheus metrics (`/metrics`) |
| **ArgoCD UI** | `https://127.0.0.1:8081` | Declarative GitOps sync & health status |
| **Prometheus UI** | `http://127.0.0.1:9090` | Scrape target status (`quote-board-monitor`) & PromQL explorer |
| **Grafana UI** | `http://127.0.0.1:3030` | Real-time Golden Signals dashboard (`monitoring/grafana-dashboard.json`) |

---

## Observability & PromQL Queries

The FastAPI service exposes Prometheus metrics on `/metrics` and is automatically discovered by Prometheus via `ServiceMonitor` (`quote-board-monitor`).

* **Total Requests Served:**
  ```promql
  sum(http_requests_total)
  ```
* **Request Rate by Endpoint (req/s):**
  ```promql
  sum(rate(http_requests_total[1m])) by (handler)
  ```
* **p95 Response Latency:**
  ```promql
  histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[5m])) by (le))
  ```

### Importing the Grafana Dashboard
1. Open Grafana (`http://127.0.0.1:3030`) and navigate to **Dashboards -> New -> Import**.
2. Upload `monitoring/grafana-dashboard.json` and select the **Prometheus** data source.

---

## Verification & Health Checks

```bash
# Verify pods and ServiceMonitor
kubectl get pods -n default
kubectl get servicemonitor quote-board-monitor -n default

# Verify live API and metrics endpoints
curl -s [http://127.0.0.1:8000/health](http://127.0.0.1:8000/health)
curl -s [http://127.0.0.1:8000/metrics](http://127.0.0.1:8000/metrics) | grep http_requests_total

## AWS Foundation & Event-Driven Messaging (`aws-foundation-tf/`)

Alongside the local Minikube deployment, `aws-foundation-tf/` models a production-style AWS foundation using **Terraform** (`hashicorp/aws` `5.100.0`) against **Floci** (`localhost:4566`)—a local, zero-cost AWS emulator—so infrastructure changes and failure drills can be validated without live cloud charges.

### Core Infrastructure Provisioned
* **Networking (VPC):** Custom `10.20.0.0/16` VPC in `me-central-1` with DNS support/hostnames enabled, an Internet Gateway, **2 public subnets** (routed to the IGW), and **2 private subnets** (no default internet route).
* **Storage (S3):** Private uploads bucket (`quote-board-uploads-000000000000-me-central-1`) with **versioning enabled**, **AES-256 server-side encryption**, and **all public access blocks enabled**.
* **Identity & Access (IAM):** Least-privilege role (`quote-board-s3-rw-role`) scoped to the `quotes/*` S3 prefix rather than wildcard bucket access.
* **Event-Driven Messaging (SNS → SQS → DLQ):**
  * **SNS Topic (`quote-board-events`):** Broadcasts domain events (e.g., `quote.created`).
  * **SQS Worker Queue (`quote-board-worker-queue`):** Decouples event producers from background workers with `raw_message_delivery = true` and a `30s` visibility timeout.
  * **SQS Dead-Letter Queue (`quote-board-worker-dlq`):** Captures poison messages after `maxReceiveCount = 3` failed processing attempts (14-day retention for inspection and replay).
  * **Resource & IAM Policies:** Queue policy restricts `sqs:SendMessage` strictly to the `quote-board-events` topic ARN (`aws:SourceArn`); inline IAM policy scopes `sns:Publish` and `sqs:ReceiveMessage`/`DeleteMessage` to these resources.

### Verified Workflows
* **Terraform Lifecycle:** Clean `terraform apply` across **15+ resources** with reproducible outputs (`vpc_id`, subnet IDs, bucket name, role ARN, topic ARN, queue URLs).
* **SNS → SQS Smoke Test:** Published a `quote.created` event via `aws sns publish`, confirmed intact JSON delivery (`raw_message_delivery`) in `quote-board-worker-queue`, and acknowledged it via `delete-message`.
* **DLQ Redrive Drill:** Simulated a failing worker by reading a test event (`q-dlq-test`) across 3 visibility-timeout cycles (`ApproximateReceiveCount`: `1` → `2` → `3`) without deleting it, verifying redrive handling toward `quote-board-worker-dlq`.

### Architecture Flow
1. **Producer / API** publishes JSON events to `quote-board-events` (SNS).
2. **SNS** fans out raw messages directly into `quote-board-worker-queue` (SQS).
3. **Worker** polls SQS, processes the job, and deletes the message using its `ReceiptHandle`.
4. **Failure Path:** Unacknowledged messages reappear after `30s` and move to `quote-board-worker-dlq` after exceeding `maxReceiveCount = 3`.

## AWS Foundation & Event-Driven Messaging (`aws-foundation-tf/`)

Alongside the local Minikube deployment, `aws-foundation-tf/` models a production-style AWS foundation using **Terraform** (`hashicorp/aws` `5.100.0`) against **Floci** (`localhost:4566`)—a local, zero-cost AWS emulator—so infrastructure changes, IAM boundaries, and failure drills can be validated without live cloud charges.

### Core Infrastructure Provisioned
* **Networking (VPC):** Custom `10.20.0.0/16` VPC in `me-central-1` with DNS support/hostnames enabled, an Internet Gateway, **2 public subnets** (routed to the IGW), and **2 private subnets** (no default internet route).
* **Storage (S3):** Private uploads bucket (`quote-board-uploads-000000000000-me-central-1`) with **versioning enabled**, **AES-256 server-side encryption**, and **all public access blocks enabled**.
* **Identity & Access (IAM — Least Privilege Split):**
  * **API / Producer Role (`quote-board-api-role`):** Scoped to `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` on the `quotes/*` prefix (plus `s3:ListBucket` restricted via `s3:prefix` condition) and `sns:Publish` on `quote-board-events`.
  * **Worker / Consumer Role (`quote-board-worker-role`):** Scoped strictly to `sqs:ReceiveMessage`, `sqs:DeleteMessage`, `sqs:GetQueueAttributes`, and `sqs:ChangeMessageVisibility` on `quote-board-worker-queue` (no S3 write or SNS publish access).
* **Event-Driven Messaging (SNS → SQS → DLQ):**
  * **SNS Topic (`quote-board-events`):** Broadcasts domain events (e.g., `quote.created`).
  * **SQS Worker Queue (`quote-board-worker-queue`):** Decouples event producers from background workers with `raw_message_delivery = true` and a `30s` visibility timeout.
  * **SQS Dead-Letter Queue (`quote-board-worker-dlq`):** Captures poison messages after `maxReceiveCount = 3` failed processing attempts (14-day retention for inspection and replay).
  * **Queue Resource Policy:** Restricts `sqs:SendMessage` strictly to the `quote-board-events` topic ARN (`aws:SourceArn`).

### Verified Workflows
* **Terraform Lifecycle:** Clean `terraform apply` across the full VPC, S3, SNS, SQS/DLQ, and split IAM foundation (`api_role_arn`, `worker_role_arn`, `vpc_id`, subnet IDs, bucket name, topic ARN, queue URLs).
* **SNS → SQS Smoke Test:** Published a `quote.created` event via `aws sns publish`, confirmed intact JSON delivery (`raw_message_delivery`) in `quote-board-worker-queue`, and acknowledged it via `delete-message`.
* **DLQ Redrive Drill:** Simulated a failing worker by reading a test event (`q-dlq-test`) across 3 visibility-timeout cycles (`ApproximateReceiveCount`: `1` → `2` → `3`) without deleting it, verifying redrive handling toward `quote-board-worker-dlq`.

### Architecture Flow
1. **Producer / API** (`quote-board-api-role`) writes uploads to `quotes/*` in S3 and publishes JSON events to `quote-board-events` (SNS).
2. **SNS** fans out raw messages directly into `quote-board-worker-queue` (SQS).
3. **Worker** (`quote-board-worker-role`) polls SQS, processes the job, and deletes the message using its `ReceiptHandle`.
4. **Failure Path:** Unacknowledged messages reappear after `30s` and move to `quote-board-worker-dlq` after exceeding `maxReceiveCount = 3`.

### Reproducing Locally with Floci
```bash
export AWS_ENDPOINT_URL="http://localhost:4566"
export AWS_DEFAULT_REGION="me-central-1"
export AWS_ACCESS_KEY_ID="test"
export AWS_SECRET_ACCESS_KEY="test"

cd aws-foundation-tf
terraform init
terraform validate
terraform apply

## AWS Foundation & Event-Driven Messaging (`aws-foundation-tf/`)

Alongside the local Minikube deployment, `aws-foundation-tf/` models a production-style AWS foundation using **Terraform** (`hashicorp/aws` `5.100.0`) against **Floci** (`localhost:4566`)—a local, zero-cost AWS emulator—so infrastructure changes, IAM boundaries, and failure drills can be validated without live cloud charges.

### Core Infrastructure Provisioned
* **Networking (VPC):** Custom `10.20.0.0/16` VPC in `me-central-1` with DNS support/hostnames enabled, an Internet Gateway, **2 public subnets** (routed to the IGW), and **2 private subnets** (no default internet route).
* **Storage (S3):** Private uploads bucket (`quote-board-uploads-000000000000-me-central-1`) with **versioning enabled**, **AES-256 server-side encryption**, and **all public access blocks enabled**.
* **Identity & Access (IAM — Least Privilege Split):**
  * **API / Producer Role (`quote-board-api-role`):** Scoped to `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` on the `quotes/*` prefix (plus `s3:ListBucket` restricted via `s3:prefix` condition) and `sns:Publish` on `quote-board-events`.
  * **Worker / Consumer Role (`quote-board-worker-role`):** Scoped strictly to `sqs:ReceiveMessage`, `sqs:DeleteMessage`, `sqs:GetQueueAttributes`, and `sqs:ChangeMessageVisibility` on `quote-board-worker-queue` (no S3 write or SNS publish access).
* **EKS-Ready IAM (IRSA Toggle):**
  * Controlled by `var.enable_irsa` (`false` by default for Floci/EC2 emulation).
  * When set to `true` with `eks_oidc_provider_arn` and `eks_oidc_provider_url`, both roles switch to `sts:AssumeRoleWithWebIdentity` trust policies scoped via `:aud` (`sts.amazonaws.com`) and `:sub` (`system:serviceaccount:<namespace>:quote-board-api` / `quote-board-worker`).
* **Event-Driven Messaging (SNS → SQS → DLQ):**
  * **SNS Topic (`quote-board-events`):** Broadcasts domain events (e.g., `quote.created`).
  * **SQS Worker Queue (`quote-board-worker-queue`):** Decouples event producers from background workers with `raw_message_delivery = true` and a `30s` visibility timeout.
  * **SQS Dead-Letter Queue (`quote-board-worker-dlq`):** Captures poison messages after `maxReceiveCount = 3` failed processing attempts (14-day retention for inspection and replay).
  * **Queue Resource Policy:** Restricts `sqs:SendMessage` strictly to the `quote-board-events` topic ARN (`aws:SourceArn`).

### Verified Workflows & CI
* **Terraform Lifecycle:** Clean `terraform apply` across the full VPC, S3, SNS, SQS/DLQ, and split IAM foundation (`api_role_arn`, `worker_role_arn`, `vpc_id`, subnet IDs, bucket name, topic ARN, queue URLs).
* **SNS → SQS Smoke Test:** Published a `quote.created` event via `aws sns publish`, confirmed intact JSON delivery (`raw_message_delivery`) in `quote-board-worker-queue`, and acknowledged it via `delete-message`.
* **DLQ Redrive Drill:** Simulated a failing worker by reading a test event (`q-dlq-test`) across 3 visibility-timeout cycles (`ApproximateReceiveCount`: `1` → `2` → `3`) without deleting it, verifying redrive handling toward `quote-board-worker-dlq`.
* **GitHub Actions CI (`.github/workflows/terraform-check.yml`):** Automatically runs `terraform fmt -check -recursive`, `terraform init -backend=false`, and `terraform validate` on pushes and PRs touching `aws-foundation-tf/`—no AWS credentials required.

### Architecture Flow
1. **Producer / API** (`quote-board-api-role`) writes uploads to `quotes/*` in S3 and publishes JSON events to `quote-board-events` (SNS).
2. **SNS** fans out raw messages directly into `quote-board-worker-queue` (SQS).
3. **Worker** (`quote-board-worker-role`) polls SQS, processes the job, and deletes the message using its `ReceiptHandle`.
4. **Failure Path:** Unacknowledged messages reappear after `30s` and move to `quote-board-worker-dlq` after exceeding `maxReceiveCount = 3`.

### Reproducing Locally with Floci
```bash
export AWS_ENDPOINT_URL="http://localhost:4566"
export AWS_DEFAULT_REGION="me-central-1"
export AWS_ACCESS_KEY_ID="test"
export AWS_SECRET_ACCESS_KEY="test"

cd aws-foundation-tf
terraform init
terraform validate
terraform apply
```

### Previewing EKS IRSA Mode (Dry Run)
```bash
terraform plan \
  -var="enable_irsa=true" \
  -var="eks_oidc_provider_arn=arn:aws:iam::123456789012:oidc-provider/[oidc.eks.me-central-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B716D3041E](https://oidc.eks.me-central-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B716D3041E)" \
  -var="eks_oidc_provider_url=[oidc.eks.me-central-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B716D3041E](https://oidc.eks.me-central-1.amazonaws.com/id/EXAMPLED539D4633E53DE1B716D3041E)"

