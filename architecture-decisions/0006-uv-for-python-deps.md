# Use uv for installing python dependencies

- Status: proposed
- Deciders: @rlkoeser, @laurejt, @kayiwa
- Date: 2026-12-02

Technical Story: [#540](https://github.com/Princeton-CDH/cdh-ansible/issues/540), [#564](https://github.com/Princeton-CDH/cdh-ansible/issues/564)

## Context and Problem Statement

The CDH RSE team is increasingly using `uv` to manage python virtual environments and dependencies for current codebases, both for local development and continuous integration on GitHub Actions. We are also using `pyproject.toml` files to document python dependencies, and starting to make better use of optional and dev dependencies.

We used to use `pip` and some older projects still document python dependencies `requirements.txt` files; CDH Ansible playbooks have been updated to support `pyproject.toml` but still rely on `pip` and `venv`.

This divergence means that our deploy is inconsistent with development and CI; in some cases, older versions of `pip` may not support newer conventions in `pyproject.toml` dependencies which we are starting to use more.

## Considered Options

1. Continue using `pip` but ensure that we use a new enough version to support newer `pyproject.toml` options.
2. Switch to using `uv` for creating python virtual environments and installing python dependencies.

## Decision Outcome

- We will update the cdh-ansible `python` role to use `uv` for creating Python virtual environments and installing python dependencies when deploying CDH applications.
- Python dependencies will by installed from `pyproject.toml` file when present; if `uv.lock` file exists, `uv sync` will be run with the `--locked` option. The use of lock files is recommended, but deploy will work without them.
- As a fallback for legacy applications that have not yet migrated to `pyproject.toml`, if the file is not present or does not include dependencies, dependencies will be installed from `requirements.txt` files at the configured path.
- We will install `uv` from the `astral-uv` snap package; for security, we will check that it is above a configured minimum version.
- We will update the `deploy_user` role to make it easier for other roles to configure profile environment variables; the `python` role will add a profile include file with environment variables to configure `uv` not to install development dependencies and not run sync if a `uv run` command is used (i.e., `UV_NO_DEV=1` and `UV_NO_SYNC=1`).

### Positive Consequences

- Deploy logic will be consistent with development and CI workflows and tooling.
- Installing python dependencies should be faster.
- We can make better use of dependency groups and optional dependencies by managing required python packages in `pyproject.toml` files.
- When security vulnerabilities are discovered in python tooling, we can update to a secure version of `uv` across all projects.

### Negative Consequences

- The default path for `uv` python virtual environment does not match our current path convention.
  - We will mitigate by updating the `python_venv_path` ansible variable, which is the source of truth for accessing python for the deployed application.
  - We will update all references to virtualenv path in other roles and distinguish more carefully between the actively running venv and the version being deployed.
- By default, `uv` installs development dependencies, which we do not want installed on servers.
  - We will use environment variables to disable this in playbook commands ([UV_NO_DEV](https://docs.astral.sh/uv/reference/environment/#uv_no_dev) and possibly [UV_NO_DEFAULT_GROUPS](https://docs.astral.sh/uv/reference/environment/#uv_no_default_groups))
  - We will add the same environment variables to the `conan` profile to ensure that running `uv sync` or `uv run` on the servers does not unintentionally install development dependencies.
- During the migration period, we may have duplicate package caching from `pip` and `uv` on servers, which will take up more disk space. We can either clean manually or add steps to ansible to automate cleaning.
  - As `conan` user, run `pip cache info` to report and `pip cache purge` to remove.
- If we deploy a version of an application that has already been deployed, the old virtual environment will not be removed and re-created, which may take longer than just updating the existing virtual environment.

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
- Bad, because `uv` installs the dev group by default;
