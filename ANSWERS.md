# HW4 — Short Answers

Answer each question in 2–3 sentences.

## 1. Rolling-update safety
Why does the Deployment use `maxUnavailable: 0`, and what would change if it were `maxUnavailable: 1`?

> `maxUnavailable: 0` (paired with `maxSurge: 1`) means Kubernetes brings a new pod up and waits for it to pass its readiness probe *before* it removes any old pod, so the Deployment never drops below its full 3 ready replicas during a roll — that's what keeps in-flight requests from being dropped. With `maxUnavailable: 1`, Kubernetes could terminate an old pod before its replacement is Ready, letting capacity dip to 2/3 mid-rollout; the roll finishes a bit faster but requests can be dropped or slowed during that window. We also added a `preStop: sleep 5` hook so a terminating pod is pulled from the Service endpoints before uvicorn stops, which closed the last 1-in-N race and got us to 0 dropped.

## 2. Health probes
Why do the liveness/readiness probes target `/health` instead of `/predict`?

> `/health` returns 200 cheaply without touching Redis or running the model, so it reports whether *this pod's* process is alive and ready — exactly what a probe should measure. Pointing probes at `/predict` would couple pod health to external dependencies: a Redis blip or a slow scoring path would fail the probe and trigger needless restarts (liveness) or yank the pod from the Service (readiness), turning a downstream hiccup into a self-inflicted outage. Practically, `/predict` also requires a POST body with a valid transaction, whereas probes issue simple GETs — `/health` is the right lightweight signal.

## 3. Autoscaling behavior
Your HPA scales at 40% CPU up to 8 pods — if request volume doubled, what would you expect to happen, and what happens once it reaches the maximum?

> As load rises, average CPU climbs past the 40%-of-request target, so the HPA computes `desiredReplicas = ceil(currentReplicas × currentUtilization ÷ target)` and scales out from the 3-replica floor toward 8, adding pods until average utilization settles back near 40%. Once it hits `maxReplicas: 8` it can't add any more capacity: CPU per pod keeps climbing above target, latency grows, and eventually requests queue up or time out. At that point the fix is to raise the max (and make sure the cluster/node pool has the CPU to back it), right-size the CPU request, or optimize the scoring path — the HPA alone can't scale past its ceiling.
