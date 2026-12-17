# solr_collection

This role manages the creation and configuration of Solr collections and configsets within a SolrCloud environment. It handles the synchronization of local configuration files to remote Solr servers and their subsequent upload to ZooKeeper.

## Features

- **Configset Management**: Uses `rsync` with checksum verification to idempotently sync Solr configurations.

- **ZooKeeper Integration**: Automatically uploads/updates configsets to ZooKeeper using the Solr CLI.

- **Collection Lifecycle**: Idempotently creates collections and manages replication factors/shards.

- **Cross-Server Delegation**: Designed to run from an application server while delegating infrastructure tasks to a Solr/Zookeeper node.

## Role Variables

| **Variable**                     | **Default** | **Description**                                                                  |
| -------------------------------- | ----------- | -------------------------------------------------------------------------------- |
| `solr_collection`                | *Required*  | The name of the collection to manage.                                            |
| `solr_configset`                 | *Required*  | The name of the configset in ZooKeeper.                                          |
| `solr_url`                       | *Required*  | Base Solr URL, including the trailing `/solr/`.                                  |
| `solr_server`                    | *Required*¹ | The Solr node that configset tasks are delegated to.                             |
| `zk_host`                        | *Required*¹ | ZooKeeper connection string used by `solr zk upconfig`.                          |
| `solr_collection_configset_sync` | `true`      | Sync and upload the configset. Set `false` to use a configset managed elsewhere. |
| `num_shards`                     | `1`         | Number of shards for the collection.                                             |
| `replication_factor`             | `3`         | Number of replicas per shard.                                                    |
| `deploy_user`                    | `conan`     | The user who owns the config files and performs the sync.                        |

¹ Only required when `solr_collection_configset_sync` is `true`.

See `meta/argument_specs.yml` for the full list, including sync timeouts.

## Workflow Diagram

The role follows this logic to ensure idempotency:

1. **Sync**: Rsyncs the release's `solr_conf` to the `solr_server`.

2. **Detect**: Checks if any files actually changed (using checksums).

3. **Upload**: Updates ZooKeeper only if changes were detected or the configset is not in the Solr configsets `LIST` API.

4. **Create**: Issues a `CREATE` call only if the collection does not appear in the Solr collections `LIST` API.

Steps 1–3 are skipped when `solr_collection_configset_sync` is `false`.

## Sharing a configset

When a collection uses a configset owned by another application, disable
configset management so this deploy doesn't overwrite it. For example, madad
uses the configset deployed by geniza:

```yaml
# inventory/group_vars/madad/vars.yml
solr_collection: madad
solr_configset: geniza
solr_collection_configset_sync: false
```

The shared configset must already exist in ZooKeeper (deploy the owning
application first), or the `CREATE` call will fail.

## Dependencies

- **`setup`**: This role must run first to ensure the `deploy_user` and SSH `authorized_keys` exist on the `solr_server`.

## Example Playbook


```yaml
- hosts: app_servers
  roles:
    - role: solr_collection
      vars:
        solr_server: lib-solr-staging2.princeton.edu
        solr_collection: geniza_production
        solr_configset: geniza_conf
        num_shards: 2
```

## Troubleshooting

### Rsync Permission Denied

If the `rsync` task fails, ensure that:

1. The `setup` role has run against the `solr_server`.

2. The `conan` user on the `solr_server` has the corresponding private key to match the `authorized_keys` on the application server, or that SSH agent forwarding is active.

### ZooKeeper Failures

The role assumes Solr is installed at `/opt/solr`. If your installation path differs, override the path in the `zk upconfig` task.
