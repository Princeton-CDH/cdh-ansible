# Passenger

This role installs and configures Nginx with Phusion Passenger, specifically optimized for serving Python WSGI applications (such as Django). It handles the setup of the Phusion Passenger apt repository, GPG key management (including the 2025 key rotation), and virtual host configuration.

## Requirements

* **OS**: Ubuntu 22.04 (jammy) or 24.04 (noble). The role fails early on other releases, because the Phusion repository only publishes module builds compiled against a supported release's nginx.
* **Root Access**: The role requires `become: true` for installation tasks.
* Package installation is tagged `setup` and `never`, so it only runs when the playbook is invoked with `--tags=all,setup`.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

### Application Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `passenger_server_name` | `www.example.com` | The domain name for the Nginx server block. |
| `passenger_app_name` | `app` | Application name used to derive the default application root and Nginx site filename. |
| `passenger_app_root` | `/var/www/{{ passenger_app_name }}` | The root directory of the application. |
| `passenger_startup_file` | `wsgi.py` | The entry point file for the WSGI application. |
| `passenger_python` | `{{ passenger_app_root }}/.venv/bin/python` | Path to the Python interpreter. Defaults to uv's project-local virtual environment; override it if your interpreter lives elsewhere. |
| `passenger_site_config_name` | `{{ passenger_app_name }}` | Filename for the Nginx site configuration in `sites-available`. |
| `passenger_enabled` | `on` | Toggles Passenger support for the location. |
| `deploy_env_vars` | *undefined* | A dictionary of environment variables to pass to the application (e.g., `SECRET_KEY`). |

If your playbook previously set only `app_name`, set `passenger_app_name: "{{ app_name }}"` to keep the same Nginx site filename. The Passenger role no longer uses `app_name` directly.

### Nginx Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `passenger_listen_port` | `'80'` | Port Nginx should listen on. |
| `nginx_max_body_size` | `50M` | Maximum allowed size of the client request body. |
| `nginx_worker_processes` | `ansible_facts['processor_vcpus']` or `ansible_facts['processor_count']` | Number of worker processes (defaults to auto-detect). |
| `nginx_worker_connections` | `768` | Maximum number of simultaneous connections per worker. |
| `nginx_keepalive_timeout` | `65` | Timeout for keep-alive connections. |
| `nginx_remove_default_vhost`| `true` | Whether to remove the default 'Welcome to Nginx' site. |
| `nginx_access_log_format` | `custom` | Access log format: `custom` for plain text or `json` for structured logs. |
| `nginx_user` | `{{ __nginx_user }}` | System user Nginx runs as (detected via OS vars). |

### Static Files & Media

| Variable | Default | Description |
|----------|---------|-------------|
| `passenger_static_path` | `{{ passenger_app_root }}/static/` | Path to serve static files from `/static/`. |
| `media_root` | `/var/www/media/` | Path to serve user-uploaded media from `/media/`. |
| `font_path` | `/var/www/fonts/` | Path to serve fonts from `/static/fonts/`. |
| `font_require_referrer` | `[]` | List of valid referrers for font access (hotlink protection). |

The optional `derrida_wayback_proxy.conf.j2` template looks for `/pywb_static/` assets in `passenger_static_path` first, then in `{{ passenger_app_root }}/.venv/lib/python{{ python_version }}/site-packages/pywb/static/`.

### Templates & customization

| Variable | Default | Description |
|----------|---------|-------------|
| `passenger_nginx_site_template` | `passenger.conf.j2` | The Jinja2 template used for the site config. |
| `passenger_extra_config` | `''` | Raw Nginx config string appended to the server block. |
| `passenger_apt_release` | host's Ubuntu release | Suite requested from the Phusion apt repository (`jammy`, `noble`). |

## Dependencies

None beyond a supported Ubuntu release. Known-good package versions are kept in `vars/jammy.yml` and `vars/noble.yml`, and the correct file is loaded from the host's release automatically.

## Features

### Repository & Key Management

The role automatically handles the Phusion Passenger GPG keys:

* Installs the **Legacy Key** (SHA1) for backward compatibility.
* Installs the **2025 Future-Proof Key** (SHA256) for newer repositories.
* Converts keys to the modern GPG keyring format (`/usr/local/share/keyrings`) and installs them into `/etc/apt/trusted.gpg.d/`.

### Package versions

Known-good versions are recorded per Ubuntu release in `vars/jammy.yml` and `vars/noble.yml`. Passenger 6.1.6 is used on both because its Nginx module depends on plain `nginx-common`, so it installs against whichever revision of Nginx the archive currently offers.

That matters because Phusion publishes several module builds per Passenger release, and newer ones depend on one *exact* Nginx revision. For example on noble, `6.2.0-1~noble1` requires `nginx-common 1.24.0-2ubuntu7.15` while `6.2.0-1~noble1build1` requires `7.16`. Installing "the newest" therefore fails with `you have held broken packages` on any host whose archive or mirror has not published that exact Nginx revision.

Before installing, the role checks what apt can actually install and:

* uses the recorded Passenger version when it is available (the normal case);
* falls back to the newest build that is installable against the available Nginx, printing a message asking that `vars/<release>.yml` be updated;
* pins Nginx only when the chosen module requires an exact revision, or when the recorded revision is still available; otherwise Nginx tracks the archive so it keeps receiving security updates.

Two apt behaviors worth knowing before changing this code:

* Installation runs through `apt-get`, not the `apt` module. The module constructs its own apt policy without apt's defaults, so requesting any version other than the repository's newest fails with `no available installation candidate`. Since versions here are pinned deliberately, the module is unusable.
* The Phusion pin in `/etc/apt/preferences.d/phusion-passenger` uses priority 999, not 1001, and an unquoted origin. At 1001 it ties with apt's own version pin and the newest package wins; quoted origins never match at all.

### Monitoring

* Enables the `stub_status` module at `/nginx_status`.
* Access is restricted to `127.0.0.1` (localhost) only, suitable for agents like Datadog.

## Example Playbook

This example assumes a virtual environment already exists at `/opt/django/my_app/.venv`.

```yaml
- hosts: webservers
  become: true
  roles:
    - role: passenger
      vars:
        passenger_app_name: "my_django_app"
        passenger_server_name: "app.example.com"
        passenger_app_root: "/opt/django/my_app"
        passenger_startup_file: "wsgi.py"
        deploy_env_vars:
            DATABASE_URL: "postgres://user:pass@localhost/db"
            SECRET_KEY: "supersecret"
```
