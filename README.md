# Evidence for opencost/opencost-helm-chart#430

By default the chart's plugin installer asks GitHub which plugins release is the latest, every time the pod starts. If that lookup fails, the install fails with a confusing 404. This folder shows that on `main`, and what the pull request does instead.

Each test renders the chart's install script and runs it in `curlimages/curl:8.24.0`, pinned by digest. The chart itself uses `curlimages/curl:latest`, which was the same image on 22 December 2026. `main` is commit a791bbab, the pull request is commit 92e601eb.

| Folder in `before/` and `after/` | Setting | GitHub lookup |
|---|---|---|
| `default` | default values | works |
| `default-lookup-fails` | default values | fails |
| `latest` | `plugins.version: ""` | works |
| `latest-lookup-fails` | `plugins.version: ""` | fails |

In each one, `install_plugins.sh` is the script that ran and `output.txt` is what it printed, with the exit code and the checksum of the downloaded plugin. To make the lookup fail, the test points it at a page that does not exist. That gives an HTTP 404. A real rate limit was not tested.

`unit-tests/` holds the pull request's plugin tests, run on `main`'s chart and on its own.

## Run it yourself

```sh
./reproduce.sh before
./reproduce.sh after
./reproduce.sh tests
./reproduce.sh clean
```

It needs bash, git, Helm, Docker and helm-unittest, but no cluster. It takes under a minute once the curl image is downloaded, and the results go to `out/`. It was tested on macOS (arm64) with Helm 4.3.2 and helm-unittest 1.0.3.

What can differ from the saved results:

- On amd64, the plugin's file name and checksum are different.
- After the next plugins release, the tests that look up the latest version will show that one instead of v0.0.16.
- The order of some trace lines (`+ …`) and the test times vary.

Read the printed results: the script itself exits 0 even when the install it shows has failed. `tests` runs the whole plugins test file, 17 tests. On `main`, three of the four new ones fail.
