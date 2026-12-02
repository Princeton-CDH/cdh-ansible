# Use uv for installing python dependencies

* Status: proposed
* Deciders: @rlkoeser, @laurejt
* Date: 2026-12-02

Technical Story: [#540](https://github.com/Princeton-CDH/cdh-ansible/issues/540), [#564](https://github.com/Princeton-CDH/cdh-ansible/issues/564)

## Context and Problem Statement

With the recent [pip vulnerability](https://www.cve.org/CVERecord?id=CVE-2026-133949), we need to ensure that CDH applications and playbooks install and use safe versions of Python and `pip`.

## Considered Options

1. Continue using `pip` but ensure that we are installing a safe version
2. Switch to using `uv` for installing python dependencies

## Decision Outcome

Switch to using `uv` for creating Python virtual environments and installing dependencies when deploying CDH applications.
Since this option involves more architectural changes, we will adopt option 1 so that we can safely deploy applications during the time it takes to implement option 2. 

### Positive Consequences 

* An application's python configurations are more centralized within the `pyproject.toml`


### Negative Consequences 

* `uv`'s default location for a virtual environment does not align with the existing configuration


## Pros and Cons of the Options

### Continue using `pip`

* Good, because it's faster to implement so it will reduce the time in which we cannnot safely deploy applications
* Bad, because it will require more maintenance since we are pinning `pip` to a known, secure version
  * Note that this is a more general problem, since `uv` also faces vulnerabilities
* Bad, because we're no longer using `pip` in our development workflows
* Bad, because `pip` cannot install from a `pyproject.toml`

### Switch to `uv`

* Good, because `uv` can manage both virtual environment creation and installing python dependencies
* Good, because `uv` supports a variety of formats for listing dependencies (e.g., `pyproject.toml`, `requirements.txt`)
* Good, because `uv` can read an application's static version from its `pyproject.toml`
* Good, because `uv` has an option for excluding newer package versions craeted after some cutoff which can be either a specific date or a rolling window
* Bad, because `uv` installs the dev group by default
* Bad, because `uv`'s default configurations are not approprite for our setting, since we need to ensure that downstream tasks do not unintentionally modify the python environment
