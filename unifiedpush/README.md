# UnifiedPush with ntfy

UnifiedPush lets another app on the phone receive alerts for RUBISE, so Google
doesn't carry them. This guide uses [ntfy](https://ntfy.sh/), which is free and
open source.

There are two ways to use it:

- [**The public ntfy.sh server**](#use-ntfysh): nothing to run, ready in five
  minutes.
- [**Your own ntfy server**](#run-your-own-server): your alerts pass through
  nobody else's server. You need a computer that is always on and a domain name.

You can start with ntfy.sh and move to your own server later.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/overview-dark.png">
  <img src="images/overview-light.png" alt="With your own server, Home Assistant sends the encrypted alert over https to Caddy or a Cloudflare Tunnel, which passes it to the ntfy server. The ntfy app on the phone receives it and hands it to RUBISE.">
</picture>

## Before you start

You need administrator access to RUBISE in Home Assistant, and the RUBISE app on
an Android phone that is already connected to your home.

- **It works on Android only.**
- **ntfy must stay running on the phone.** It keeps one connection open, which
  uses a little battery.
- **The server's address must start with `https://`** and have a publicly trusted
  certificate, not a self-signed one. ntfy.sh has this, and the setup below gets
  one for you.
- **The app matters.** ntfy and NextPush work. Apps that only accept Web Push
  messages, such as Sunup, don't.

In Home Assistant, open **RUBISE > System > Security & Recovery > Push services**
and check that **Allow UnifiedPush** is on.

## Use ntfy.sh

1. Install ntfy on the phone, from
   [Google Play](https://play.google.com/store/apps/details?id=io.heckel.ntfy) or
   [F-Droid](https://f-droid.org/packages/io.heckel.ntfy/).
2. Do [Set up the phone](#set-up-the-phone) below, skipping its server step.

You don't need an ntfy account or a subscription in the app. The server sees
when an alert is sent and its size, but can't read it. Free use
is limited to **250 messages a day**, which is plenty for alarms. With many phones
and frequent sensor alerts, run your own server.

## Run your own server

### What you need

- A computer that is always on, with [Docker](https://docs.docker.com/engine/install/)
  and its `docker compose` command. It can be the one that runs Home Assistant,
  if Docker is available there.
- A domain name you can change, for example from Cloudflare or DuckDNS.
- One way for phones to reach the server from the internet:

| | Choose it if |
|---|---|
| **Caddy** | You can open ports 80 and 443 on your router |
| **Cloudflare Tunnel** | You can't or don't want to open ports, and your domain is on Cloudflare |
| **Your own proxy** | You already run Nginx Proxy Manager, Traefik or similar |

If your internet provider doesn't give you a public address of your own, use
Cloudflare Tunnel.

### 1. Copy the files

Copy this `unifiedpush` folder to the computer. Nothing outside it is needed. In
the folder, make your settings file:

```bash
cp .env.example .env
```

Open `.env` and set `NTFY_DOMAIN` to the name you want for the server, such as
`ntfy.example.com`, without `https://`.

### 2. Publish it

**With Caddy.** Point the name to your home's public address in your domain's DNS
settings, and forward ports 80 and 443 on your router to this computer. Caddy
then gets and renews the certificate by itself. The `.env` file already selects
it.

**With Cloudflare Tunnel.** In the Cloudflare dashboard, open **Zero Trust**, find
**Tunnels** and create a tunnel of the **Cloudflared** type. Copy its token, the
long text after `--token` in the command it shows. Add a public hostname to the
tunnel: your name, with the service `http://ntfy:80`. Don't put an Access login
page in front of it, because neither ntfy nor Home Assistant can sign in to one.
In `.env`, put `#` before the Caddy line, remove it from the Cloudflare line, and
set `TUNNEL_TOKEN`.

**With your own proxy.** In `.env`, leave only `COMPOSE_FILE=compose.yaml`. ntfy
then listens on port 2586 of this computer. If your proxy runs elsewhere, also
set `NTFY_LISTEN` as the file explains. Send the name to that port over `http`,
with WebSocket support on, a request timeout of a few minutes and no login page.
The proxy provides the `https` certificate.

### 3. Start it

```bash
docker compose up -d
```

### 4. Create the login for your phones

```bash
docker compose exec ntfy ntfy user add phones
docker compose exec ntfy ntfy access phones 'up*' rw
```

The first command asks you for a password. The server is private: only this login
can read messages, and only on addresses that start with `up`, which is what
UnifiedPush uses. Home Assistant needs no login. It may send to those addresses
but can't read from them.

### 5. Check it

On the Home Assistant computer or another one in the same network, run:

```bash
bash check.sh https://ntfy.example.com
```

Every line should say `OK`. It checks the certificate, a full-size alert, and that
strangers can't read messages. Fix anything it reports before you continue.

Then open `https://ntfy.example.com/v1/health` in the phone's browser **with Wi-Fi
off**. It should show `"healthy":true`. This proves that the phone can reach the
server away from home.

## Set up the phone

The order matters. ntfy must be ready before you choose it in RUBISE.

<img src="images/set-up-ntfy.png" alt="Four steps in ntfy: FIX NOW, Allow, set the default server, add the user.">

1. Open ntfy. If it says **Battery optimization should be off**, choose
   **FIX NOW**, then **Allow**. Without this, Android can stop ntfy from
   connecting and no alert gets through.
2. *Your own server only:* in ntfy, open **Settings** from the menu.
   - Under **Default server**, enter `https://ntfy.example.com` and save.
   - Under **Manage users**, choose **Add new user**. Enter the same address, the
     user `phones` and the password you chose.
3. In the RUBISE app, open **Settings > Advanced > Delivery readiness > Push
   service** and choose **UnifiedPush**. If you have several such apps, pick ntfy.
4. Wait until it says **In use.** Home Assistant has then sent this phone a real
   message through ntfy and the phone has answered.

<img src="images/choose-on-phone.png" alt="Five steps in the RUBISE app: Settings, Advanced; Delivery readiness; Push service; UnifiedPush; wait for In use.">

ntfy now lists a topic marked **eu.rubise.homealarm (UnifiedPush)**. Leave it
there: removing it stops the alerts. It never shows the alerts itself; RUBISE
does.

Repeat this on each phone. They can share the `phones` login.

## Test an alarm

**Send test** under **Phone readiness** doesn't use the push service, so test with
an alert that does:

1. Turn Wi-Fi off on the phone, so it can't reach Home Assistant directly. If your
   Home Assistant is also reachable from outside, closing the app is the closest
   you can get.
2. Close the RUBISE app. Leave ntfy alone.
3. Arm the alarm in Home Assistant and set it off. This also sounds your sirens
   and alerts everyone else, so tell them first.
4. The alert should arrive within about 15 seconds.
5. Turn Wi-Fi on again.

If your ntfy server is at home, a power or internet outage there stops alerts
to phones that are away. The same outage stops Home Assistant, whichever push
service you use.

## Later

[Troubleshooting](troubleshooting.md) also covers updates, backups, moving to
another server and stopping.

## What was tested

On 28 December 2026: this folder unchanged, with ntfy server 2.39.0 behind Caddy
2.11.9, Home Assistant 2026.12, and ntfy 1.26.0 from Google Play's build on an
Android 14 emulator. Alarms arrived with RUBISE closed and Home Assistant
unreachable, also after a server restart. Caddy used a test certificate that the
test phone and Home Assistant were told to trust.

Not tested with a real alert: **ntfy.sh**, which couldn't be reached from the test
network that day, and **Cloudflare Tunnel**, where only the settings file was
checked.
