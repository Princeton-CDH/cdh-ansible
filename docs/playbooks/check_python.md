# Check Python versions

`playbooks/check_python.yml` reports Python versions on web application servers; it includes everything in the `staging` and `prod` host groups. It does not make any changes to servers.

To audit default branches across a GitHub organization instead of checking deployed versions and configured deployment refs, use the [Python repository audit scripts](../utility-scripts/python-org-audit.md).

For each host, it reports:

- The system `python3` version
- The Python version of the currently deployed application virtualenv, based on the configured `install_root` and using any configured python virtualenv path prefix. This check is skipped for any hosts where `app_name` is not defined.
- The `python_version` configured in inventory.
- The repository's `.python-version` at the configured Git ref. The controller fetches the file from GitHub.com or GitLab.com; unavailable pins are reported as `N/A`.

To report on a specific environment or host group, use `--limit` with hostname or group:

```sh
uv run ansible-playbook playbooks/check_python.yml --limit staging
uv run ansible-playbook playbooks/check_python.yml --limit prod
uv run ansible-playbook playbooks/check_python.yml --limit htr
```

The console prints one combined version summary per host, with fields such as `system python3=3.13.18`.

To also write a Markdown report on the controller, add `--tags md`:

```sh
uv run ansible-playbook playbooks/check_python.yml --limit staging --tags md \
  -e "markdown_path=$PWD/python_versions.md"
```

The version checks run with or without `--tags md`, including in `--check` mode. Markdown output is opt-in and is not written in `--check` mode. Without `markdown_path`, the report is written to `python_versions.md` under `ANSIBLE_LOCAL_TEMP`, `TMPDIR`, or `/tmp`, in that order.

## Security minimums

Edit `python_min_versions` at the top of `playbooks/check_python.yml`. Use one quoted `major.minor` key per supported branch, with a full `major.minor.patch` minimum. No inventory changes or extra arguments are needed.

Only repository `.python-version` pins are checked against these minimums. If any pins are below their minimum, the playbook prints one console warning, grouped by Python minor version, with one entry per repository and Git ref. The Markdown report keeps its per-host rows and marks below-minimum pins with ⚠️ in the `.python-version` column.

Unavailable pins, pins without a full patch version, and pins on branches without a configured minimum are skipped. No warning means none of the pins checked were below their minimum, not that every pin was checked.
