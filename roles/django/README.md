django
======

This role provides common tasks for configuring and running Django applications:

- install local settings
- run migrations
- run `collectstatic`
- configure the media directory
- compile translations (optional)
- install licensed fonts (optional)

Logic is strutured as individual task files for easier reuse.

Requirements
------------

This role assumes that the Django application has already been checked out and is ready for configuration.

The `runtime_env` variable is used as the application `DJANGO_ENV`.

Role Variables
--------------

All variables have default values, although many of them are placeholders to simplify testing and are expected to be customized.

main config
^^^^^^^^^^^

- `django_app`: Name of the django application; default `myapp`
- `django_app_path`: Full path to the django application on the remote host; default `/srv/www/{{ django_app }}`
- `django_user`: User that runs Django management commands; defaults to `{{ ansible_user }}`
- `django_venv_path`: Path to the Python virtual environment; defaults to `{{ django_app_path }}/.venv`; based on `uv` default naming convention. Override this for applications that use a different location.
- `django_compilemessages`: Run `compilemessages` ; defaults to `false`. Enable for applications with translations. GNU gettext must be installed; include the `setup` tag to install it through this role.
- `django_logging_path`: Log file path; defaults to `/srv/www/{{ django_app }}/logs/{{ django_app }}.log`
- `django_log_format`: Log format; defaults to `text`. Use `json` for structured logs.

django settings config
^^^^^^^^^^^^^^^^^^^^^^

- `django_local_settings_template`: Defaults to `local_settings.py.j2`; override to use a custom template
- `django_local_settings_dest`: Path for local settings on the application server; defaults to `{{ django_app_path }}/{{ django_app }}/local_settings.py`
- `django_secret_key`: secret key for local settings; default `changeme` is a placeholder only and should be overridden.
- `django_debug`: debug setting for local settings, default `false`
- `django_allowed_hosts`: List of allowed hosts; defaults to `localhost` and `{{ ansible_facts['hostname'] }}`
- `django_test_warning`: configuration for django show test warning; default `false`

database config
^^^^^^^^^^^^^^^

- `django_db_backend`: last portion of db backend for settings; default `postgresql`
- `django_db_name`: database name, default `{{ django_app }}`
- `django_db_user`: database user, default `{{ django_app }}`
- `django_db_host`: database server hostname, default `localhost`
- `django_db_password`: database password for user, placeholder value `changeme` should be overridden

email config
^^^^^^^^^^^^

- `django_email_password`: configuration for **EMAIL_HOST_PASSWORD** in django settings, default `changeme`
- `django_email_subject`: configuration for **EMAIL_SUBJECT_PREFIX** in django settings, default `[{{ django_app }}]`

CSP config
^^^^^^^^^^
Configuration for Content Security Policy reporting in Django settings.

- `django_csp_reportonly_uri`: endpoint for reporting (QA); default `http://example.com/`
- `django_csp_enforce_uri`: endpoint for enforcing; default `http://example.com/`

media config
^^^^^^^^^^^^

- `media_root`: Media directory; defaults to `/var/www/media/`
- `media_user`: Media directory owner; defaults to `www-data`
- `media_group`: Media directory group; defaults to `{{ media_user }}`

fonts config
^^^^^^^^^^^^

When `font_archive_file` is defined, the role extracts the vaulted tar archive on the remote server into `font_path`, which defaults to `/var/www/fonts/`.

Font archive files should be added to the file directory in this role and named
according to their corresponding application.

To update an existing font file:

- decrypt with ansible-vault: `ansible-vault decrypt roles/cdhweb_setup/files/cdhweb_fonts.vault`
- extract files to a temporary directory via `tar -xvf roles/cdhweb_setup/files/cdhweb_fonts.vault`
- add/remove files as needed
- update vault file from the directory with the font files
  via `tar -cvf [path]roles/cdhweb_setup/files/cdhweb_fonts.vault *`
  (Needs to be included without any folder or additional path.)
- re-encrypt with default vault key `ansible-vault encrypt --encrypt-vault-id default roles/cdhweb_setup/files/cdhweb_fonts.vault`

Dependencies
------------

Depends on the `setup` and `python` roles. The `python` role receives `django_app_path`, `django_user`, and `django_venv_path` as `python_app_path`, `python_user`, and `python_venv_path`, respectively. This keeps Python setup and Django management commands pointed at the same environment, including when inventory overrides the Django defaults.

Example Playbook
----------------

```yaml
- hosts: myapp
  vars:
    runtime_env: staging
  roles:
    - role: django
      django_user: conan
```
