# scripts

| Script | Purpose |
|---|---|
| `build-python-sims.sh` | Build the three python-sims images (creates new `robotics-*` images only) |
| `env-check.sh` | Report user, Python, simulator versions, GPU and display inside a container (also installed as `env-check` in the images) |
| `x11-allow.sh` | Allow containers running as your user to use the X11 display |

No script in this repository removes, rebuilds or renames an existing (legacy) image or container.

## `workstation-check.sh`

Read-only health check: legacy Humble images, containers, bind-mount sources and frozen checkout; `robotics-*` images; workspace symlinks; Git repository state; disk. Exits 1 if a preservation check fails. Defaults match the reference development machine; override with `ROBOTICS_ROOT`, `LEGACY_REPO`, `LEGACY_HEAD`, `LEGACY_IMAGES`, `LEGACY_CONTAINERS`.

- `robotics-env.sh`: start any robotics-* environment (`list`, `<env> [command]`); a fresh `--rm` container per run, no Compose needed.
