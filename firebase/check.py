#!/usr/bin/env python3
"""Check the two Firebase files before you give them to RUBISE.

    python3 check.py SERVICE-ACCOUNT-KEY.json google-services.json

Reads the files on this computer only: nothing is sent anywhere, and the key is
never shown. Needs Python 3.8 or newer and nothing else. When you upload the
files, Home Assistant also asks Google whether the key works.
"""
import json
import re
import sys

PACKAGE = "eu.rubise.homealarm"
TOKEN_URI = "https://oauth2.googleapis.com/token"
PROJECT = r"[a-z][a-z0-9-]{4,28}[a-z0-9]"


class Problem(Exception):
    pass


def load(path):
    try:
        with open(path, "rb") as file:
            data = file.read(65537)
    except OSError as error:
        raise Problem(f"{path} can't be opened: {error.strerror}.") from None
    if len(data) > 65536:
        raise Problem(f"{path} is larger than 64 KB, so it isn't one of these files.")
    try:
        value = json.loads(data)
    except ValueError:
        raise Problem(f"{path} isn't valid JSON. Download it again.") from None
    if not isinstance(value, dict):
        raise Problem(f"{path} isn't one of these files.")
    return value


def text(value, pattern):
    return isinstance(value, str) and re.fullmatch(pattern, value) is not None


def check_key(key):
    """The project of a service-account key file."""
    if "project_info" in key:
        raise Problem("The first file is google-services.json. Give the service-account key first.")
    if key.get("type") != "service_account":
        raise Problem("The first file isn't a service-account key.")
    if (not text(key.get("project_id"), PROJECT)
            or not text(key.get("client_email"), r"[a-z0-9][a-z0-9._-]*@[a-z0-9.-]+\.iam\.gserviceaccount\.com")
            or not text(key.get("private_key_id"), r"[0-9a-f]{16,64}")
            or key.get("token_uri") != TOKEN_URI
            or not str(key.get("private_key", "")).startswith("-----BEGIN PRIVATE KEY-----")):
        raise Problem("The service-account key is incomplete or was changed. Create a new one.")
    return key["project_id"], key["client_email"]


def check_client(client):
    """The project of a google-services.json that includes the RUBISE app."""
    if client.get("type") == "service_account":
        raise Problem("The second file is a service-account key. Give google-services.json second.")
    try:
        project = client["project_info"]
        app = next(item for item in client["client"]
                   if item["client_info"]["android_client_info"]["package_name"] == PACKAGE)
        app_id, api_key = app["client_info"]["mobilesdk_app_id"], app["api_key"][0]["current_key"]
        number, project_id = project["project_number"], project["project_id"]
    except StopIteration:
        raise Problem(f"google-services.json has no Android app named {PACKAGE}. "
                      "Register it in Firebase and download the file again.") from None
    except (KeyError, TypeError, IndexError):
        raise Problem("google-services.json is incomplete. Download it again.") from None
    if (not text(project_id, PROJECT) or not text(number, r"[0-9]{6,20}")
            or not text(app_id, f"1:{number}:android:[0-9a-f]{{16,64}}")
            or not text(api_key, r"[A-Za-z0-9_-]{30,128}")):
        raise Problem("google-services.json is incomplete or was changed. Download it again.")
    return project_id


def main(arguments):
    if len(arguments) != 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    try:
        key_project, email = check_key(load(arguments[0]))
        client_project = check_client(load(arguments[1]))
        if key_project != client_project:
            raise Problem(f"The files belong to different projects: {key_project} and {client_project}.")
    except Problem as problem:
        print(f"Not ready: {problem}", file=sys.stderr)
        return 1
    print(f"Ready. Both files belong to {key_project}.")
    print(f"Home Assistant will send as {email}.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
