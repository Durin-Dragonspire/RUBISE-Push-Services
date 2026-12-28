# RUBISE push services

When a phone can't reach Home Assistant, [RUBISE Home Alarm](https://rubise.eu/)
sends its alerts through a push service. This repository helps you run that
service yourself, so your alerts don't depend on RUBISE's.

There are two independent setups. Each has its own folder and full guide, and
nothing in one needs the other, so you can copy only the folder you want.

- [**Your own Firebase project**](firebase/README.md)
- [**UnifiedPush with ntfy**](unifiedpush/README.md), on the public ntfy.sh
  server or on your own

## Which one to choose

| | Your own Firebase project | UnifiedPush with ntfy |
|---|---|---|
| Who carries the alerts | Google | ntfy.sh, or your own server |
| What you run | Nothing | Nothing with ntfy.sh; a small server for your own |
| Extra app on the phone | None | ntfy |
| Battery | No extra use | A little more: ntfy keeps its own connection open |
| Cost | Free | Free with ntfy.sh; your server and domain otherwise |
| Other homes on the same phone | Can't use RUBISE cloud at the same time | Not affected |
| Phones | Android | Android |

Firebase is the simpler choice if you only want to leave RUBISE's service out.
Choose UnifiedPush if you don't want Google to carry your alerts either.

**Each phone chooses its own service**, so one home can use both. You can go
back to RUBISE cloud, or to no push service at all, at any time.

Whichever you choose, Home Assistant encrypts each alert for one phone before
sending it. The service in between sees when an alert is sent, its size and
which phone it's for, but **not what it says**.

## What you need

- RUBISE Home Alarm in Home Assistant, with administrator access
- the RUBISE app on an Android phone, already connected to your home
- a Home Assistant that can reach the internet

## About this repository

These are setup files for RUBISE Home Alarm, under the [MIT license](LICENSE).
Copy and change them as you like. RUBISE Home Alarm and its app have their own
licenses.

Google, Firebase, ntfy, UnifiedPush, Caddy and Cloudflare are not affiliated
with RUBISE and don't endorse it.

RUBISE is not a certified alarm system. Read its
[safety notice](https://rubise.eu/) and don't rely on push notifications alone.
