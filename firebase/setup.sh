#!/usr/bin/env bash
# Prepare a Firebase project that carries RUBISE alerts for one home.
#
#   bash setup.sh                    create a new project
#   bash setup.sh my-project-id      use this project, creating it if needed
#
# Made for Google Cloud Shell, which already has everything it needs. Elsewhere
# it needs gcloud (signed in), curl and Python 3. It asks before it changes
# anything, never deletes anything, never turns on billing, and can be run again
# after a problem.
set -euo pipefail

PACKAGE="eu.rubise.homealarm"
SENDER="rubise-sender"
ROLE="roles/firebasecloudmessaging.admin"
API="https://firebase.googleapis.com/v1beta1"
OUT="${RUBISE_OUT:-$PWD/rubise-firebase-files}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

say() { printf '\n%s\n' "$*"; }
stop() { printf '\nStopped: %s\n' "$*" >&2; exit 1; }

command -v gcloud >/dev/null || stop "gcloud isn't installed. Use Google Cloud Shell: https://shell.cloud.google.com"
command -v curl >/dev/null || stop "curl isn't installed."
PYTHON=""
for candidate in python3 python; do
  if "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 8))' >/dev/null 2>&1; then PYTHON="$candidate"; break; fi
done
[ -n "$PYTHON" ] || stop "Python 3.8 or newer isn't installed."

ACCOUNT="$(gcloud config get-value account 2>/dev/null || true)"
if [ -z "$ACCOUNT" ] || [ "$ACCOUNT" = "(unset)" ]; then stop "sign in first with: gcloud auth login"; fi

PROJECT="${1:-rubise-alerts-$("$PYTHON" -c 'import secrets; print(secrets.token_hex(3))')}"
[[ "$PROJECT" =~ ^[a-z][a-z0-9-]{4,28}[a-z0-9]$ ]] \
  || stop "a project ID has 6 to 30 lowercase letters, digits or hyphens, and starts with a letter."

EXISTS=no
if gcloud projects describe "$PROJECT" >/dev/null 2>&1; then EXISTS=yes; fi

say "This will set up Firebase for RUBISE:"
echo "  Google account   $ACCOUNT"
if [ "$EXISTS" = yes ]; then echo "  Project          $PROJECT (already exists)"; else echo "  Project          $PROJECT (new, no billing)"; fi
echo "  Android app      $PACKAGE"
echo "  Sender account   $SENDER, allowed to use Firebase Cloud Messaging only"
echo "  Files            $OUT"
read -r -p "Continue? [y/N] " ANSWER
[[ "$ANSWER" =~ ^[Yy]$ ]] || stop "nothing was changed."

# call METHOD PATH [BODY]: the Firebase Management API. The answer goes to
# stdout. The token travels through a pipe, so it isn't in the process list.
call() {
  local token
  token="$(gcloud auth print-access-token)"
  printf 'Authorization: Bearer %s\nx-goog-user-project: %s\n' "$token" "$PROJECT" |
    curl -sS --fail-with-body -X "$1" -H @- -H 'Content-Type: application/json' ${3:+--data "$3"} "$API/$2"
}

# read_api PATH: call GET, trying again while Google applies new permissions.
read_api() {
  local answer
  for _ in $(seq 24); do
    if answer="$(call GET "$1" 2>/dev/null)"; then printf '%s' "$answer"; return 0; fi
    sleep 5
  done
  printf '%s\n' "$answer" >&2
  stop "Google didn't answer as expected. Wait a few minutes, then run: bash setup.sh $PROJECT"
}

# field NAME: one top-level field of the JSON on stdin, or nothing.
field() { "$PYTHON" -c 'import json,sys; print(json.load(sys.stdin).get(sys.argv[1]) or "")' "$1" | tr -d '\r'; }

# wait_for OPERATION: until a Firebase operation is done.
wait_for() {
  local answer
  for _ in $(seq 60); do
    answer="$(read_api "$1")"
    if [ "$(field "done" <<<"$answer")" = True ]; then
      [ -z "$(field error <<<"$answer")" ] || stop "Firebase reported: $(field error <<<"$answer")"
      return 0
    fi
    sleep 2
  done
  stop "Firebase is taking too long. Run this again later with: bash setup.sh $PROJECT"
}

# app_name: the registered RUBISE app, or nothing.
app_name() {
  read_api "projects/$PROJECT/androidApps?pageSize=100" | "$PYTHON" -c '
import json, sys
apps = json.load(sys.stdin).get("apps", [])
print(next((app["name"] for app in apps if app.get("packageName") == sys.argv[1]), ""))' "$PACKAGE" | tr -d '\r'
}

if [ "$EXISTS" = no ]; then
  say "Creating the project"
  gcloud projects create "$PROJECT" --name="RUBISE alerts" \
    || stop "the project wasn't created. If the ID is taken, run this again with another one."
fi

say "Turning on the services it needs"
gcloud services enable firebase.googleapis.com fcm.googleapis.com fcmregistrations.googleapis.com \
  firebaseinstallations.googleapis.com iam.googleapis.com --project="$PROJECT"

# Whether the project already has Firebase. Google can take a few minutes to
# apply a new project's permissions and services everywhere, so wait for that.
firebase_state() {
  local answer
  for attempt in $(seq 40); do
    if answer="$(call GET "projects/$PROJECT" 2>/dev/null)"; then echo present; return; fi
    case "$answer" in
      *USER_PROJECT_DENIED* | *SERVICE_DISABLED*)
        [ "$attempt" != 1 ] || echo "Waiting for Google to finish preparing the project. This can take a few minutes." >&2
        sleep 10 ;;
      *) echo missing; return ;;
    esac
  done
  echo waiting
}

STATE="$(firebase_state)"
[ "$STATE" != waiting ] || stop "Google is still preparing the project. Wait a while, then run: bash setup.sh $PROJECT"
if [ "$STATE" = missing ]; then
  say "Adding Firebase"
  if ! ANSWER="$(call POST "projects/$PROJECT:addFirebase" '{}')"; then
    echo "$ANSWER" >&2
    stop "Firebase wasn't added. If you have never used Firebase, accept its terms once:
open https://console.firebase.google.com/, choose to add Firebase to the Google
Cloud project $PROJECT, then run: bash setup.sh $PROJECT"
  fi
  wait_for "$(field name <<<"$ANSWER")"
fi

APP="$(app_name)"
if [ -z "$APP" ]; then
  say "Registering the RUBISE app"
  ANSWER="$(call POST "projects/$PROJECT/androidApps" "{\"packageName\":\"$PACKAGE\",\"displayName\":\"RUBISE Home Alarm\"}")"
  wait_for "$(field name <<<"$ANSWER")"
  APP="$(app_name)"
  [ -n "$APP" ] || stop "the app was registered but isn't listed yet. Run: bash setup.sh $PROJECT"
fi

umask 077
mkdir -p "$OUT"
say "Saving google-services.json"
CLIENT="$(read_api "$APP/config")"
"$PYTHON" -c '
import base64, json, sys
sys.stdout.buffer.write(base64.b64decode(json.load(sys.stdin)["configFileContents"]))' \
  <<<"$CLIENT" > "$OUT/google-services.json"

EMAIL="$SENDER@$PROJECT.iam.gserviceaccount.com"
if ! gcloud iam service-accounts describe "$EMAIL" --project="$PROJECT" >/dev/null 2>&1; then
  say "Creating the sender account"
  gcloud iam service-accounts create "$SENDER" --display-name="RUBISE alerts" --project="$PROJECT"
fi

GRANTED=no
for _ in $(seq 6); do
  # A new account can take a few seconds to be known everywhere.
  if gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:$EMAIL" --role="$ROLE" \
    --condition=None --quiet >/dev/null 2>&1; then GRANTED=yes; break; fi
  sleep 5
done
[ "$GRANTED" = yes ] || stop "the sender account didn't get its permission. Run: bash setup.sh $PROJECT"

KEY="$OUT/rubise-sender-key.json"
if [ -s "$KEY" ] && grep -q "\"$PROJECT\"" "$KEY"; then
  say "Keeping the key you already have"
else
  say "Creating the key"
  gcloud iam service-accounts keys create "$KEY" --iam-account="$EMAIL" --project="$PROJECT" \
    || stop "the key wasn't created. If an organization manages your account, it may block these keys."
fi

say "Checking the files"
"$PYTHON" "$HERE/check.py" "$KEY" "$OUT/google-services.json"

say "Done. Next:"
echo "  1. In Cloud Shell, download both files:"
echo "       cloudshell download $KEY"
echo "       cloudshell download $OUT/google-services.json"
echo "  2. In Home Assistant, open RUBISE > System > Security & Recovery > Push services."
echo "     Choose both files, then Use this project."
echo "     If it says that Google refused the key, wait about five minutes and try"
echo "     again: a new key's permission takes a while to start working."
echo "  3. Delete both files here and on your computer. The key can send"
echo "     notifications as your project, so treat it like a password."
echo "       rm -r $OUT"
