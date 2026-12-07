# Check Python versions

`playbooks/check_python.yml` reports Python versions on web application servers; it includes everything in the `staging` and `prod` host groups. It does not make any changes to servers.

For each host, it reports:

- The system `python3` version
- The Python version of the currently deployed application virtualenv, based on the configured `install_root` and using any configured python virtualenv path prefix. This check is skipped for any hosts where `app_name` is not defined.

To report on a specific environment or host group, use `--limit` with hostname or group:

```sh
uv run ansible-playbook playbooks/check_python.yml --limit staging
uv run ansible-playbook playbooks/check_python.yml --limit prod
uv run ansible-playbook playbooks/check_python.yml --limit htr
```

Versions are printed as debug output, e.g. `<hostname> system python3 version: 3.13.18`.

To also write a Markdown report on the controller, add `--tags all,md`:

```sh
uv run ansible-playbook playbooks/check_python.yml --limit staging --tags all,md \
  -e "markdown_path=$PWD/python_versions.md"
```

Use `all,md`, not just `md`: `all` keeps the version checks that populate the report, and `md` opts in to writing it. Without `markdown_path`, the report is written to `python_versions.md` under `ANSIBLE_LOCAL_TEMP`, `TMPDIR`, or `/tmp`, in that order.
