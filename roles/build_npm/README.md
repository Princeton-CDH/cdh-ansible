# Build NPM

An Ansible role that installs a specific version of **Node.js** (including `npm` and `npx`) from prebuilt binaries. This role is architecture-aware, supporting both `x86_64` and `arm64` (Apple Silicon/Graviton), and is optimized for use within the Princeton University Library (PUL) infrastructure.

## Features

- **Version Management**: Ensures the specific version defined in `desired_nodejs_version` is installed.

- **Architecture Detection**: Automatically selects the correct binary for `x64` or `arm64` systems.

- **PUL Mirror Integration**: Defaults to the internal Princeton mirror for faster, more reliable downloads.

- **Clean Symlinking**: Links binaries to `/usr/local/bin/` for global accessibility.

- **Resilient Downloads**: Built-in retries and timeouts to handle intermittent network issues.

## Role Variables

The following variables are defined in `defaults/main.yml`:

| **Variable**              | **Default**            | **Description**                                    |
| ------------------------- | ---------------------- | -------------------------------------------------- |
| `desired_nodejs_version`  | `"22.4.0"`             | The version of Node.js to install.                 |
| `nodejs_install_method`   | `"prebuilt"`           | Method of installation (`prebuilt` or `source`).   |
| `nodejs_release_base_url` | `https://pulmirror...` | Base URL for fetching Node.js distributions.       |
| `nodejs_prefix_root`      | `/usr/local`           | The base directory where Node.js will be unpacked. |
| `nodejs_download_retries` | `6`                    | Number of retries for the download task.           |
| `nodejs_download_timeout` | `600`                  | Timeout in seconds for the download.               |

## Dependencies

None.

## Example Playbook

YAML

```text
- hosts: servers
  roles:
    - role: build_npm
      vars:
        desired_nodejs_version: "20.11.0"
```

## Architecture & Development (Molecule)

This role supports multi-arch development. Molecule tests run natively on both **Apple Silicon** and **GitHub Actions (amd64)**; no platform setting is needed. If tests fail locally on Apple Silicon with `UNREACHABLE` errors, see "Testing with Molecule" in the [repository README](https://github.com/Princeton-CDH/cdh-ansible#testing-with-molecule).

## File Structure

- `tasks/main.yml`: Contains the logic for version normalization, binary downloading, and symlinking.

- `meta/main.yml`: Role metadata and platform support (Ubuntu Jammy).

- `molecule/`: Contains the Docker-based testing suite.

## License

MIT
