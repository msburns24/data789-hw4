# HW4 — Short Answers

Answer each question in 2–3 sentences.

## 1. Rolling-update safety

Why does the Deployment use `maxUnavailable: 0`, and what would change if it
were `maxUnavailable: 1`?

> Using `maxUnavailable: 0` and `maxSurge: 1` means Kubernetes will wait for a
> new pod to be fully ready before it removes old pods. The idea there is to
> ensure we always have 3 replicates available at any time, never dropping to
> 2 while bringing up new pods. If we didn't have that, we could possible drop
> requests during the time when the new pod is fully ready, running and 2/3 of
> the usual capacity. The hook `preStop: sleep 5` also helps so that uvicorn
> will wait until the terminating pod is pulled from the Service endpoints
> before stopping.

## 2. Health probes

Why do the liveness/readiness probes target `/health` instead of `/predict`?

> `/health` is an endpoint setup so we can quickly/cheaply tell if the pod is
> running, or if we need to get it up again. Much simpler and less expensive
> than calling the `/predict` endpoint. If we did that, we'd create some close
> coupling between checking pod health and our external dependencies. If Redis
> had a blip or if a scoring path slowed, the probe would fail and could
> trigger a restart on the pod, or worse yank it from service. If that
> happened, we would have gone from a downstream issue to a self-inflicted
> outage. Also, `/predict` is setup to accept POST requests, with a body
> containing a valid transaction to be handled, but obtaining a health check
> comes down to a simple GET request instead, from which the 200 response gives
> a natural signal of a healthy pod.

## 3. Autoscaling behavior

Your HPA scales at 40% CPU up to 8 pods — if request volume doubled, what would
you expect to happen, and what happens once it reaches the maximum?

> As we see load rise to those levels, the average CPU per pod starts to rise
> proportionally, past the 40% target. HPA then keeps adding pods to try to get
> the utilization down near 40% again (balancing the same load across more
> pods). Ones it hits 8, however, we hit our cap -- HPA won't add any more
> pods, so the load on each existing pod keeps rising. At that point we'd see
> latencies start to grow, requests queue up, possible even some timeouts. To
> fix this, we'd need to either (a) raise the max number of pods, (b) increase
> our CPU, or (c) find a way to optimize the scoring path and decrease the avg
> load for each request. When we reach that level, HPA has done its job, and
> it's on us to get things balanced again.
