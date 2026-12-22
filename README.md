# Evidence for opencost/opencost-helm-chart#429

The chart pulls two third-party images by the tag `latest`: curl, which installs the plugins, and aws-sigv4-proxy. This folder shows the images the chart uses on `main` (commit a791bbab) and with the pull request (commit 8c40042b).

| File | What it is |
|---|---|
| `before/images.txt`, `after/images.txt` | Every image in the rendered Deployment, with plugins and Amazon Managed Prometheus turned on. `deployment.yaml` is the full output |
| `registry.txt` | What the pinned tags and `latest` pointed to in the registries, with the time of the check |
| `unit-tests/` | The pull request's test, run on `main`'s chart (it fails for both images) and on its own (it passes) |

## Run it yourself

```sh
./reproduce.sh before
./reproduce.sh after
./reproduce.sh registry
./reproduce.sh tests
./reproduce.sh clean
```

It needs bash, git, Helm, Docker with buildx, shasum and helm-unittest, but no cluster. It takes under a minute, and the results go to `out/`. The script exits 0 even when the unit tests it shows have failed, so read the printed results. `latest` will point to newer images over time. It was tested on macOS (arm64) with Helm 4.3.2 and helm-unittest 1.0.3.
