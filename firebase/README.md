# Your own Firebase project

With this setup, Home Assistant sends alerts to your phone through a Firebase
project that belongs to you. No RUBISE service is involved.

There is no server to run and nothing to deploy: Home Assistant talks to
Firebase directly. You only create the project and give Home Assistant two
small files from it. It takes about 15 minutes.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/overview-dark.png">
  <img src="images/overview-light.png" alt="Your Firebase project gives two files to Home Assistant, and each phone then chooses the project.">
</picture>

## Before you start

You need a Google account, administrator access to RUBISE in Home Assistant, and
the RUBISE app on an Android phone that is already connected to your home. A
Google Play version of Android is required, because Firebase needs Google Play
services.

Good to know first:

- **It's free.** Firebase Cloud Messaging has no charge, and the project doesn't
  need a payment card.
- **Google still carries the alerts.** They are encrypted, so Google can't read
  them, but it sees when one is sent and to which phone.
- **A phone can use one Firebase project at a time.** If the RUBISE app on a
  phone is connected to several homes, the others can't use RUBISE cloud while
  this home uses its own project. The app warns you, and those homes switch to
  **Local only**. They can still use UnifiedPush.
- **It works on Android only.**

## 1. Create the project

Choose one way. Both give you the same two files:

- `google-services.json`, which tells the app which project to use
- a **service-account key**, which lets Home Assistant send through the project

### With the script

1. Open [Google Cloud Shell](https://shell.cloud.google.com/). It's a terminal
   in your browser with everything already installed.
2. Copy this repository and start the script:

   ```bash
   git clone https://github.com/Durin-Dragonspire/RUBISE-Push-Services
   cd RUBISE-Push-Services/firebase
   bash setup.sh
   ```

3. It shows what it will create and asks before doing anything. Answer `y`.
   A new project can take a few minutes, because Google prepares it in the
   background.
4. If it stops and asks you to accept the Firebase terms, do that in the Firebase
   console, then run the command it shows. Running it again is safe.
5. Download both files with the two `cloudshell download` commands it prints at
   the end.

Continue with [step 2](#2-give-the-files-to-home-assistant).

### By hand

1. In the [Firebase console](https://console.firebase.google.com/), create a
   project. Any name works. Turn **Google Analytics** off; RUBISE doesn't use it.
2. In the project, add an **Android** app. The package name must be exactly:

   ```text
   eu.rubise.homealarm
   ```

   The nickname is up to you, and you can leave the signing certificate empty.
3. Download `google-services.json`. Skip the remaining steps on that page: they
   are for app developers.
4. Open [Service accounts](https://console.cloud.google.com/iam-admin/serviceaccounts)
   in the Google Cloud console and select the same project at the top.
5. Create a service account named `rubise-sender`. Give it one role, **Firebase
   Cloud Messaging API Admin**, and finish.
6. Open the new account, go to **Keys**, and add a new key of type **JSON**. The
   key file downloads by itself.

Firebase also offers a ready-made key under **Project settings > Service
accounts**. It works, but it can manage your whole project. The account above can
only use Cloud Messaging, so less is at risk if the key is ever exposed.

### Check the files (optional)

`check.py` finds mix-ups, such as files from two different projects. It needs
Python 3, runs on your computer only and never shows the key:

```bash
python3 check.py rubise-sender-key.json google-services.json
```

The script in Cloud Shell already did this for you.

## 2. Give the files to Home Assistant

1. In Home Assistant, open **RUBISE > System > Security & Recovery > Push
   services**.

   <picture>
     <source media="(prefers-color-scheme: dark)" srcset="images/panel-place-dark.png">
     <img src="images/panel-place-light.png" alt="The RUBISE panel with the System tab open and Security and Recovery selected.">
   </picture>

2. Under **This home's Firebase project**, choose the service-account key and
   `google-services.json`.
3. Choose **Use this project**.

   <picture>
     <source media="(prefers-color-scheme: dark)" srcset="images/panel-files-dark.png">
     <img src="images/panel-files-light.png" alt="The Push services card with both files chosen and the Use this project button.">
   </picture>

Home Assistant asks Google whether the key works before saving it. If it says
**Google refused this key** and you created the key just now, wait about five
minutes and try again: new permissions take a while to start working.

Afterwards the card shows your project, and which service each phone uses:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/panel-ready-dark.png">
  <img src="images/panel-ready-light.png" alt="The Push services card showing the project my-home-alerts, the account it sends as, and three phones.">
</picture>

## 3. Choose it on each phone

Every phone chooses its own service, so repeat this on each one. The phone must
be connected to Home Assistant.

<img src="images/choose-on-phone.png" alt="Five steps in the RUBISE app: Settings, Advanced; Delivery readiness; Push service; This home's Firebase project; Restart.">

1. In the RUBISE app, open **Settings > Advanced > Delivery readiness > Push
   service**.
2. Choose **This home's Firebase project**. Your project's name is shown there.
3. Choose **Restart**. The app closes and opens again.
4. Open the same page again and wait until it says **In use.** Home Assistant
   has then sent this phone a real message through your project and the phone has
   answered.

## 4. Test an alarm

**Send test** under **Phone readiness** doesn't use the push service, so test
with an alert that does:

1. Turn Wi-Fi off on the phone, so it can't reach Home Assistant directly. If
   your Home Assistant is also reachable from outside, closing the app is the
   closest you can get.
2. Close the app.
3. Arm the alarm in Home Assistant and set it off. This also sounds your sirens
   and alerts everyone else, so tell them first.
4. The alert should arrive within about 15 seconds.
5. Turn Wi-Fi on again.

## 5. Delete the key file

Home Assistant keeps its own copy, so delete both files from your computer and
its trash. If you used the script, delete them in Cloud Shell too:

```bash
rm -r rubise-firebase-files
```

Treat the key like a password. **Never add it to a copy of this repository**, even
a private one. The `.gitignore` here blocks JSON files to help with that.

Home Assistant never shows the key again and leaves it out of RUBISE backups. If
you restore RUBISE on a new Home Assistant, create a new key and upload it.

## Later

[Troubleshooting](troubleshooting.md) also explains how to replace the key, move
to another project, and stop using Firebase.

## What was tested

On 28 December 2026: a project made with `setup.sh`, Home Assistant 2026.12 and
the RUBISE app on an Android 14 emulator. Alarms arrived with the app closed and
Home Assistant unreachable, and again after replacing the key and after removing
and restoring the project. `setup.sh` ran in Git Bash on Windows, not in Cloud
Shell, and needed some corrections along the way that were then checked on the
same project. The steps under **By hand** follow Google's consoles but were not
clicked through, so a button may have a slightly different name. Moving a phone
to a second project was tested only in the app's own automated tests.
