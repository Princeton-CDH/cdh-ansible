# eScriptorium / htr2hpc

[eScriptorium](https://gitlab.com/scripta/escriptorium) is an open-source handwritten text recognition (HTR) application. CDH runs a customized instance that integrates with Princeton's HPC clusters via the [htr2hpc](https://github.com/Princeton-CDH/htr2hpc) package.

- eScriptorium software: https://gitlab.com/scripta/escriptorium
- htr2hpc software: https://github.com/Princeton-CDH/htr2hpc

## Deploying

The eScriptorium application, including the htr2hpc package, is deployed to
staging or production with the `escriptorium` playbook. Staging is the default;
pass `-e runtime_env=production` for production.

Two variables control what gets deployed:

- `escriptorium_gitref`: the eScriptorium git ref (release tag). Set in
  `inventory/group_vars/htr/vars.yml`; it is the same for staging and production
  and overrides the cdh-ansible default `gitref` for each environment.
- `htr2hpc_gitref`: the htr2hpc git ref (branch or release tag). Uses `ref` if
  specified; otherwise defaults to `develop` on staging and `main` on production.

Development versions of eScriptorium include Django migrations which modify the
database schema and are difficult to roll back. The `ref` variable only controls
the htr2hpc version; the playbook always deploys the eScriptorium version
specified by `escriptorium_gitref`.

Example staging deploy:

```sh
ansible-playbook playbooks/escriptorium.yml -e ref=develop
```

To install a different version of eScriptorium you must update
`escriptorium_gitref`. If you are testing a new version on staging that includes
database migrations, you will likely need to restore the database from a backup
if you need to deploy an older version of eScriptorium.

To deploy a new htr2hpc release to production, set `ref` to the
release tag (release tags have no `v` prefix):

```sh
ansible-playbook playbooks/escriptorium.yml -e runtime_env=production -e ref=0.9.0
```

## Updating htr2hpc

There is no separate step for updating htr2hpc: every run of the playbook
reinstalls the htr2hpc package from `htr2hpc_gitref`, even if the version string
has not changed (pip is run with `--force-reinstall --no-deps`, because pip
compares version strings, not commit SHAs). To pick up new commits on a branch,
or to deploy a new release, run the playbook again.

- `--no-deps` means new htr2hpc dependencies are **not** installed automatically;
  add them to the playbook configuration before deploying a release that needs them.
- On staging, the exact htr2hpc commit that was installed is written to the
  eScriptorium local settings as `HTR2HPC_GITREF`. Production leaves it unset, so
  htr2hpc uses its own release tag.
- Celery, nginx, and Django Channels are restarted to pick up the new code.

## Backing up and restoring staging

Staging holds test data that takes time to set up, and a wrong deploy (for example
a different eScriptorium version) can migrate the database in a way that redeploying
the old version does not undo. Take a baseline backup once the test data is in place,
and before upgrading eScriptorium on staging.

```sh
ansible-playbook playbooks/escriptorium_backup.yml
```

The backup is written to `/home/conan/backups/staging-baseline-<date>/` on the VM and to
`/mnt/nfs/cdh/htr/backups/staging-baseline-<date>/` on NFS (readable only by `conan`,
since the dump contains user data). Each baseline has the database dump, a media
archive, a manifest with row counts, and checksums. Use `-e htr_backup_name=<name>`
to choose the name instead of the date. The playbook stops if the deployed
eScriptorium is not the version this application is set to deploy, or if migrations
are pending, so it cannot back up a database that does not match the code.

To roll staging back to a baseline (this replaces the staging database and all media
files, and is refused on production):

```sh
ansible-playbook playbooks/escriptorium_restore.yml -e htr_backup_name=<name>
```

It stops eScriptorium on both VMs, loads the dump into a temporary database and swaps it
in only if that succeeds, restores the media files, checks the row counts against the
manifest, and starts eScriptorium again. If anything fails, eScriptorium is left
stopped. Restoring takes 10 to 30 minutes, almost all of it writing media files to NFS,
so allow for that in any Tower timeout.

The dump is made with `--no-comments`: the application's database user is not allowed
to restore the `COMMENT ON EXTENSION` statement that a default dump contains.

## Rebuilding staging from an empty database

If you wipe the staging database instead of restoring a backup:

- Run `migrate sites` before the full `migrate`. On an empty database
  `users.0015_update_domain_n_site_name` runs before the `sites` tables exist and fails.
- The migrations create a superuser `admin` with the password `admin`. Set a strong
  password (or lock the account) before anyone can reach the site.
- Load the content snippets (see [First deploy of a new instance](#first-deploy-of-a-new-instance)).

## Upgrading eScriptorium

The eScriptorium version is set by `escriptorium_gitref` in `inventory/group_vars/htr/vars.yml`
(`python_app_version` follows it). To upgrade:

1. Set `escriptorium_gitref` to the new eScriptorium release tag.
2. Check `python_version` and `nodejs_version` in the same file against the new
   version's requirements. `python_version` should also match the version htr2hpc
   is developed and tested with.
3. Check the "Customize eScriptorium" tasks in `roles/escriptorium_setup/tasks/main.yml`.
   They edit eScriptorium's source with regular expressions (the training task
   renames and import in `apps/core/tasks.py`, the model accuracy fields in
   `apps/api/serializers.py`, the nullable user email, and the legacy UI field on the
   profile form). `ansible.builtin.replace` does not fail when its pattern no longer
   matches, so look at each file in the new version, or check the result on a
   deployed server, to make sure every change still applies.
4. Check the `MIDDLEWARE` override in
   `roles/django/templates/escriptorium_settings.py.j2` against the new version's
   settings; it replaces the whole list, so new upstream middleware won't be picked up
   automatically.
5. Remove any temporary patches that the new version includes upstream. For example,
   the ESC-2026 security patch was removed when upgrading to v1.0.1.
6. Deploy to staging first (see [Deploying](#deploying)), then production.

On the htr2hpc side, the tested eScriptorium version, the `base.html` template copy
and the dependency versions also need updating; see
[Upgrading eScriptorium](https://github.com/Princeton-CDH/htr2hpc/blob/develop/DEVELOPERNOTES.md#upgrading-escriptorium)
in the htr2hpc developer notes.

## Wagtail content management

CDH's instance uses htr2hpc's optional Wagtail content management features.
The `python_extra_packages` setting in `inventory/group_vars/htr/vars.yml`
installs htr2hpc with the `all` optional dependency group (`htr2hpc[all]`),
which includes Wagtail, so no extra step is needed to install it.

## First deploy of a new instance

After deploying a new instance for the first time, load the content fixture to
pre-populate the Wagtail admin with the default page snippets (the homepage
heading and the profile page HPC instructions):

```sh
manage.py loaddata cdh_snippets
```

For other initial setup after a new deployment, see
[Configure Site domain](https://github.com/Princeton-CDH/htr2hpc/blob/main/README.md#configure-site-domain)
in the htr2hpc README.
