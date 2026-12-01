# Check Python versions

`playbooks/check_python.yml` reports Python versions on web application servers (the `staging` and `prod` host groups). It makes no changes.

For each host, it reports:

- the system `python3` version
- the Python version of the currently deployed application virtualenv (`{{ install_root }}/current/<python_venv_path_prefix>/env`), only for hosts where `app_name` is defined

Use `--limit` to run on a single host or host group:

```sh
uv run ansible-playbook playbooks/check_python.yml --limit staging
uv run ansible-playbook playbooks/check_python.yml --limit prod
uv run ansible-playbook playbooks/check_python.yml --limit htr
```

Versions are printed as debug output, e.g. `<hostname> system python3 version: 3.13.18`.
