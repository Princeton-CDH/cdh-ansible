# Use uv for installing python dependencies

- Status: proposed
- Deciders: @rlskoeser, @laurejt, @kayiwa; reviewed by @tanhaow
- Authors: initial draft by @laurejt; revised and expanded by @rlskoeser; reviewed and updated for accuracy against implementation with OpenCode:GPT-Sol-6.2-Fast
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
- The `python` role no longer honors the pip extra-args settings. The htr inventory drops its pip-specific flags, including `--no-deps`; `uv pip install` resolves htr2hpc dependencies normally.
- uv caching is enabled by default. Setting `uv_no_cache: true` sets `UV_NO_CACHE=1` for the dependency tasks and exports it in the deploy-user profile. This bypasses caching without purging existing caches. The htr inventory enables it because the previous pip cache for Torch and CUDA filled the staging disk.
- By default, the role skips virtualenv creation if `pyvenv.cfg` exists in `python_venv_path`. Setting `uv_clear_venv: true` bypasses that guard and runs `uv venv --clear` to recreate the environment before installing dependencies.
- The `build_dependencies` role installs `uv` from the `astral-uv` snap package and verifies that it is at or above the configured minimum version on deployment hosts outside Ansible check mode.
- After installing dependencies, the role fails deployment if an installed package is below its configured minimum in `python_min_package_versions`. This is a security backstop: the eMudhra/emSign CA incident prompted the minimum for `certifi`. The check skips absent packages and does not modify the environment. If it fails, update the application's lockfile or requirements and redeploy.
- The `python` role sets `UV_NO_DEV=1` and `UV_NO_SYNC=1` for deploy tasks and in a deploy-user profile fragment. `UV_NO_DEV` excludes the `dev` group, not other configured default groups. `UV_NO_SYNC` prevents `uv run` from syncing implicitly; it does not prevent an explicit `uv sync`.

### Positive Consequences

- Deploy tooling is consistent with development and CI tooling.
- Installing python dependencies should be faster.
- We can make better use of dependency groups and optional dependencies by managing required python packages in `pyproject.toml` files.
- When security vulnerabilities are discovered in python tooling, we can update to a secure version of `uv` across all projects.

### Negative Consequences

- The default virtualenv directory changes from `env` to `.venv`. `python_venv_path` identifies the environment for the release being deployed; `current_deploy_venv_path` identifies the active release's environment for the deploy-user login profile.
  - Before setting up the configured virtualenv, the role recursively deletes `{{ python_app_path }}/env` if it is a directory. It leaves symlinks alone and does not verify that the directory is a virtualenv. Redeploying a live release can disrupt the application if it still uses that directory.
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
