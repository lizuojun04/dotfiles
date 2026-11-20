#!/usr/bin/env python3
"""Change every channel of the default sink without flattening its balance."""

import argparse
import fcntl
import json
import os
from pathlib import Path
import subprocess


MAX_VOLUME = 65536  # PulseAudio/PipeWire's raw value for 100%.
STEP = round(MAX_VOLUME * 0.05)


def run(*args: str) -> str:
    return subprocess.check_output(args, text=True, env={**os.environ, "LC_ALL": "C"}).strip()


def adjust(values: list[int], direction: str) -> list[int]:
    change = STEP if direction == "up" else -STEP
    return [min(MAX_VOLUME, max(0, value + change)) for value in values]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("direction", choices=("up", "down"))
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    # Serialize held-key repeats so two presses cannot read the same old values.
    lock_path = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr-adjust-volume.lock"
    with lock_path.open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        sink_name = run("pactl", "get-default-sink")
        sinks = json.loads(run("pactl", "--format=json", "list", "sinks"))
        sink = next(item for item in sinks if item["name"] == sink_name)
        channels = sink["channel_map"].split(",")
        current = [int(sink["volume"][channel]["value"]) for channel in channels]
        changed = adjust(current, args.direction)

        if args.dry_run:
            print(f"{sink_name}: {dict(zip(channels, current))} -> {dict(zip(channels, changed))}")
        elif changed != current:
            subprocess.run(
                ["pactl", "set-sink-volume", sink_name, *(str(value) for value in changed)],
                check=True,
            )


if __name__ == "__main__":
    main()
