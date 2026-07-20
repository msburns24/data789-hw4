# DATA 789 · HW4 "Scale It" — build plan

**Goal:** Take the pre-built TrustBank fraud image (`ghcr.io/rfsalas/trustbank-fraud:v1`)
and make it production-ready on **local Minikube**, then ship it to **Azure Container Apps**.
"Done" = the `k8s/` manifests are tuned to spec (limits `250m/192Mi`, `owner: burns24`
label, HPA `40%`/max `8`), and a `screenshots/` folder proves every rubric item: 3/3 pods,
`/predict` 200, HPA with real targets, self-healing, a zero-drop rolling update, blue-green
cutover, and a public Azure `/predict` 200 + same-day teardown. Short answers filled in.
**We do not rebuild the app** — the image is pulled as-is.

**How to use this doc (multi-session):** work one unit at a time. Each step has a checkbox
and an acceptance check. When a step passes, tick it and add a dated line to the Progress
log. At the start of a session, read the Current-state snapshot + the first unchecked step
and resume there. This file is the single source of truth for "where are we."

**Working split (agreed 2026-07-19):** I (Claude) **make the manifest edits directly**;
Matt verifies against the rubric. Matt runs the cluster/Azure commands (they need Docker,
Minikube, and an Azure login) and captures the screenshots.

## Why this exists (problems to fix)
1. **Limits are wrong for spec.** `deployment.yaml` ships `cpu: 500m / memory: 256Mi`;
   the autograder wants **`cpu: 250m / memory: 192Mi`**. Requests stay `100m/128Mi`.
2. **No owner label.** The graded `owner: burns24` label is missing from both the
   Deployment `metadata.labels` and the pod `template.metadata.labels`.
3. **HPA off-spec.** `hpa.yaml` ships `averageUtilization: 50` and `maxReplicas: 10`;
   spec wants **`40`** and **`8`** (`minReplicas: 3` stays).
4. **No evidence captured yet.** No `screenshots/` folder; none of the required kubectl /
   curl / Azure screenshots exist.
5. **Short answers empty.** `ANSWERS.md` has placeholder answers (and a question-count
   discrepancy — see D2).

## Current-state snapshot
Legend: ✅ done · 🟡 partial/needs fix · ❌ missing
- **k8s/deployment.yaml** — ✅ tuned: limits `250m/192Mi`, `owner: burns24` (2 places),
  `enableServiceLinks: false` (D4), `preStop: sleep 5` (D5). NOTE: live cluster left on
  `:v2` after the 3.1 demo; the manifest pins `:v1` (re-apply to reset).
- **k8s/hpa.yaml** — ✅ tuned: `averageUtilization: 40`, `maxReplicas: 8`.
- **k8s/service.yaml** — ✅ used as provided (`LoadBalancer`, port `80` → targetPort `http`/8000).
- **k8s/redis.yaml** — ✅ used as provided (Service name `redis`, `REDIS_HOST=redis`).
- **k8s/blue-green/** — ✅ D4 fix applied to both colors; both run 3/3, cutover+rollback
  verified. Live stack left running (6 extra pods) — can `kubectl delete -f k8s/blue-green/`.
- **Local Minikube cluster** — ✅ up (kubectl v1.36.2, minikube v1.38.1, docker driver);
  fraud **3/3 READY**, redis 1/1, metrics-server enabled.
- **screenshots/** — 🟡 text captures `01`–`05` + `smoke-test.png` (public Azure
  `/predict` 200). PNG versions of the local `01`–`05` still to add for submission.
- **Azure deploy** — ✅ done + torn down same day (2026-07-20). Deployed to `centralus`,
  public `/predict` → 200 captured (`screenshots/smoke-test.png`), RG deleted.
- **ANSWERS.md** — ❌ placeholder text only.

## Open decisions
- **D1 — Azure region.** `config.env` sets `LOCATION="eastus2"` and states `centralus` is
  **disallowed** for Azure-for-Students; `README-hw4.md` prose says `centralus`.
  ~~RESOLVED (2026-07-19) → use `eastus2`~~ **SUPERSEDED (2026-07-20):** the kit's
  hard-coded allowlist doesn't match this subscription's actual region policy. First run in
  `eastus2` hit `RequestDisallowedByAzure` on the **ACR create** (the RG itself created fine
  — RG metadata is exempt). It turned out to be **transient/timing** (policy propagation): a
  retry succeeded, and the app actually deployed in **`centralus`** — the very region the kit
  called disallowed. **Deployed FQDN:** `trustbank-fraud.wittyplant-b0b491b3.centralus.azurecontainerapps.io`.
  Lesson: don't trust the kit's static allowlist; on `RequestDisallowedByAzure`, just retry
  and/or query the policy for the real allowed set.
- **D2 — How many short-answer questions?** `assignment.md` lists **3** (adds an HPA
  "if volume doubled" question); `ANSWERS.md`, `README-hw4.md`, and the rubric say **2**.
  **RESOLVED (2026-07-19) → answer all 3** (add the HPA question to `ANSWERS.md`);
  the rubric only requires 2, so the extra is free insurance.
- **D3 — AKS bonus (+10)?** Out of scope for now (Students vCPU quota often blocks it).
  Parked; can add as Phase 6 if desired.
- **D4 — Redis service-link env crash (kit bug).** Service named `redis` makes k8s inject
  legacy `REDIS_PORT=tcp://<ip>:6379`; the app does `int(os.getenv("REDIS_PORT"))` and
  crashes at import (CrashLoopBackOff, port 8000 refuses → probes fail). **RESOLVED
  (2026-07-19) → `enableServiceLinks: false` on the pod template** (stops the injection;
  app uses explicit `REDIS_HOST=redis` + default port 6379). Alternative considered:
  set `REDIS_PORT: "6379"` in env to override the injected value. **NOTE:** the
  `k8s/blue-green/` deployments have the same bug — apply the same fix at step 3.2. **[done:
  fix applied to deployment.yaml + both blue/green manifests.]**
- **D5 — 1 dropped request on the roll (pod-termination race).** Via NodePort the roll
  dropped 1/223 at the end, when an old pod began terminating before kube-proxy removed its
  endpoint. **RESOLVED (2026-07-19) → `preStop: sleep 5` on the container** (graceful drain);
  re-run gave 181/181, 0 dropped. `maxUnavailable: 0` + readiness only cover scale-*up*.

## Pinned facts (don't rediscover)
- Image: `ghcr.io/rfsalas/trustbank-fraud:v1`; rolling-update target tag: **`:v2`**.
- Container port **8000** (named `http`); Service port **80** → `targetPort: http`.
- Endpoints: `/health` (probes, no Redis) and `/predict` (reads Redis, but falls back to
  built-in scorer so it returns 200 even with no seeded data).
- onyen / owner label value: **`burns24`**.
- Local access: `kubectl port-forward svc/trustbank-fraud 8080:80` → `http://localhost:8080`.
- HPA needs metrics-server: `minikube addons enable metrics-server` (else TARGETS `<unknown>`).
- Blue-green Service is `trustbank-fraud-bg`; flip with `./scripts/bluegreen_switch.sh green`.
- Deploy name is `trustbank-fraud`; pod label selector `app=trustbank-fraud`.

## Target structure
```
k8s/
  deployment.yaml   ← limits 250m/192Mi · owner: burns24 (metadata + template) · [edited]
  hpa.yaml          ← averageUtilization 40 · maxReplicas 8 · [edited]
  service.yaml      ← as-is (LoadBalancer)
  redis.yaml        ← as-is
  blue-green/       ← as-is
ANSWERS.md          ← short answers filled
screenshots/        ← all required evidence PNGs (NEW)
```
Required screenshots (the grade): `get pods` 3/3 · `get svc` + `/predict` 200 ·
`get hpa` (40%/max8, real TARGETS) · self-healing recovery · rolling-update 0 dropped ·
Azure `/predict` 200 · Azure teardown (`az group exists` → false).

## Build order (one unit at a time)

### Phase 1 — Tune manifests to spec (the [auto] checks)
- [x] **1.1** `deployment.yaml`: set container **limits** to `cpu: 250m`, `memory: 192Mi`
      (leave requests `100m/128Mi`). *Check:* `grep -A2 'limits:' k8s/deployment.yaml`
      shows `250m` and `192Mi`.
- [x] **1.2** `deployment.yaml`: add `owner: burns24` to **both** `metadata.labels` and
      `spec.template.metadata.labels`. *Check:* `grep -c 'owner: burns24' k8s/deployment.yaml`
      returns `2`.
- [x] **1.3** `hpa.yaml`: `averageUtilization: 40`, `maxReplicas: 8` (keep `minReplicas: 3`).
      *Check:* `grep -E 'averageUtilization|maxReplicas' k8s/hpa.yaml` shows `40` and `8`.
- [x] **1.4** Validate all manifests parse. *Check:* `kubectl apply --dry-run=server -f k8s/`
      succeeds for every file. (Client dry-run needs a cluster's OpenAPI; ran server-side
      once Minikube was up — all 6 resources validated.)

### Phase 2 — Local bring-up + Part 1 evidence (55 pts)
- [x] **2.0** (parking-lot, D4) Fix the Redis service-link env crash: add
      `enableServiceLinks: false` to `deployment.yaml` pod template. *Check:* pods no longer
      CrashLoopBackOff on the `int('tcp://…')` error; rollout completes.
- [x] **2.1** Bring up Minikube with metrics-server and apply everything
      (`minikube start`; `minikube addons enable metrics-server`; `./scripts/local_up.sh`).
      *Check:* `kubectl get deploy trustbank-fraud` shows **3/3 READY**.
- [x] **2.2** Re-apply edits and screenshot state (`kubectl apply -f k8s/`;
      `kubectl get pods,svc,hpa -o wide`). *Check:* screenshot saved to `screenshots/`;
      HPA shows real `TARGETS` (not `<unknown>`), `40%`, `max 8`; 3/3 pods.
      → `screenshots/01-pods-svc-hpa.txt` (HPA `cpu: 2%/40%`, max 8, 3/3).
- [x] **2.3** Verify `/predict` (`kubectl port-forward svc/trustbank-fraud 8080:80`;
      `./scripts/smoke_test.sh http://localhost:8080`). *Check:* screenshot shows **200**
      + a fraud decision. → `screenshots/02-predict-smoke.txt` (HTTP 200,
      `is_fraud:1`, `model_version:sklearn-logreg-v1`).
- [x] **2.4** Self-healing: delete one pod and capture recovery
      (`kubectl delete pod <one>`; `kubectl get pods`). *Check:* screenshot shows a new pod
      and the set returning to **3/3**. → `screenshots/03-self-healing.txt`.

### Phase 3 — Zero-downtime updates (25 pts)
- [x] **3.0** (parking-lot, D5) Add a `preStop` drain (`sleep 5`) to `deployment.yaml` so a
      terminating pod leaves Service endpoints before uvicorn stops. *Check:* rolling demo
      drops from 1→0 with the hook in place.
- [x] **3.1** Student-driven rolling update to `:v2` under load. Drive traffic via the
      Service **NodePort** (`http://$(minikube ip):30764`), not single-pod port-forward, so
      the client survives pod churn. *Check:* **`dropped: 0`** → `screenshots/04-rolling-update.txt`
      (181/181, 0 dropped).
- [x] **3.2** Blue-green cutover + rollback (`kubectl apply -f k8s/blue-green/`;
      `./scripts/bluegreen_switch.sh green`; then `blue`). *Check:* Service `trustbank-fraud-bg`
      selector flips color and `/predict` still serves → `screenshots/05-blue-green.txt`
      (selector blue→green→blue, `/predict` 200 throughout).

### Phase 4 — Azure Container Apps (required, 20 pts)
- [x] **4.1** Deploy to Azure (`./deploy_azure.sh`; landed in `centralus` after a transient
      region-policy block on `eastus2` — see D1). App provisioned, public ingress live.
      *(No separate `/health` capture; 4.2's public `/predict` 200 supersedes it — reaching
      `/predict` proves the app is up and publicly routable.)*
- [x] **4.2** Public `/predict` 200 (`./scripts/smoke_test.sh https://<fqdn>`).
      *Check:* ✅ `screenshots/smoke-test.png` shows **HTTP 200** from the Azure FQDN
      (`fraud_probability:1.0, is_fraud:1, model_version:sklearn-logreg-v1`).
- [x] **4.3** Same-day teardown (`./teardown_azure.sh`, suffix `burns24`). *Check:* RG delete
      issued same day; confirm with `az group exists -n rg-data789-hw4-burns24` → `false`.

### Phase 5 — Short answers + submission
- [x] **5.1** Fill `ANSWERS.md` (resolve **D2** — answered all 3, added the 3rd/HPA
      question). *Check:* ✅ all 3 have real 2–3 sentence answers, no placeholders; grounded
      in our build (maxUnavailable:0 + preStop, /health Redis-free design, HPA scale formula).
      Pending Matt's review for voice/accuracy.
- [ ] **5.2** Assemble `screenshots/`, confirm README, walk the rubric checklist, and (when
      Matt asks) commit + push to the public repo. *Check:* every row in
      `HW4-rubric-checklist.md` A/B/C has its evidence present.

## Progress log
- 2026-07-19 — Plan created. Oriented on kit; confirmed the 3 to-spec deltas (limits
  250m/192Mi, owner: burns24, HPA 40%/max8). Decisions: D1 region=eastus2 (RESOLVED),
  D2 short-answer count (OPEN, default answer all 3), D3 AKS bonus parked. Split: Claude
  edits manifests, Matt runs cluster/Azure + captures screenshots. Nothing implemented yet.
- 2026-07-19 — Steps 1.1–1.3 done. Edited `k8s/deployment.yaml` (limits 250m/192Mi;
  `owner: burns24` on Deployment metadata + pod template) and `k8s/hpa.yaml`
  (averageUtilization 40, maxReplicas 8). Verified: grep confirms limits, owner-label
  count = 2, HPA 40/8. Next: **1.4** validate all manifests parse (`kubectl apply
  --dry-run=client -f k8s/`).
- 2026-07-19 — Installed kubectl v1.36.2 + minikube v1.38.1 to `~/.local/bin`; started
  Minikube (docker driver), enabled metrics-server. **1.4** ✅ server-side dry-run of all
  6 resources passed. **2.0** (D4) discovered + fixed: pods CrashLoopBackOff because the
  `redis` Service injects `REDIS_PORT=tcp://…` and the app int()-parses it; added
  `enableServiceLinks: false`. **2.1** ✅ after re-apply, `trustbank-fraud` is **3/3 READY**,
  0 restarts. D2 resolved (answer all 3). Next: **2.2** screenshot `get pods,svc,hpa`
  (HPA needs ~1 min for metrics-server to populate real TARGETS, not `<unknown>`).
- 2026-07-19 — **Phase 2 (Part 1, 55 pts) complete.** **2.2** ✅ HPA populated to
  `cpu: 2%/40%` (max 8), 3/3 pods → `screenshots/01-pods-svc-hpa.txt`. **2.3** ✅ `/predict`
  returned HTTP 200 (`is_fraud:1`, `model_version:sklearn-logreg-v1`) via port-forward →
  `screenshots/02-predict-smoke.txt`. **2.4** ✅ deleted a pod, controller spawned a
  replacement in ~2s and returned to 3/3 → `screenshots/03-self-healing.txt`. Evidence is
  text captures (Matt to add PNGs for Canvas). Port-forward left running in background (PID
  in scratchpad `pf.pid`). Next: **Phase 3** zero-downtime updates — 3.1 rolling update to
  `:v2` (0 dropped), 3.2 blue-green (remember D4 fix on blue/green manifests first).
- 2026-07-19 — **Phase 3 (Part 2, 25 pts) complete.** First 3.1 attempt via port-forward
  showed 14 "drops" — artifact of port-forward binding one pod that died on the roll
  (`lost connection to pod`). Switched to Service NodePort → 1 drop (D5 termination race) →
  added `preStop: sleep 5` → **181/181, 0 dropped** (`screenshots/04-rolling-update.txt`).
  **3.2** ✅ applied D4 fix to blue+green, both 3/3; selector flipped blue→green→blue,
  `/predict` 200 throughout (`screenshots/05-blue-green.txt`). Local port-forward from Phase 2
  is dead (killed by the roll). Next: **Phase 4** Azure (needs Matt's `az login`; region
  eastus2 per D1). Parking: reset main deploy to `:v1`; optionally delete blue-green stack.
- 2026-07-20 — **Phase 4 (Azure floor, 20 pts) complete.** Matt ran `deploy_azure.sh` (with
  the suffix set to onyen `burns24`). `eastus2` ACR create hit a transient
  `RequestDisallowedByAzure`; retry succeeded and the app deployed in **`centralus`** (D1
  updated — kit's static allowlist is unreliable). Public `/predict` → **HTTP 200** captured
  at `screenshots/smoke-test.png`. **4.3** ✅ `teardown_azure.sh` run same day (RG delete
  issued). Caught + removed two teardown-script bugs found while reviewing: a stray
  region-probe loop accidentally pasted at the bottom (would have *created* 7 probe RGs+ACRs
  during teardown) — Matt removed it. Next: **Phase 5** — 5.1 fill `ANSWERS.md` (all 3 per
  D2), 5.2 assemble screenshots + rubric walk + commit/push when Matt asks. Parking still
  open: local cluster reset to `:v1`, optional blue-green teardown (cosmetic — Azure is done).
- 2026-07-20 — **5.1 done.** Confirmed the 3rd question from `docs/assignment.md:152` (HPA "if
  volume doubled") and wrote all 3 answers into `ANSWERS.md`, grounded in our implementation.
  Cluster found Stopped (both parking-lot cleanups now moot — nothing running). Matt is
  re-capturing the local Part 1/2 evidence as PNGs (`minikube start` → 5 shots via NodePort
  `$BASE`). Next: **5.2** — swap PNGs into `screenshots/`, walk `HW4-rubric-checklist.md`,
  then commit + push when Matt asks. 16/17 steps.
