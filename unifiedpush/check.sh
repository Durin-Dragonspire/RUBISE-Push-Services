#!/usr/bin/env bash
# Check that a ntfy server can carry RUBISE alerts.
#
#   bash check.sh https://ntfy.example.com
#
# Needs curl. Run it from the computer that runs Home Assistant, or from the same
# network. It sends two test messages to a random address that no phone uses.
set -uo pipefail

SERVER="${1:-}"
SERVER="${SERVER%/}"
if [[ ! "$SERVER" =~ ^https://[^/]+$ ]]; then
  echo "Usage: bash check.sh https://ntfy.example.com" >&2
  exit 2
fi

FAILED=0
ok() { printf 'OK      %s\n' "$1"; }
bad() { printf 'FAILED  %s\n        %s\n' "$1" "$2"; FAILED=1; }

HEALTH="$(curl -sS --max-time 15 "$SERVER/v1/health" 2>&1)"
CODE=$?
case "$CODE" in
  0) ;;
  6) bad "Address" "The name isn't known. Check your DNS record."; exit 1 ;;
  7 | 28) bad "Connection" "The server doesn't answer. Check that it runs, and your ports or tunnel."; exit 1 ;;
  35) bad "Secure connection" "The server ended the connection before https was set up. Check your proxy or tunnel,
        and whether a firewall or filter on this network blocks the address."; exit 1 ;;
  60) bad "Certificate" "The certificate isn't trusted. RUBISE needs a public one, such as Let's Encrypt."; exit 1 ;;
  *) bad "Connection" "$HEALTH"; exit 1 ;;
esac
ok "Trusted https connection"

if [[ "$HEALTH" == *'"healthy":true'* ]]; then
  ok "ntfy is running"
else
  bad "ntfy" "Something else answered at this address. Check your proxy or tunnel."
  exit 1
fi

TOPIC="up$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 22)"
# The largest alert RUBISE sends is 3,500 bytes.
BODY="$(printf '%03500d' 0)"
ANSWER="$(curl -sS --max-time 15 -w '\n%{http_code}' -d "$BODY" "$SERVER/$TOPIC?up=1" 2>&1)"
STATUS="${ANSWER##*$'\n'}"
if [ "$STATUS" = 200 ] && [[ "$ANSWER" != *'"attachment"'* ]]; then
  ok "Home Assistant may send alerts, up to the largest size"
elif [ "$STATUS" = 200 ]; then
  bad "Size" "The server turned a full-size alert into an attachment. Set message-size-limit back to 4K."
elif [ "$STATUS" = 401 ] || [ "$STATUS" = 403 ]; then
  bad "Sending" "Anyone must be allowed to write to up*. See auth-access in ntfy/server.yml."
elif [ "$STATUS" = 507 ]; then
  ok "Sending works once a phone is connected (visitor-subscriber-rate-limiting is on)"
else
  bad "Sending" "The server answered $STATUS."
fi

STATUS="$(curl -sS --max-time 15 -o /dev/null -w '%{http_code}' "$SERVER/$TOPIC/json?poll=1" 2>/dev/null)"
if [ "$STATUS" = 401 ] || [ "$STATUS" = 403 ]; then
  ok "Strangers can't read messages"
else
  echo "NOTE    Anyone who knows a phone's address can also read its messages. They"
  echo "        are encrypted. This is normal on ntfy.sh; on your own server, set"
  echo "        auth-default-access to deny-all."
fi

exit "$FAILED"
