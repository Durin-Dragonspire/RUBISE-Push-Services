# Security

Please report security problems privately, through **Report a vulnerability** on
this repository's Security tab, not in a public issue.

Never put these in an issue, a pull request or a copy of this repository:

- the Firebase service-account key, or `google-services.json`
- your `.env` file, ntfy passwords or a Cloudflare Tunnel token
- a UnifiedPush address (it looks like `https://ntfy.example.com/upAbC123…`).
  Anyone who has it can send messages to that phone's ntfy app, although RUBISE
  ignores anything your Home Assistant didn't encrypt.

If a service-account key was exposed, delete it at once. See
[Replace the key](firebase/troubleshooting.md#replace-the-key).
