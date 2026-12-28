# RUBISE Push Services

Run the push service that carries your [RUBISE Home Alarm](https://rubise.eu/)
alerts yourself, with your own Firebase project or with ntfy.

When something happens at home, Home Assistant sends the alert straight to your
phone. If the phone can't reach Home Assistant, for example because you're out
and have no remote access, or because the app is closed, the alert has to travel
through a **push service**. RUBISE has its own, called RUBISE cloud, and it works
without any setup. This repository is for homes that would rather not depend on
it.

<p align="center"><img src="images/alarm-on-phone.png" width="420" alt="An Android notification from RUBISE: Alarm Triggered, Front door, Away."></p>

- [How it works](#how-it-works)
- [Which one to choose](#which-one-to-choose)
- [What you need](#what-you-need)
- [Set up your own Firebase project](#set-up-your-own-firebase-project)
- [Set up UnifiedPush with ntfy](#set-up-unifiedpush-with-ntfy)
- [Know that it works](#know-that-it-works)
- [Privacy and security](#privacy-and-security)
- [Limits](#limits)
- [Questions](#questions)
- [What is in this repository](#what-is-in-this-repository)
- [Help, license and safety](#help-license-and-safety)

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/how-it-works-dark.png">
  <img src="images/how-it-works-light.png" alt="Three ways from Home Assistant to the phone. RUBISE cloud goes through the RUBISE gateway and Google Firebase. Your own Firebase project goes through Google Firebase with no RUBISE service. ntfy goes through ntfy.sh or your own server with no Google.">
</picture>

1. RUBISE, inside your Home Assistant, encrypts the alert for one phone.
2. It hands the encrypted alert to the push service that phone chose.
3. The service wakes the phone, and the RUBISE app decrypts and shows the alert.

The push service is only the carrier. It never holds the key to read an alert, and
it can't arm, disarm or change anything in your home.

**Each phone chooses its own service**, so one home can use several at once, and
you can change your mind at any time. Alerts that reach the phone directly don't
use the push service at all.

## Which one to choose

| | RUBISE cloud | Your own Firebase project | UnifiedPush with ntfy |
|---|---|---|---|
| Who carries the alerts | RUBISE, then Google | Google | ntfy.sh, or your own server |
| What you set up | Nothing | A free Google project, once | The ntfy app; a small server if you want your own |
| What you keep running | Nothing | Nothing | Nothing with ntfy.sh; otherwise your server |
| Extra app on the phone | None | None | ntfy |
| Battery | No extra use | No extra use | A little more, because ntfy keeps a connection open |
| Cost | Not covered here | Free | Free with ntfy.sh; otherwise your server and domain |
| Setup time | None | About 15 minutes | About 5 minutes with ntfy.sh, up to an hour for a server |

**Your own Firebase project** is the simpler choice if you only want to leave
RUBISE's service out. **UnifiedPush** is for you if you don't want Google to carry
your alerts either.

The two setups in this repository are independent. Neither needs the other, and
you can copy only the folder you want.

## What you need

- RUBISE Home Alarm in Home Assistant, and an administrator account there
- the RUBISE app on an Android phone, already connected to your home
- a Home Assistant that can reach the internet

For Firebase you also need a Google account, and Google Play services on the
phone. For your own ntfy server you need a computer that is always on, with
Docker, and a domain name.

## Set up your own Firebase project

**[Full Firebase guide](firebase/README.md)** · [Troubleshooting](firebase/troubleshooting.md)

There is no server and no code to deploy. You create the project and give Home
Assistant two files from it. This is the whole path; the guide has every click.

**1. Create the project.** A script in Google Cloud Shell does it for you, in your
browser. It shows what it will create and asks first. You can also do it by hand.

```bash
git clone https://github.com/Durin-Dragonspire/RUBISE-Push-Services
cd RUBISE-Push-Services/firebase
bash setup.sh
```

**2. Give Home Assistant the two files.** Open **RUBISE > System > Security &
Recovery > Push services**, choose both, then **Use this project**. Home Assistant
checks the key with Google before it saves it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="firebase/images/panel-files-dark.png">
  <img src="firebase/images/panel-files-light.png" width="760" alt="The Push services card in RUBISE with both files chosen, the Use this project button, the Allow UnifiedPush switch, and the service each phone uses.">
</picture>

**3. Choose it on each phone.**

<img src="firebase/images/choose-on-phone.png" alt="Five steps in the RUBISE app: Settings, Advanced; Delivery readiness; Push service; This home's Firebase project; Restart.">

## Set up UnifiedPush with ntfy

**[Full UnifiedPush guide](unifiedpush/README.md)** · [Troubleshooting](unifiedpush/troubleshooting.md)

[UnifiedPush](https://unifiedpush.org/) lets another app on the phone receive
alerts for RUBISE. Here that app is [ntfy](https://ntfy.sh/), which is free and
open source.

**1. Choose a server.** Use the public ntfy.sh server and skip to step 2, or run
your own with the files in this repository. They start ntfy with private settings,
behind Caddy, a Cloudflare Tunnel or a proxy you already have:

```bash
cd unifiedpush
cp .env.example .env        # then set your domain name in .env
docker compose up -d
```

**2. Prepare ntfy on the phone.** Allow it to run in the background *before* you
go on. The last two steps are only for your own server.

<img src="unifiedpush/images/set-up-ntfy.png" alt="Four steps in ntfy: FIX NOW, Allow, set the default server, add the user.">

**3. Choose UnifiedPush in RUBISE.**

<img src="unifiedpush/images/choose-on-phone.png" alt="Five steps in the RUBISE app: Settings, Advanced; Delivery readiness; Push service; UnifiedPush; wait for In use.">

## Know that it works

The **Push service** page in the app says **In use.** only after Home Assistant has
sent that phone a real message through the service and the phone has answered. If
it says anything else, it isn't working yet.

Then try a real alarm once: turn Wi-Fi off on the phone, close RUBISE, and set the
alarm off from Home Assistant. It should arrive within about 15 seconds. Tell
everyone at home first, because the sirens will sound.

**Send test** in the app is a different check. It doesn't use the push service.

## Privacy and security

| Who | What they can see |
|---|---|
| The push service (Google, ntfy.sh or your server) | That an alert was sent, when, its size, and an address for the phone. **Not what it says.** |
| RUBISE | Nothing, with either setup in this repository |
| Your Home Assistant and that phone | The alert itself |

- **The Firebase key** can send notifications as your project. The setup here
  creates an account that can do only that. Home Assistant keeps the key, never
  shows it again and leaves it out of RUBISE backups.
- **The ntfy server** is private: strangers can't read messages or create accounts.
  Anyone who knows a phone's long random address could send to it, and RUBISE
  ignores whatever your Home Assistant didn't encrypt.
- **Never publish** the two Firebase files, your `.env` or a tunnel token, not even
  in a private copy of this repository. The `.gitignore` helps, but check yourself.

See [SECURITY.md](SECURITY.md) to report a problem privately.

## Limits

- **Both setups work on Android only.**
- **One Firebase project per phone.** If the app is connected to several homes,
  the others can't use RUBISE cloud while one uses its own project. The app warns
  you first. UnifiedPush doesn't have this limit.
- **ntfy.sh limits free use** to 250 messages a day.
- **The ntfy server needs a trusted certificate.** Self-signed ones don't work. The
  setups here get a trusted one for you.
- **Not every UnifiedPush app works.** ntfy and NextPush do. Apps that only accept
  Web Push messages, such as Sunup, don't.
- **No push service is certain.** A phone without internet gets nothing until it's
  back, and some phone makers stop apps in the background.

## Questions

**Do I need any of this?** No. RUBISE cloud works without setup, and RUBISE also
works with no push service, as long as the phone can reach Home Assistant.

**Can one phone use Firebase and another ntfy?** Yes. Set up both, then choose on
each phone.

**Does Google charge for this?** No. Firebase Cloud Messaging is free and the
project needs no payment card.

**Do I have to open ports at home?** Not for Firebase, ntfy.sh or a Cloudflare
Tunnel. Caddy needs ports 80 and 443.

**Can the ntfy server run on the Home Assistant computer?** Yes, if you can use
Docker there. A power or internet outage at home stops both, wherever ntfy runs.

**How do I go back?** On the phone, open the **Push service** page and choose
**RUBISE cloud** or **Local only**. The troubleshooting pages explain how to remove
the rest.

**Can I use something other than Caddy or Cloudflare?** Yes. `compose.yaml` alone
starts only ntfy, for any proxy you like.

## What is in this repository

| File | What it does |
|---|---|
| [`firebase/README.md`](firebase/README.md) | Step-by-step guide |
| [`firebase/troubleshooting.md`](firebase/troubleshooting.md) | Problems, replacing the key, moving, stopping |
| [`firebase/setup.sh`](firebase/setup.sh) | Optional. Creates the project. It asks first and never deletes anything |
| [`firebase/check.py`](firebase/check.py) | Optional. Checks the two files on your computer, without showing the key |
| [`unifiedpush/README.md`](unifiedpush/README.md) | Step-by-step guide |
| [`unifiedpush/troubleshooting.md`](unifiedpush/troubleshooting.md) | Problems, updates, backups, moving, stopping |
| [`unifiedpush/compose.yaml`](unifiedpush/compose.yaml) | The ntfy server |
| [`unifiedpush/compose.caddy.yaml`](unifiedpush/compose.caddy.yaml), [`Caddyfile`](unifiedpush/Caddyfile) | Publishes it with an automatic certificate |
| [`unifiedpush/compose.cloudflare.yaml`](unifiedpush/compose.cloudflare.yaml) | Publishes it through a Cloudflare Tunnel |
| [`unifiedpush/ntfy/server.yml`](unifiedpush/ntfy/server.yml) | Private server settings, each one explained |
| [`unifiedpush/.env.example`](unifiedpush/.env.example) | Your settings, to copy to `.env` |
| [`unifiedpush/check.sh`](unifiedpush/check.sh) | Checks that a server can carry RUBISE alerts |

Each guide ends with what was tested, and what wasn't. The names, projects and
addresses in the pictures are invented.

## Help, license and safety

For a problem with these files, open an issue here. Remove addresses, project
names and keys from anything you post.

These setup files are under the [MIT license](LICENSE): copy and change them as you
like. RUBISE Home Alarm and its app have their own licenses. Google, Firebase,
ntfy, UnifiedPush, Caddy and Cloudflare are not affiliated with RUBISE and don't
endorse it.

RUBISE is not a certified alarm system or a monitoring service. In an emergency,
contact your local emergency services, and don't rely on push notifications alone.
