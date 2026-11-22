#!/usr/bin/env python3
"""Always-visible wired or Wi-Fi status icon for Waybar."""

import json
import sys

import gi

gi.require_version("NM", "1.0")
from gi.repository import NM


def ssid_text(ap):
    if not ap or not ap.get_ssid():
        return ""
    return NM.utils_ssid_to_utf8(list(ap.get_ssid().get_data()))


def wifi_status(client):
    devices = [device for device in client.get_devices() if isinstance(device, NM.DeviceWifi)]
    if not devices:
        return "󰤭", "No Wi-Fi device"
    if not client.wireless_get_enabled():
        return "󰤭", "Wi-Fi is off"
    device = devices[0]
    if device.get_state() != NM.DeviceState.ACTIVATED:
        return "󰤭", "Wi-Fi disconnected"
    ap = device.get_active_access_point()
    strength = ap.get_strength() if ap else 0
    icons = ("󰤯", "󰤟", "󰤢", "󰤥", "󰤨")
    icon = icons[min(strength // 25, 4)]
    return icon, f"Wi-Fi: {ssid_text(ap) or device.get_iface()} · {strength}% signal"


def wired_status(client):
    devices = [device for device in client.get_devices() if isinstance(device, NM.DeviceEthernet)]
    if not devices:
        return "󰌙", "No Ethernet device"
    device = devices[0]
    if device.get_state() == NM.DeviceState.ACTIVATED:
        return "󰌘", f"Ethernet connected: {device.get_iface()}"
    return "󰌙", f"Ethernet disconnected: {device.get_iface()}"


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "wifi"
    try:
        client = NM.Client.new(None)
        icon, tooltip = wired_status(client) if mode == "wired" else wifi_status(client)
    except Exception as error:
        icon, tooltip = ("󰌙" if mode == "wired" else "󰤭"), str(error)
    print(json.dumps({"text": icon, "tooltip": tooltip}, ensure_ascii=False))
