# Firebase troubleshooting

## In Home Assistant

**Google refused this key.** If the key or its account is new, wait about five
minutes and try again. Otherwise, check that the key still exists and that its
account has the **Firebase Cloud Messaging API Admin** role, and that the
**Firebase Cloud Messaging API** is turned on in the project.

**Google couldn't check this key.** Home Assistant couldn't reach Google. Check
its internet connection, and any firewall or DNS filter that may block
`oauth2.googleapis.com` or `fcm.googleapis.com`. Nothing was changed.

**The file isn't accepted.** The two files are easily swapped. The
service-account key has `"type": "service_account"` near the top, and
`google-services.json` has `project_info`. Both must come from the same project,
and the project needs an Android app with the package name `eu.rubise.homealarm`.
`python3 check.py KEY.json google-services.json` tells you which of these is wrong.

## On the phone

**This home's Firebase project isn't in the list.** Check that Home Assistant
shows the project under **Push services**, that the phone is connected, and that
both RUBISE and the app are up to date. Then leave the page and open it again.

**Chosen, but not working yet.** Tap the service again to retry. The phone needs
an internet connection and Google Play services.

**This home doesn't offer that push service now.** The project was removed from
Home Assistant. Choose another service, or add the project again.

**Alerts arrive late or not at all.** Open **Settings > Phone readiness** and
follow its fix buttons. If you stopped the app with **Force stop** in Android's
settings, open it once: Android delivers nothing to it until you do. Notices
below your **Use push for** level wait until the app next checks in; alarms and
SOS never wait.

## In `setup.sh`

**Google is still preparing the project.** Wait a few minutes, then run the
command it shows. It continues where it stopped.

**Firebase wasn't added.** An account that never used Firebase must accept its
terms once. The message explains how.

**The project wasn't created.** The ID may be taken, or your account may have
reached its project limit. Run it with another ID (`bash setup.sh my-new-id`) or
with a project you already have.

**The key wasn't created.** Google accounts managed by a company or school often
block these keys. Use a personal account.

## Replace the key

Do this if the key was exposed, or whenever you like. Phones need no changes.

1. In [Service accounts](https://console.cloud.google.com/iam-admin/serviceaccounts),
   open `rubise-sender`, go to **Keys** and add a new JSON key.
2. In Home Assistant's **Push services**, upload the new key together with
   `google-services.json`. You can download that file again in the Firebase
   console, under **Project settings > Your apps**.
3. Back under **Keys**, delete the old key. It stops working within minutes.

If the key was exposed, delete the old one first. Push alerts stop until you
upload the new one.

## Move to another project

Upload the new project's two files under **Push services**. Then, on each phone,
open the **Push service** page and choose **This home's Firebase project** again.
Until you do, that phone gets no alerts through push.

## Stop using Firebase

1. On each phone, choose another push service, or **Local only**.
2. In Home Assistant, choose **Remove** under **Push services**.
3. To delete the project itself, use **Project settings** in the Firebase
   console. Check first that you use it for nothing else.
