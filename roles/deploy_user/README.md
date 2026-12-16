# deploy_user

This role manages the creation and configuration of a dedicated deployment user (default: `conan`). It ensures the user is properly provisioned with the necessary group memberships, shell environment, and SSH configurations required for automated deployments.

## Features

- **User & Group Provisioning**: Creates a system user and matching group with a specific UID/GID for cross-node consistency.

- **Webserver Integration**: Automatically adds the deploy user to the `webapp_group` (e.g., `www-data`) to ensure write access to logs and shared assets.

- **Automated SSH Key Management**:

  - Distributes a master private key from the control machine (optional).

  - Idempotently generates a local SSH key pair if one does not exist.

  - Configures `authorized_keys` with the control machine's public key.

  - Keeps the stored `id_rsa.pub` in sync with the private key actually in use, so other hosts can authorize this host reliably.

- **Hardened SSH Access**: Extends the SSH login allow-list to include the deploy user, both in `/etc/ssh/sshd_config` and in any `/etc/ssh/sshd_config.d/*.conf` drop-in that defines one, and ensures `AuthorizedKeysFile` is correctly configured.

- **Developer Experience**:

  - Deploys a `.profile` that loads Bash login configuration from `~/.profile.d/`, so other roles can extend it without editing the managed profile.

  - Adds a `.bash_aliases` file for the `ansible_user` (e.g., `pulsys`) to allow quick `sudo su -` access to the deploy user.

## Variables

| **Variable**              | **Default** | **Description**                                                        |
| ------------------------- | ----------- | ---------------------------------------------------------------------- |
| `deploy_user`             | `conan`     | The name of the deployment user.                                       |
| `deploy_user_uid`         | *Required*  | The UID for the user (must match GID).                                 |
| `deploy_user_shell`       | `/bin/bash` | Default shell for the user.                                            |
| `webapp_group`            | `www-data`  | The webserver group on the target system.                              |

## Login Profile

The role creates `/home/{{ deploy_user }}/.profile.d/` with mode `0700`, owned by the deploy user and group. When Bash reads `.profile`, it exports `DJANGO_ENV` and any configured `deploy_env_vars`, then sources readable `.sh` files in `~/.profile.d/` in glob order. Use numeric prefixes such as `50-` when load order matters.

The `deploy_user` role no longer configures Python virtualenv activation directly. Run the [`python` role](../python/) after `deploy_user` to install `50-python-venv.sh` when `python_user` is the deploy user and `current_deploy` is defined. The fragment configures `uv` for the active release and defines an `activate` function that changes to that release and activates its `.venv`. Activation runs automatically only in interactive shells and only when the activation script is readable.

## SSH Configuration Details

This role ensures that the deployment user is ready for cross-server tasks (such as `rsync` delegation between an application server and a Solr server). It uses the `ansible.builtin.user` module to generate keys, ensuring that every managed node has a unique identity for "calling home" to other nodes in the cluster.

### Security Note

The role only extends an `AllowUsers` or `AllowGroups` directive that already exists; it never creates one, so it cannot lock anyone out of a host that has no allow-list. VMs built from 2025 onward keep the allow-list in a drop-in under `/etc/ssh/sshd_config.d/` rather than in the main config, and OpenSSH applies every `AllowUsers`/`AllowGroups` line across all of those files. If you have existing users that require SSH access, ensure they are accounted for, or they may be locked out.

## Example Playbook

```yaml
- hosts: all
  become: true
  roles:
    - role: deploy_user
      vars:
        deploy_user: conan
        deploy_user_uid: 1001
```

## Idempotency & Process Conflicts

If the role fails during user modification (`rc: 8`), it is likely because the `conan` user has active SSH or `rsync` processes. Ensure background processes are terminated before attempting to change the UID or primary group of an existing user.
