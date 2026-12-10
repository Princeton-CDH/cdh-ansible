python
======

Installs a specified version of Python and uses `uv` to create a virtual environment. Dependencies are installed from `pyproject.toml` with `uv sync` (`--locked` if `uv.lock` exists). If `pyproject.toml` is missing or `uv sync` fails, the role falls back to `requirements.txt` when available.

Requirements
------------

The project directory (`python_app_path`) must already exist. Virtual environment setup and cleanup run as `python_user`. This account needs write and search (execute) access to directories where it creates or removes entries, including directories in an old virtual environment during recursive removal. A legacy environment created by another account may need to be removed by an administrator before deployment.

Migrating from `env` to `.venv`
---------------------------------

If `{{ python_app_path }}/env` is a directory (not a symlink), the `install_dependencies.yml` task will remove it recursively before creating or updating the new virtualenv (it does not verify that it is a python virtualenv, only that it is a directory with our previous naming convention).

This removal is to ensure everything is using the new python virtualenv and to avoid doubling the size of installed dependencies on disk for applications that have heavy requirements.

Since a newly deployed version is not live until the deploy finishes successfully, this removal should not impact running applications. The exception to this is redeployment of an existing version that is already the active version on the server when migrating from old virtualenv to new uv virtualenv.

The `python_venv_path` variable should _not_ be customized to use the old naming convention of `env` but this is not enforced by the role.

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
- `uv_clear_venv`: defaults to `false`. Normally, the role skips virtualenv creation if `{{ python_venv_path }}/pyvenv.cfg` exists. Set this to `true` to bypass that check and run `uv venv --clear`, replacing the existing environment before installing dependencies.

To rebuild the virtualenv for a single playbook run:

```sh
uv run ansible-playbook playbooks/<name>.yml -e uv_clear_venv=1
```

Leave the override off for normal deploys. While enabled, the role clears and recreates the environment every time the creation task runs.

Example Playbook
----------------

```yml
- hosts: myapp
  roles:
    - { role: python, python_version: "3.12", python_user: "conan" }
```
