# scripts

| Script | Purpose |
|---|---|
| `build-python-sims.sh` | Build the three python-sims images (creates new `robotics-*` images only) |
| `env-check.sh` | Report user, Python, simulator versions, GPU and display inside a container (also installed as `env-check` in the images) |
| `x11-allow.sh` | Allow containers running as your user to use the X11 display |

No script in this repository removes, rebuilds or renames an existing (legacy) image or container.
