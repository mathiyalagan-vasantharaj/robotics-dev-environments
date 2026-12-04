# Conventions

**Branches:** `main` always works and changes only via pull requests. Work branches: `feature/<topic>`, `fix/<topic>`, `docs/<topic>`, `chore/<topic>`, `exp/<topic>`.

**Commits:** [Conventional Commits](https://www.conventionalcommits.org/): `<type>(<scope>): <imperative summary>`; types `feat fix docs refactor test build ci chore exp`.

**Versions:** tags `vMAJOR.MINOR.PATCH` ([SemVer](https://semver.org/)); changes recorded in [`CHANGELOG.md`](CHANGELOG.md) ([Keep a Changelog](https://keepachangelog.com/)).

**Never commit:** SSH keys, tokens, `.env` files, credentials, personal data of other people, large videos or datasets, `build/ install/ log/`.
