# Use uv for installing python dependencies

- Status: proposed
- Deciders: @rlkoeser, @laurejt, @kayiwa
- Date: 2026-12-10

Technical Story: [#540](https://github.com/Princeton-CDH/cdh-ansible/issues/540), [#564](https://github.com/Princeton-CDH/cdh-ansible/issues/564)

## Context and Problem Statement

The CDH RSE team is increasingly using `uv` to manage python virtual environments and dependencies for current codebases, both for local development and continuous integration on GitHub Actions. We are also using `pyproject.toml` files to document python dependencies, and starting to make better use of optional and dev dependencies.

We used to use `pip` and some older projects still document python dependencies `requirements.txt` files; CDH Ansible playbooks have been updated to support `pyproject.toml` but still rely on `pip` and `venv`.

This divergence means that our deploy is inconsistent with development and CI; in some cases, older versions of `pip` may not support newer conventions in `pyproject.toml` dependencies which we are starting to use more.

## Considered Options

1. Continue using `pip` but ensure that we use a new enough version to support newer `pyproject.toml` options.
2. Switch to using `uv` for creating python virtual environments and installing python dependencies.

## Decision Outcome

Implementation: [PR #546](https://github.com/Princeton-CDH/cdh-ansible/pull/546).

- The cdh-ansible `python` role uses `uv` to create Python virtual environments and install dependencies when deploying CDH applications.
- When `pyproject.toml` is present, deployment first tries to install dependencies with `uv sync`, using `--locked` if `uv.lock` exists. Lockfiles are recommended but not required; without one, `uv` resolves dependencies at deploy time.
- If `pyproject.toml` is absent or `uv sync` fails, deployment falls back to the requirements file at the configured path, if it exists. If `uv sync` succeeds, deployment skips the requirements file.
- The updated role removes support for additional command-line args for the `pip` installation, which was used for the `--no-deps` workaround that was previously used for htr2hpc; we have confirmed it is no longer needed when installing with `uv`.
- Installing python dependencies will use standard `uv` caching by default. The cdh-ansible `python` role add a `uv_no_cache` variable that defaults to false; when set to true, package installation will use `--no-cache` / `UV_NO_CACHE=1`. Intended for applications with heavy python dependencies and limited disk space.
- By default, the python role will `uv` will use an existing python virtualenv if it is exists; the cdh-ansible `python` role adds a `uv_clear_venv` variable that defaults to false; when set to true, the environment will be cleared and recreated. (Uses `uv venv --clear` and skips idempotence check.)
- The `build_dependencies` role installs `uv` from the `astral-uv` snap package and verifies that it is at or above the configured minimum version on deployment hosts outside Ansible check mode.
- After installing dependencies, deployment rejects versions below the configured minimums for selected packages that are present in the application virtual environment. The check does not install missing packages or upgrade installed ones.
- The `python` role sets `UV_NO_DEV=1` and `UV_NO_SYNC=1` for deploy tasks and in a deploy-user profile fragment. `UV_NO_DEV` excludes the `dev` group, not other configured default groups. `UV_NO_SYNC` prevents `uv run` from syncing implicitly; it does not prevent an explicit `uv sync`.

### Positive Consequences

- Deploy tooling is consistent with development and CI tooling.
- Installing python dependencies should be faster.
- We can make better use of dependency groups and optional dependencies by managing required python packages in `pyproject.toml` files.
- When security vulnerabilities are discovered in python tooling, we can update to a secure version of `uv` across all projects.

### Negative Consequences

- The default virtualenv directory changes from `env` to `.venv`. `python_venv_path` identifies the environment for the release being deployed; `current_deploy_venv_path` identifies the active release's environment for the deploy-user login profile.
  - When redeploying a version that was previously deployed with the old `pip` and python `virtualenv` configuration, th updated `python` role will check for an old `env` directory and recursively delete it before creating the new one in `.venv`. It only checks if `env` is a directory; does not remove symlinks and does not check if it is a python virtualenv. When applying the update to a deployed version that is already live, removing the old virtualenv could result in disruption until the new version is fully deployed.
  - Before rolling back to a release that only has `env`, redeploy it to create `.venv` or ensure the service and login profile point to its legacy environment. Switching the active release alone does not create `.venv`.
- During the migration period, we may have duplicate package caching from `pip` and `uv` on servers, which will take up more disk space. We can either clean manually or add steps to ansible to automate cleaning.
  - As `conan` user, run `pip cache info` to report and `pip cache purge` to remove.

## Pros and Cons of the Options

### Continue using `pip`

- Good, because fewer changes to require a minimum version that is secure and has the features we need.
- Bad, because it will continue require maintenance to ensure we are using a new enough version.
- Bad, because we're no longer using `pip` in our development workflows.

### Switch to `uv`

- Good, because `uv` can manage both virtual environment creation and installing python dependencies
- Good, because `uv` supports a variety of formats for listing dependencies (e.g., `pyproject.toml`, `requirements.txt`)
- Good, because `uv` can read an application's static version from its `pyproject.toml`
- Good, because `uv` has better support for excluding newer package versions based on specific cutoff dates or rolling windows, and also supports cooldown periods for package updates, which is useful for security and stability.
- Bad, because `uv` installs the `dev` group by default unless we explicitly exclude it on servers.
