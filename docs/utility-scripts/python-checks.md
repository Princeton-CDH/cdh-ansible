# Audit Python repositories in a GitHub organization

The `cdh-ansible` repository includes utility shell scripts for reporting on python versions and python dependencies in repositories across a GitHub organization. They are intended to be run from the top level directory of a local checkout. They are independent of Ansible, but included in this repository since they are relevant for maintenance and for lack of a better place.

## Requirements

- [jq](https://jqlang.org/) for JSON parsing
- [GitHub CLI](https://cli.github.com/) (`gh`); should have an active login session (`gh auth login`) with access to the repositories to be checked. (Minimum v2.95.0 for the `gh repo read-file` command.)
- `uv`

---

Both scripts use the same logic to determine the repositories to check: non-archived, python-language reporitories (current limit set to 500).

Both write CSV to stdout by default; use `-o` to save it to a file. Progress messages are output to stderr.

## Report pinned dev/CI Python versions

```sh
./bin/scan-python-versions.sh -o python-versions.csv Princeton-CDH
```

Most CDH python repositories follow the convention of documenting the python version for development and CI in a top-level `.python-version` file as the single source of truth for that repository (used by `uv sync` locally and in GitHub Actions). The script checks for that file on the default branch (i.e., `main`) and reports on the contents.

CSV fields:

- `repo` - GitHub repository
- `python_version` - contents of `.python-version`; blank if the repository does not have one.

## Report Python dependencies

```sh
./bin/scan-python-deps.sh -o python-deps.csv Princeton-CDH
```

This script uses `uv` and runs `uv pip compile` to resolve dependency versions specified in python package files including `requirements*.txt`, `pyproject.toml`, and `setup.cfg`.

CSV fields:

- `repo` - GitHub repository
- `file` - which file the dependency is specified in
- `package` - python package
- `version` - version of the python package

By default it includes transitive dependencies; run with `--no-deps` to report only direct dependencies.

A file that fails to resolve may produce no rows, so an empty result does not necessarily mean it declares no dependencies.

To check Python versions in use by deployed applications and report on the pinned `.python-version` on GitHub for configured deployment git refs (i.e., `main` for production and `develop` for staging), use the [Check Python versions playbook](../playbooks/check_python.md).
