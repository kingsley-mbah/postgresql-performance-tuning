# Container package

The publishing workflow tests the Python code, builds the container on a GitHub-hosted Linux runner, runs a local smoke test without AWS credentials, and then pushes an image to GitHub Container Registry. Each image has a full commit SHA tag and a moving latest tag. The image is intended for demonstration on x86-64 Linux; use an approved environment and appropriate architecture for live workloads.

After a successful workflow run, inspect the resulting package, configure its visibility intentionally (public for portfolio use), and pull it:

```sh
docker pull ghcr.io/kingsley-mbah/postgresql-performance-toolkit:latest
docker run --rm ghcr.io/kingsley-mbah/postgresql-performance-toolkit:latest python scripts/compare_plans.py --help
```

Containers do not include production credentials. The scripts are read-only; use approved connectivity and TLS for any live database. The workflow is not proof of cloud or production integration. The published image must exist before these pull commands can succeed.
