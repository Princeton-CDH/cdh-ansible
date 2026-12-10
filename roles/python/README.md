python
======

Installs a specified version of Python and uses `uv` to create a virtual environment. Dependencies are installed from `pyproject.toml` with `uv sync` (`--locked` if `uv.lock` exists). If `pyproject.toml` is missing or `uv sync` fails, the role falls back to `requirements.txt` when available.

Requirements
------------

The project directory (`python_app_path`) must already exist. Virtual environment setup and cleanup run as `python_user`. This account needs write and search (execute) access to directories where it creates or removes entries, including directories in an old virtual environment during recursive removal. A legacy environment created by another account may need to be removed by an administrator before deployment.

Migrating from `env` to `.venv`
---------------------------------

If `{{ python_app_path }}/env` is a directory (not a symlink), the `python-deps` tasks remove it recursively before creating or updating the replacement environment, which defaults to `{{ python_app_path }}/.venv`. In a staged deploy, this removes `env` from the release being prepared, not the live release. The new release goes live only after deployment succeeds. Keep `env` reserved for the legacy virtual environment: the cleanup does not verify that it is a virtual environment. Do not use `env` as a custom environment path or keep application data there.

Role Variables
--------------

- `python_user`: the user account that will run python; should have access to `python_app_path`
- `python_version`: version of python to be installed
- `python_app_path`: location where this version of python will be used
- `python_venv_path`: location to create the virtual environment; optional. default is `{{ python_app_path }}/.venv`
- `current_deploy_venv_path`: virtualenv used by the deploy user's login profile; defaults to `{{ current_deploy }}/.venv`. Override this for a custom virtualenv layout.
- `python_executable`: interpreter path for commands; defaults to `{{ python_venv_path }}/bin/python`.
- `python_requirements_file`: path to `requirements.txt` file; optional. default is `{{ python_app_path }}/requirements.txt`
- `pyproject_toml_file`: path to `pyproject.toml` file for installing dependencies; default is `{{ python_app_path }}/pyproject.toml`

Example Playbook
----------------

```yml
- hosts: myapp
  roles:
    - { role: python, python_version: "3.12", python_user: "conan" }
```
