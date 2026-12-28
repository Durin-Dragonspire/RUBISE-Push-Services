# UnifiedPush troubleshooting

## In the RUBISE app

**UnifiedPush isn't in the list.** Turn on **Allow UnifiedPush** in Home
Assistant, under **RUBISE > System > Security & Recovery > Push services**. Then
leave the page in the app and open it again.

**Install a UnifiedPush app.** RUBISE found none. Install ntfy, open it once, and
check that **Enable UnifiedPush** is on in its settings.

**Changing… for a long time, or Chosen, but not working yet.** Home Assistant's
message didn't come back from the phone. Open ntfy and choose **FIX NOW** if it
asks about battery optimization. With your own server, check the address and the
login under **Manage users**. Then tap **UnifiedPush** again in RUBISE to retry.

**Home Assistant couldn't reach this phone through the chosen service.** Run
`check.sh` from Home Assistant's network. If your router can't open your own
public name from inside your home, add the name to your local DNS with the
server's local address.

**It worked and then stopped.** Check that ntfy is still allowed to run in the
background: some phone makers reset this after an update. Also check that the
**eu.rubise.homealarm** topic is still listed in ntfy. If it's gone, choose
**Local only** in RUBISE, then **UnifiedPush** again.

## `check.sh`

| It says | What to do |
|---|---|
| The name isn't known | Add or fix the DNS record. New records can take a few minutes. |
| The server doesn't answer | Check `docker compose ps`, the port forwarding or the tunnel. |
| The server ended the connection | Caddy may still be waiting for its certificate: see `docker compose logs caddy`. |
| The certificate isn't trusted | Use a public certificate. RUBISE never accepts self-signed ones. |
| Something else answered | Your proxy or tunnel points to another service. |
| Anyone must be allowed to write | Put back the `auth-access` line in `ntfy/server.yml`, then restart ntfy. |

## Caddy gets no certificate

`docker compose logs caddy` gives the reason. Usually port 80 or 443 isn't
forwarded to this computer, another program already uses it, or the name points to
an old address. Some providers block these ports or share one public address
between customers. Use Cloudflare Tunnel then.

## Update

Read the [ntfy release notes](https://docs.ntfy.sh/releases/), change the version
in `compose.yaml`, then run:

```bash
docker compose pull
docker compose up -d
```

Caddy and cloudflared have their versions in their own files. Run `check.sh`
afterwards.

## Back up

Keep a copy of your `.env` and of any file you changed. The server's data holds
only the `phones` login and messages from the last 12 hours, so there is little
else to save: after a loss, create the login again with the same password. The
phones keep working.

## Change the password

```bash
docker compose exec ntfy ntfy user change-pass phones
```

Then change it in ntfy on each phone, under **Manage users**.

## Move to another server

This includes moving from ntfy.sh to your own. On each phone, choose **Local only**
in RUBISE, change the **Default server** and login in ntfy, then choose
**UnifiedPush** again.

## Stop using it

1. On each phone, choose another push service, or **Local only**. You can then
   uninstall ntfy if nothing else uses it.
2. Stop the server with `docker compose down`. To delete its data as well, use
   `docker compose down --volumes`.
