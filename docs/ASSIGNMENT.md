# Homework 4: Model Deployment & Scaling

**Competency:** Deploy and Maintain Production ML Models following Best
Practices

## Learning Objectives

By completing this assignment, you will:

- Deploy a containerized ML service to Kubernetes with high availability
- Configure resource requests and limits, plus liveness and readiness probes
- Autoscale the service with a Horizontal Pod Autoscaler (HPA)
- Perform zero-downtime updates with a rolling update and a blue-green swap
- Ship a known-good service to real cloud infrastructure on Microsoft Azure
- Produce deployment evidence: manifests, kubectl output, and a short demo

## Scenario

For this assignment we will use the same scenario of **TrustBank (Project 2)**
as the starting point. In Project 2 you built TrustBank's real-time
fraud-detection service — a REST API that scores each transaction and returns
an approve-or-decline decision. HW4 will build on top of it: you will not
rebuild the model or the application. Instead, you take the working service and
make it production-ready — highly available, autoscaling, and updatable with
zero downtime.

**A working Project 2 deliverable is provided to you as your starting point** —
a pre-built, known-good fraud-service image. Your grade depends only on the
deployment work you do here, not on how your own Project 2 turned out.

TrustBank's fraud service must stay available under bursty traffic and roll out
new model versions without dropping a single transaction. Your task is to:

- Deploy the fraud service to Kubernetes with at least 3 replicas
- Add resource limits, health probes, and horizontal autoscaling
- Expose it through a LoadBalancer and verify the `/predict` endpoint
- Update it to a new version with zero downtime (rolling update and blue-green)
- Ship it to Azure and capture evidence of a working deployment

## Your Starter Kit

Everything you need is provided — you do not build the app from scratch. Get
the kit one of two ways:

- **GitHub template repo:** open `github.com/rfsalas/data789-hw4`, click "Use
  this template" to create your own repo, then open it in GitHub Codespaces (or
  the included dev container) for a ready environment with kubectl, the Azure
  CLI, and Minikube already installed.
- **Offline copy:** a zip of the same files is on Canvas if you'd rather grab
  them without cloning — you still submit through your GitHub repo.

The kit contains:

- `k8s/` — Deployment, Service, and HPA manifests, values pre-filled
- `k8s/blue-green/` — the blue-green deployment set
- `scripts/` — a smoke test and the rolling-update demo
- `deploy_azure.sh` / `teardown_azure.sh` — the Azure deploy and teardown
- `config.env` + `README` — the provided image reference and a step-by-step
  runbook

The provided fraud-service image is referenced as
`ghcr.io/rfsalas/trustbank-fraud:v1` (the exact path is in the kit README).
Pull it — do not rebuild it.

This document is the spec and rubric; the working manifests, scripts, and a
step-by-step runbook `README-hw4.md`) live in the kit.

## Part 1: Deploy & Scale on Kubernetes (55 points)

### Task

Deploy the provided fraud service, then make it production-ready. Start from
the kit's baseline manifests and make these required changes:

- **Deploy** with at least 3 replicas, CPU/memory requests and limits, and
  liveness + readiness probes
- **Right-size the container:** set the CPU limit to 250m and the memory limit
  to 192Mi
- **Tag your work:** add a label owner: `<your-onyen>` to the Deployment and
  its pod template
- **Tune autoscaling:** set the HPA to scale at 40% CPU utilization, up to a
  maximum of 8 replicas
- **Expose the service** with a LoadBalancer and verify `/predict` returns a
  result
- **Demonstrate self-healing:** delete one pod and capture Kubernetes
  automatically recreating it (back to 3/3)

### Deliverables

- `k8s/deployment.yaml` — with your right-sized limits and owner label
- `k8s/hpa.yaml` — tuned to 40% CPU / max 8
- `k8s/service.yaml`, `k8s/redis.yaml` — used as provided
- Screenshots: kubectl get pods,svc,hpa (3/3 ready, HPA to spec); a successful
  /predict; and the self- healing recovery

The kit ships baseline manifests you tune, plus the commands and runbook
(`k8s/`, `scripts/local_up.sh`, `README-hw4.md`). Local Kubernetes earns full
marks here; you also ship to Azure (required) in Part 3.

## Part 2: Zero-Downtime Updates (25 points)

### Task

Update the fraud service to a new version without dropping a request — two
ways:

- A Kubernetes rolling update that you trigger yourself with kubectl set image
  (...:v2), proven with a request loop that shows zero dropped requests
- A blue-green swap (two colors behind one Service, flipped via the selector)
  for instant cutover and rollback

### Deliverable Files

- `k8s/blue-green/` — `deployment-blue.yaml`, `deployment-green.yaml`,
  `service-blue-green.yaml`
- The rolling-update demo output (0 dropped requests) or a 2-minute screen
  recording

The blue-green manifests and the zero-drop demo script are in your kit:
`k8s/blue-green/` and `scripts/rolling_update_demo.sh` (see `README-hw4.md`).

## Part 3: Ship to Azure — Required (20 points)

### Task

Every student must ship the service to real Azure at least once. Push the
provided image to Azure Container Registry (ACR) and run it on Azure Container
Apps, giving a public /predict URL.

- Run it in Azure Cloud Shell — no local Docker needed
- Scale-to-zero keeps it inside the free grant
- Capture your evidence, then tear it down the same day

New to Azure? Read `AZURE-QUICKSTART.md` in your kit first — signing up for
Azure for Students, keeping it at ~$0, and one-click teardown.

### Deliverable Files

- `deploy_azure.sh` (provided) — run as-is
- A screenshot of the public /predict returning 200, plus teardown confirmation
  Run the provided `deploy_azure.sh` from your kit (best in Azure Cloud Shell);
  it imports the image, deploys to Container Apps, and prints your public URL.
  Auth uses a managed identity (no keys); region is centralus. Steps are in
  `README-hw4.md`.

## Short Answers

Answer briefly (2-3 sentences each) in `ANSWERS.md` in your repo:

- Why does the Deployment use maxUnavailable: 0, and what would change at
  maxUnavailable: 1?
- Why do the health probes target /health instead of /predict?
- Your HPA scales at 40% CPU up to 8 pods — if request volume doubled, what
  would you expect to happen, and what happens once it reaches the maximum?

## Submission Instructions

Submit through GitHub (a 1-page walkthrough, `GITHUB-QUICKSTART.md`, is in your
kit):

- Create your repo from the course template ("Use this template") and keep it
  **public**.
- Add your manifests and a screenshots/ folder, then commit.
- Submit your **repository URL** on Canvas.

Your repo should contain your `k8s/` manifests, the `k8s/blue-green/`
manifests, your `ANSWERS.md`, a short README, and a `screenshots/` folder.
Required screenshots:

- Kubernetes pods running (`kubectl get pods`) — 3/3 ready
- Service access (`kubectl get svc`) and a successful `/predict` response
  (`curl`)
- HPA status (`kubectl get hpa`) — tuned to 40% / max 8, with a real CPU target
  (not `<unknown>`)
- Self-healing: a pod deleted and automatically recreated (back to 3/3)
- The rolling-update demo showing 0 dropped requests
- Azure Container Apps: public `/predict` returning 200, plus teardown
  confirmation

## Grading Rubric

- **Deployment & Scaling (55 points)**
  - 3/3 replicas
  - requests + right-sized limits (250m/192Mi)
  - owner label
  - probes passing
  - HPA tuned to 40% / max 8
  - LoadBalancer serves /predict
  - self-healing demonstrated
  - short answers
- **Zero-Downtime Update (25 points)**
  - Student-driven rolling update with 0 dropped requests\
  - blue-green cutover + rollback
- **Azure (Required) (20 points)**
  - Image imported into ACR
  - Public `/predict` returns 200 on Azure Container Apps
  - Resources torn down the same day

**Bonus (+10):** Deploy the same manifests to a real AKS cluster — pods,
service, and HPA healthy with a LoadBalancer `EXTERNAL-IP`.

Some Recommendations

- **Deploy locally first**, then to the cloud — get it working on Minikube
  before Azure.
- **Start simple**: get a basic deploy green (3/3 ready) before adding the HPA
  and updates.
- **Probes make zero-downtime possible**: make your readiness check real, or
  requests drop during a roll.
- **Mind Azure cost**: scale-to-zero, then deploy → screenshot → tear down the
  same day.
- **Document as you go**: your screenshots are your grade
