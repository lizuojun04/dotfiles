#!/usr/bin/python3
"""Mount USB storage and MTP devices and open them in Yazi."""

import os
import re
import subprocess
import tempfile
import time
from pathlib import Path
from typing import NamedTuple

import dbus


class UsbVolume(NamedTuple):
    device: str
    uuid: str


def usb_volumes():
    service = "org.freedesktop.UDisks2"
    manager = dbus.SystemBus().get_object(service, "/org/freedesktop/UDisks2")
    objects = manager.GetManagedObjects(
        dbus_interface="org.freedesktop.DBus.ObjectManager", byte_arrays=True
    )
    volumes = {}
    for interfaces in objects.values():
        filesystem = interfaces.get(service + ".Filesystem")
        block = interfaces.get(service + ".Block")
        if filesystem is None or not block or block["HintIgnore"] or block["HintSystem"]:
            continue
        drive = objects.get(block["Drive"], {}).get(service + ".Drive", {})
        if drive.get("ConnectionBus") != "usb" or block["IdUsage"] != "filesystem":
            continue
        device = os.fsdecode(block["Device"].rstrip(b"\0"))
        volume = UsbVolume(device, str(block["IdUUID"]))
        label = block["IdLabel"] or drive.get("Model") or "USB storage"
        label = " ".join(label.split())
        name = f"{label} ({block['Size'] / 2**30:.1f} GiB, {block['IdType']}, {device})"
        paths = filesystem["MountPoints"]
        volumes[volume] = (name, os.fsdecode(paths[0].rstrip(b"\0")) if paths else None)
    return volumes


def usb_mountpoint(volume):
    record = usb_volumes().get(volume)
    if record is None:
        raise RuntimeError("USB volume disconnected or replaced. Refresh the device list.")
    return record[1]


def set_usb_mounted(volume, mounted):
    if bool(usb_mountpoint(volume)) == mounted:
        return
    action = "mount" if mounted else "unmount"
    result = subprocess.run(
        ["udisksctl", action, "-b", volume.device], capture_output=True, text=True,
        env={**os.environ, "LC_ALL": "C.UTF-8", "LANGUAGE": "C"},
    )
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"USB {action} failed.")


def gio(*args, timeout=15):
    env = {**os.environ, "LC_ALL": "C.UTF-8", "LANGUAGE": "C"}
    try:
        result = subprocess.run(
            ["gio", *args], env=env, capture_output=True, text=True, timeout=timeout
        )
    except subprocess.TimeoutExpired:
        raise RuntimeError("Device timed out. Unlock it and reconnect the USB cable.") from None
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "GIO request failed.")
    return result.stdout


def phone_mountpoint(uri):
    # This model fails to reopen sessions after a GVfs/libmtp unmount.
    match = re.fullmatch(r"mtp://HUAWEI_CET-AL00_([A-Za-z0-9-]+)/?", uri)
    if match:
        return Path(os.environ["XDG_RUNTIME_DIR"]) / "phone-mount" / match[1]
    return None


def phone_is_mounted(path):
    # Read the mount table without touching a potentially disconnected phone.
    escaped = os.fsencode(path).replace(b"\\", b"\\134").replace(b" ", b"\\040")
    return any(line.split()[4] == escaped for line in Path("/proc/self/mountinfo").read_bytes().splitlines())


def mount_device(uri):
    if isinstance(uri, UsbVolume):
        return set_usb_mounted(uri, True)
    path = phone_mountpoint(uri)
    if path is None:
        gio("mount", uri, timeout=90)
        return
    path.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.TemporaryFile() as log:
        process = subprocess.Popen(
            ["go-mtpfs", "-dev", re.escape(path.name) + "$", str(path)],
            start_new_session=True, stdin=subprocess.DEVNULL, stdout=log, stderr=log,
        )
        deadline = time.monotonic() + 20
        while process.poll() is None:
            if phone_is_mounted(path):
                return
            if time.monotonic() >= deadline:
                process.kill()
                process.wait()
                raise RuntimeError("Mount timed out. Check that USB file transfer is enabled.")
            time.sleep(0.1)
        log.seek(0)
        raise RuntimeError(log.read().decode(errors="replace").strip() or "Mount failed.")


def unmount_device(uri):
    if isinstance(uri, UsbVolume):
        return set_usb_mounted(uri, False)
    path = phone_mountpoint(uri)
    if path and phone_is_mounted(path):
        result = subprocess.run(["fusermount3", "-u", str(path)], capture_output=True, text=True)
        if result.returncode:
            raise RuntimeError(result.stderr.strip() or "Unmount failed.")
    else:
        gio("mount", "-u", uri, timeout=90)


def mtp_devices():
    volumes = {}
    mounted = set()
    name = None
    for line in gio("mount", "-li").splitlines():
        volume = re.match(r"\s*Volume\(\d+\): (.*)", line)
        if volume:
            name = volume[1].strip()
        elif re.match(r"\s*(Drive|Mount)\(\d+\):", line):
            name = None
            uri = line.rpartition(" -> ")[2]
            if uri.startswith("mtp://"):
                mounted.add(uri.rstrip("/"))
        elif name and line.strip().startswith("activation_root=mtp://"):
            uri = line.strip().split("=", 1)[1]
            volumes[uri] = name
    for uri, name in sorted(volumes.items(), key=lambda item: item[1].lower() == "wireless device"):
        path = phone_mountpoint(uri)
        yield name, uri, uri.rstrip("/") in mounted or bool(path and phone_is_mounted(path))


def storage_path(uri):
    if isinstance(uri, UsbVolume):
        path = usb_mountpoint(uri)
        if path is None:
            raise RuntimeError("USB volume is no longer mounted.")
        return path
    local = phone_mountpoint(uri)
    if local and phone_is_mounted(local):
        path = str(local)
        entries = gio("list", path).splitlines()
    else:
        info = gio("info", "-a", "standard::type", uri)
        path = next((line[12:] for line in info.splitlines() if line.startswith("local path: ")), None)
        if not path:
            raise RuntimeError("No local path available. Check that gvfs-fuse is running.")
        entries = gio("list", uri).splitlines()
    for name in entries:
        if name.casefold() in {"内部存储", "internal storage", "internal shared storage"}:
            return str(Path(path) / name)
    return path


def main():
    os.environ["PATH"] = f"{Path.home()}/.local/bin:{os.environ['PATH']}"
    status = ""
    selected_uri = None
    while True:
        actions = {}
        volumes = []
        try:
            for volume, (name, path) in usb_volumes().items():
                volumes.append((name, volume, bool(path)))
        except dbus.DBusException as error:
            status = f"USB storage unavailable: {error}"
        try:
            volumes.extend(mtp_devices())
        except (RuntimeError, OSError) as error:
            status = str(error)
        volumes.sort(key=lambda volume: volume[1] != selected_uri)
        names = [name for name, _, _ in volumes]
        for name, uri, mounted in volumes:
            if names.count(name) > 1:
                name = f"{name} ({uri})"
            if mounted:
                actions[f"{name}  |  Mounted"] = ("open", uri)
            else:
                actions[f"{name}  |  Not mounted"] = ("mount", uri)
        header = status or ("Select a device" if actions else "No USB storage or MTP devices found.")
        actions["Refresh devices"] = ("refresh", None)
        result = subprocess.run(
            ["bash", "-c",
             'config="${XDG_CONFIG_HOME:-$HOME/.config}/fzf/fzf.bash"; '
             'if [[ -r "$config" ]]; then source "$config"; fi; exec fzf "$@"',
             "fzf", "--layout=reverse", "--border", "--no-sort", "--no-multi",
             "--expect=ctrl-u", "--prompt=USB > ",
             "--header", header + "\nEnter: mount / open / refresh    Ctrl-U: unmount    Esc: close"],
            input="\n".join(actions) + "\n", stdout=subprocess.PIPE, text=True,
        )
        if result.returncode:
            return
        key, selected = result.stdout.splitlines()
        action, uri = actions[selected]
        selected_uri = uri
        status = ""
        try:
            if key == "ctrl-u":
                if action != "open":
                    status = "Select a mounted device to unmount."
                    continue
                print("Unmounting...", flush=True)
                unmount_device(uri)
                status = "Device unmounted."
                continue
            if action == "refresh":
                continue
            if action == "mount":
                print("Mounting...", flush=True)
                mount_device(uri)
                status = "Device mounted. Press Enter to open in Yazi."
                continue
            print("Opening storage...", flush=True)
            os.execlp("yazi", "yazi", storage_path(uri))
        except (RuntimeError, OSError, dbus.DBusException) as error:
            status = f"{error}\nSelect a device to retry."


if __name__ == "__main__":
    main()
