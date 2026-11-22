#!/usr/bin/env python3
"""Print a Waybar volume label with one or two channel percentages."""

import json
import os
import subprocess
import sys


def pactl(*args: str) -> str:
    return subprocess.check_output(
        ("pactl", *args), text=True, env={**os.environ, "LC_ALL": "C"}
    ).strip()


def status(sink: dict) -> dict:
    channels = sink["channel_map"].split(",")
    levels = [int(sink["volume"][channel]["value_percent"].rstrip("%")) for channel in channels]
    left = levels[channels.index("front-left")] if "front-left" in channels else levels[0]
    right = levels[channels.index("front-right")] if "front-right" in channels else left
    level_text = f"{left}%" if left == right else f"{left}% {right}%"

    if sink["mute"]:
        icon = "󰖁"
    elif "bluez_output" in sink["name"] or "headphone" in (sink.get("active_port") or ""):
        icon = ""
    else:
        peak = max(levels)
        icon = "" if peak == 0 else "" if peak < 33 else "󰕾" if peak < 67 else ""

    if "bluez_output" in sink["name"]:
        icon += " 󰂰"

    return {
        "text": f"{icon} {level_text}",
        "tooltip": f"{sink['description']}\nLeft {left}% · Right {right}%" + (" · Muted" if sink["mute"] else ""),
        "class": "muted" if sink["mute"] else "normal",
    }


def emit_status() -> None:
    try:
        name = pactl("get-default-sink")
        sinks = json.loads(pactl("--format=json", "list", "sinks"))
        sink = next(item for item in sinks if item["name"] == name)
        result = status(sink)
    except (OSError, subprocess.CalledProcessError, StopIteration, KeyError, ValueError, IndexError):
        result = {"text": "󰖁", "tooltip": "No default audio output", "class": "muted"}
    print(json.dumps(result, ensure_ascii=False), flush=True)


def main() -> None:
    if sys.argv[1:] == ["--watch"]:
        # Waybar reads each JSON line as soon as PulseAudio/PipeWire reports a change.
        with subprocess.Popen(
            ("pactl", "subscribe"), stdout=subprocess.PIPE, text=True
        ) as subscription:
            emit_status()
            for event in subscription.stdout:
                if "on sink " in event or "on server" in event:
                    emit_status()
            raise RuntimeError("pactl subscribe stopped")
    else:
        emit_status()


if __name__ == "__main__":
    main()
