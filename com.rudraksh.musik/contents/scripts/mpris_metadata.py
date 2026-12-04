#!/usr/bin/env python3

"""Print the raw metadata for every active MPRIS player as JSON.

Plasma's private MPRIS QML model intentionally exposes only a small,
display-oriented subset of the Metadata map. The lossless badge also needs
xesam:url and optional codec/MIME/bitrate fields, so query those through the
Qt D-Bus CLI that is already present with Plasma.
"""

import json
import shutil
import subprocess


MPRIS_PREFIX = "org.mpris.MediaPlayer2."
OBJECT_PATH = "/org/mpris/MediaPlayer2"
PLAYER_INTERFACE = "org.mpris.MediaPlayer2.Player"
ROOT_INTERFACE = "org.mpris.MediaPlayer2"
PROPERTIES_INTERFACE = "org.freedesktop.DBus.Properties"

PLAYER_PROPERTIES = {
    "CanControl",
    "CanGoNext",
    "CanGoPrevious",
    "CanPause",
    "CanPlay",
    "CanSeek",
    "LoopStatus",
    "MaximumRate",
    "Metadata",
    "MinimumRate",
    "PlaybackStatus",
    "Position",
    "Rate",
    "Shuffle",
    "Volume",
}


def run_qdbus(qdbus, *arguments):
    try:
        process = subprocess.run(
            [qdbus, *arguments],
            check=False,
            capture_output=True,
            text=True,
            timeout=3,
        )
    except (OSError, subprocess.TimeoutExpired):
        return ""

    return process.stdout if process.returncode == 0 else ""


def split_property(line):
    key, separator, value = line.partition(": ")
    if not separator and line.endswith(":"):
        return line[:-1].strip(), ""
    if not separator:
        return "", ""
    return key.strip(), value.strip()


def parse_player_properties(output):
    properties = {}
    metadata = {}
    reading_metadata = False

    for line in output.splitlines():
        key, value = split_property(line)
        if not key:
            continue

        if key == "Metadata":
            reading_metadata = True
            if value:
                metadata_key, metadata_value = split_property(value)
                if metadata_key:
                    metadata[metadata_key] = metadata_value
            continue

        if key in PLAYER_PROPERTIES:
            reading_metadata = False
            properties[key] = value
        elif reading_metadata:
            metadata[key] = value

    return properties, metadata


def parse_properties(output):
    properties = {}
    for line in output.splitlines():
        key, value = split_property(line)
        if key:
            properties[key] = value
    return properties


def first_value(metadata, keys):
    for key in keys:
        value = metadata.get(key, "")
        if value:
            return value
    return ""


def numeric_value(value):
    try:
        return float(value)
    except (TypeError, ValueError):
        return 0


def main():
    qdbus = shutil.which("qdbus6") or shutil.which("qdbus")
    if not qdbus:
        print("[]")
        return

    names = run_qdbus(
        qdbus,
        "org.freedesktop.DBus",
        "/",
        "org.freedesktop.DBus.ListNames",
    ).splitlines()

    players = []
    for service in names:
        service = service.strip()
        if not service.startswith(MPRIS_PREFIX):
            continue

        player_output = run_qdbus(
            qdbus,
            service,
            OBJECT_PATH,
            f"{PROPERTIES_INTERFACE}.GetAll",
            PLAYER_INTERFACE,
        )
        if not player_output:
            continue

        root_output = run_qdbus(
            qdbus,
            service,
            OBJECT_PATH,
            f"{PROPERTIES_INTERFACE}.GetAll",
            ROOT_INTERFACE,
        )
        properties, metadata = parse_player_properties(player_output)
        root_properties = parse_properties(root_output)

        players.append(
            {
                "service": service,
                "desktopEntry": root_properties.get("DesktopEntry", ""),
                "identity": root_properties.get("Identity", ""),
                "playbackStatus": properties.get("PlaybackStatus", ""),
                "title": metadata.get("xesam:title", ""),
                "artist": metadata.get("xesam:artist", ""),
                "url": metadata.get("xesam:url", ""),
                "audioBitrate": numeric_value(
                    first_value(
                        metadata,
                        (
                            "xesam:audioBitrate",
                            "mpris:audioBitrate",
                            "audioBitrate",
                            "bitrate",
                        ),
                    )
                ),
                "codec": first_value(
                    metadata,
                    (
                        "xesam:audioCodec",
                        "xesam:codec",
                        "mpris:audioCodec",
                        "mpris:codec",
                        "audioCodec",
                        "codec",
                    ),
                ),
                "mimeType": first_value(
                    metadata,
                    (
                        "xesam:mimeType",
                        "xesam:contentType",
                        "mpris:mimeType",
                        "mpris:contentType",
                        "mimeType",
                        "contentType",
                    ),
                ),
            }
        )

    print(json.dumps(players, ensure_ascii=False, separators=(",", ":")))


if __name__ == "__main__":
    main()
