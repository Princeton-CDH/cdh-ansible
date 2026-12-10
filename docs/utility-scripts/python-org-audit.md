# Audit Python repositories in a GitHub organization

Run these scripts from the root of the `cdh-ansible` checkout. They scan default branches without cloning repositories or running Ansible. Both require Bash, `jq`, and the GitHub CLI (`gh`), authenticated with `gh auth login` and able to access the repositories you want to audit.

Each script scans at most 500 non-archived repositories returned by GitHub's Python language filter. Both write CSV to stdout by default; use `-o` to save it to a file. Progress messages go to stderr.

## Report Python version pins

```sh
./bin/scan-python-versions.sh -o python-versions.csv Princeton-CDH
```

The CSV columns are `repo,python_version`. The script reads the root-level `.python-version` file, leaves the value blank if the file is absent, and quotes multiline values as a single CSV field. It requires a version of `gh` that supports the preview `gh repo read-file` command. It reports pins without checking them against a minimum version.

## Report resolved Python dependencies

```sh
./bin/scan-python-deps.sh -o python-deps.csv Princeton-CDH
```

This script also requires `uv`. It looks for dependency files such as `requirements*.txt`, `pyproject.toml`, and `setup.cfg` and uses `uv pip compile` to resolve versions. The CSV columns are `repo,file,package,version`. By default it includes transitive dependencies; add `--no-deps` to report only direct dependencies. A file that fails to resolve may produce no rows, so an empty result does not necessarily mean it declares no dependencies.

To check Python on deployed hosts or inspect pins at configured deployment refs rather than default branches, use the [Check Python versions playbook](../playbooks/check_python.md).
