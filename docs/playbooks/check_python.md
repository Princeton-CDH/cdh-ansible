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

In future we may add structured output reporting.
