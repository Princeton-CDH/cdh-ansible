# Restart web server

`playbooks/restart_web_server.yml` restarts the web server (nginx + Phusion Passenger) for a CDH application. Use it during an incident, for example when a host is under heavy load, instead of restarting services by hand.

You must pass an application host group with `-e host_group=`. The broad `all`, `prod` and `staging` groups are refused, so you cannot restart every application at once by mistake.

```sh
uv run ansible-playbook playbooks/restart_web_server.yml -e host_group=shxco_staging
uv run ansible-playbook playbooks/restart_web_server.yml -e host_group=geniza_production
```

For each host, one at a time, the playbook:

1. Records the load average, memory use and `passenger-status` output, so you have a snapshot of what the host looked like before the restart.
2. Runs `nginx -t` and stops if the configuration is invalid. This avoids taking a host down with a restart that cannot come back up.
3. Restarts the web server (see restart modes below).
4. Requests the application on the host itself (`http://127.0.0.1/` with the application's server name as the `Host` header) and waits up to two minutes for a response that is not a server error before moving to the next host.

Because hosts are restarted one at a time and the playbook stops at the first failure, the other node behind the load balancer keeps serving traffic.

When the host group includes production hosts, the playbook asks for confirmation before restarting. Pass `-e confirm_restart=true` to skip the prompt.

## Restart modes

- `restart_mode=nginx` (the default) restarts the nginx service. This also restarts Passenger and every application process on the host.
- `restart_mode=passenger` restarts only the Passenger application processes with `passenger-config restart-app`, and nginx stays up. Try this first when the application processes are the problem and nginx itself is healthy.

```sh
uv run ansible-playbook playbooks/restart_web_server.yml -e host_group=prosody_production -e restart_mode=passenger
```

## Other options

- Restart a single host: add `--limit <hostname>`, e.g. `--limit cdh-geniza1.princeton.edu`.
- Restart more than one host at a time: `-e restart_serial=2`. Only do this if an outage is acceptable.
- Check a different URL after restarting: `-e health_check_path=/accounts/login/`.
- Skip the diagnostics: `--skip-tags diagnostics`.
- Skip the HTTP check: `--skip-tags health_check`.
- See what would run without changing anything: `--check`.
