#!/usr/bin/env python3
"""Small NetworkManager Wi-Fi picker for the Waybar network icon."""

import uuid

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("NM", "1.0")
from gi.repository import Gio, GLib, Gtk, NM

AP_SECURITY = getattr(NM, "80211ApSecurityFlags")


def ssid_bytes(ssid):
    return bytes(ssid.get_data()) if ssid else b""


def ssid_text(ssid):
    raw = ssid_bytes(ssid)
    return NM.utils_ssid_to_utf8(list(raw)) if raw else ""


class NetworkPopup(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="local.zxcx.NetworkPopup")
        self.client = None
        self.device = None
        self.window = None
        self.pending_name = None

    def do_activate(self):
        if self.window:
            self.window.present()
            return

        self.window = Gtk.ApplicationWindow(application=self, title="Wi-Fi Networks")
        self.window.set_default_size(460, 570)
        self.window.connect("close-request", self.on_close)
        self.install_css()

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        root.add_css_class("network-popup")
        self.window.set_child(root)

        heading = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        root.append(heading)
        title = Gtk.Label(label="󰤨  Wi-Fi")
        title.add_css_class("heading")
        title.set_hexpand(True)
        title.set_xalign(0)
        heading.append(title)
        refresh = Gtk.Button(icon_name="view-refresh-symbolic")
        refresh.set_tooltip_text("Scan again")
        refresh.connect("clicked", lambda *_: self.scan())
        heading.append(refresh)
        self.wifi_switch = Gtk.Switch()
        self.wifi_switch.set_valign(Gtk.Align.CENTER)
        self.wifi_switch.connect("notify::active", self.on_wifi_switch)
        heading.append(self.wifi_switch)

        self.status = Gtk.Label(label="Loading networks…")
        self.status.set_xalign(0)
        self.status.set_wrap(True)
        self.status.add_css_class("status")
        root.append(self.status)

        scroll = Gtk.ScrolledWindow()
        scroll.set_vexpand(True)
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        root.append(scroll)
        self.networks = Gtk.ListBox()
        self.networks.set_selection_mode(Gtk.SelectionMode.NONE)
        self.networks.add_css_class("network-list")
        scroll.set_child(self.networks)

        footer = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        footer.add_css_class("footer")
        root.append(footer)
        self.wired = Gtk.Label()
        self.wired.set_xalign(0)
        self.wired.set_hexpand(True)
        footer.append(self.wired)
        advanced = Gtk.Button(label="Advanced settings")
        advanced.connect("clicked", lambda *_: Gio.Subprocess.new(["nm-connection-editor"], Gio.SubprocessFlags.NONE))
        footer.append(advanced)

        keys = Gtk.EventControllerKey()
        keys.connect("key-pressed", self.on_key)
        self.window.add_controller(keys)
        self.window.present()

        try:
            self.client = NM.Client.new(None)
        except GLib.Error as error:
            self.status.set_text(f"Unable to connect to NetworkManager: {error.message}")
            self.wifi_switch.set_sensitive(False)
            return
        self.client.connect("notify::wireless-enabled", lambda *_: self.render())
        self.client.connect("device-added", lambda *_: self.setup_device())
        self.client.connect("device-removed", lambda *_: self.setup_device())
        self.setup_device()
        GLib.timeout_add_seconds(12, self.periodic_refresh)

    def on_close(self, *_):
        self.window = None
        return False

    def on_key(self, _controller, keyval, *_):
        if keyval == 0xff1b:  # Escape
            self.window.close()
            return True
        return False

    def install_css(self):
        css = b"""
        window { background: #292d2e; color: #f2f5f4; }
        .network-popup { padding: 18px; }
        .heading { font-size: 22px; font-weight: 600; }
        .status { color: #b8c9c6; min-height: 28px; }
        .network-list { background: transparent; }
        .network-row { padding: 10px 12px; border-radius: 10px; }
        .network-row:hover { background: #414b4a; }
        .network-row.connected { background: #3b5451; }
        .network-name { font-size: 16px; }
        .network-detail { color: #aebdbb; font-size: 12px; }
        .footer { border-top: 1px solid #596360; padding-top: 12px; }
        button { border-radius: 9px; }
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_display(
            self.window.get_display(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

    def setup_device(self):
        if self.device:
            for signal_id in self.device_signals:
                self.device.disconnect(signal_id)
        self.device = next(
            (device for device in self.client.get_devices() if isinstance(device, NM.DeviceWifi)),
            None,
        )
        self.device_signals = []
        if self.device:
            self.device_signals = [
                self.device.connect("access-point-added", lambda *_: self.render()),
                self.device.connect("access-point-removed", lambda *_: self.render()),
                self.device.connect("notify::active-access-point", lambda *_: self.render()),
                self.device.connect("notify::state", self.on_device_state),
            ]
        self.render()
        self.scan()

    def periodic_refresh(self):
        if not self.window:
            return False
        self.render()
        return True

    def on_wifi_switch(self, switch, _property):
        if self.client and switch.get_active() != self.client.wireless_get_enabled():
            self.client.wireless_set_enabled(switch.get_active())
            self.status.set_text("Switching Wi-Fi…")
            if switch.get_active():
                GLib.timeout_add_seconds(2, self.scan_after_enable)

    def scan_after_enable(self):
        self.scan()
        return False

    def scan(self):
        if not self.device or not self.client.wireless_get_enabled():
            return
        self.status.set_text("Scanning for nearby Wi-Fi networks…")
        self.device.request_scan_async(None, self.scan_done)

    def scan_done(self, device, result):
        try:
            device.request_scan_finish(result)
            self.status.set_text("Select a network to connect")
        except GLib.Error as error:
            # NetworkManager rate-limits scans; its cached list is still usable.
            self.status.set_text(f"Showing previous scan results: {error.message}")
        self.render()

    def on_device_state(self, device, _property):
        if self.pending_name:
            state = device.get_state()
            if state == NM.DeviceState.ACTIVATED:
                self.status.set_text(f"Connected to {self.pending_name}")
                self.pending_name = None
            elif state == NM.DeviceState.FAILED:
                self.status.set_text(f"Failed to connect to {self.pending_name}; check the password or network status")
                self.pending_name = None
        self.render()

    def render(self):
        if not self.client or not self.window:
            return
        enabled = self.client.wireless_get_enabled()
        if self.wifi_switch.get_active() != enabled:
            self.wifi_switch.set_active(enabled)
        self.wired.set_text(self.wired_status())
        while child := self.networks.get_first_child():
            self.networks.remove(child)
        if not self.device:
            self.status.set_text("No Wi-Fi device found")
            return
        if not enabled:
            self.status.set_text("Wi-Fi is off")
            return

        active = self.device.get_active_access_point()
        strongest = {}
        for ap in self.device.get_access_points():
            name = ssid_text(ap.get_ssid())
            if not name:
                continue
            key = ssid_bytes(ap.get_ssid())
            if key not in strongest or ap.get_strength() > strongest[key].get_strength():
                strongest[key] = ap
        aps = sorted(strongest.values(), key=lambda ap: (
            ap != active and (not active or ssid_bytes(ap.get_ssid()) != ssid_bytes(active.get_ssid())),
            -ap.get_strength(),
        ))
        if not aps:
            self.status.set_text("No nearby Wi-Fi networks found; click refresh to scan again")
        for ap in aps:
            connected = bool(active and ssid_bytes(ap.get_ssid()) == ssid_bytes(active.get_ssid()))
            self.add_network(ap, connected)

    def wired_status(self):
        for device in self.client.get_devices():
            if isinstance(device, NM.DeviceEthernet):
                if device.get_state() == NM.DeviceState.ACTIVATED:
                    return f"󰈀  Ethernet connected · {device.get_iface()}"
                return f"󰈀  Ethernet disconnected · {device.get_iface()}"
        return "󰈀  No Ethernet device"

    def add_network(self, ap, connected):
        secure = bool(ap.get_flags() or ap.get_wpa_flags() or ap.get_rsn_flags())
        box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        box.add_css_class("network-row")
        if connected:
            box.add_css_class("connected")
        strength = ap.get_strength()
        icon = "󰤨" if strength >= 75 else "󰤥" if strength >= 50 else "󰤢" if strength >= 25 else "󰤟"
        glyph = Gtk.Label(label=icon)
        glyph.add_css_class("heading")
        box.append(glyph)
        labels = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        labels.set_hexpand(True)
        box.append(labels)
        name = Gtk.Label(label=ssid_text(ap.get_ssid()))
        name.set_xalign(0)
        name.set_ellipsize(3)
        name.add_css_class("network-name")
        labels.append(name)
        detail = Gtk.Label(label=f"{'Connected · ' if connected else ''}{strength}% signal{' · Password required' if secure else ' · Open network'}")
        detail.set_xalign(0)
        detail.add_css_class("network-detail")
        labels.append(detail)
        button = Gtk.Button()
        button.set_child(box)
        button.add_css_class("flat")
        button.set_sensitive(not connected)
        button.connect("clicked", lambda _button, chosen=ap: self.connect_to(chosen))
        self.networks.append(button)

    def connect_to(self, ap):
        name = ssid_text(ap.get_ssid())
        for profile in self.client.get_connections():
            wireless = profile.get_setting_wireless()
            if wireless and ssid_bytes(wireless.get_ssid()) == ssid_bytes(ap.get_ssid()):
                self.pending_name = name
                self.status.set_text(f"Connecting to {name}…")
                self.client.activate_connection_async(profile, self.device, ap.get_path(), None, self.existing_activated, name)
                return

        secure = bool(ap.get_flags() or ap.get_wpa_flags() or ap.get_rsn_flags())
        if secure:
            flags = ap.get_wpa_flags() | ap.get_rsn_flags()
            if flags & AP_SECURITY.KEY_MGMT_PSK:
                self.ask_password(ap, "wpa-psk")
            elif flags & AP_SECURITY.KEY_MGMT_SAE:
                self.ask_password(ap, "sae")
            else:
                self.status.set_text("This network uses enterprise authentication or legacy encryption; use advanced settings to connect for the first time")
        else:
            self.create_connection(ap, "", "")

    def ask_password(self, ap, key_mgmt):
        dialog = Gtk.Window(title=f"Connect to {ssid_text(ap.get_ssid())}", transient_for=self.window, modal=True)
        dialog.set_default_size(340, -1)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.set_margin_top(18)
        box.set_margin_bottom(18)
        box.set_margin_start(18)
        box.set_margin_end(18)
        dialog.set_child(box)
        box.append(Gtk.Label(label=f"Enter the Wi-Fi password for “{ssid_text(ap.get_ssid())}”"))
        entry = Gtk.PasswordEntry()
        entry.set_show_peek_icon(True)
        box.append(entry)
        error = Gtk.Label()
        error.add_css_class("error")
        error.set_xalign(0)
        box.append(error)
        buttons = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        buttons.set_halign(Gtk.Align.END)
        box.append(buttons)
        cancel = Gtk.Button(label="Cancel")
        cancel.connect("clicked", lambda *_: dialog.close())
        buttons.append(cancel)
        connect = Gtk.Button(label="Connect")
        connect.add_css_class("suggested-action")
        buttons.append(connect)

        def submit(*_):
            password = entry.get_text()
            if len(password) < 8:
                error.set_text("WPA/WPA2 passwords must contain at least 8 characters")
                return
            dialog.close()
            self.create_connection(ap, password, key_mgmt)

        connect.connect("clicked", submit)
        entry.connect("activate", submit)
        dialog.present()
        entry.grab_focus()

    def create_connection(self, ap, password, key_mgmt):
        name = ssid_text(ap.get_ssid())
        connection = NM.SimpleConnection.new()
        settings = NM.SettingConnection.new()
        settings.set_property("id", name)
        settings.set_property("uuid", str(uuid.uuid4()))
        settings.set_property("type", "802-11-wireless")
        connection.add_setting(settings)
        wireless = NM.SettingWireless.new()
        wireless.set_property("ssid", ap.get_ssid())
        wireless.set_property("mode", "infrastructure")
        connection.add_setting(wireless)
        if password:
            security = NM.SettingWirelessSecurity.new()
            security.set_property("key-mgmt", key_mgmt)
            security.set_property("psk", password)
            connection.add_setting(security)
        self.pending_name = name
        self.status.set_text(f"Connecting to {name}…")
        self.client.add_and_activate_connection_async(
            connection, self.device, ap.get_path(), None, self.new_activated, name
        )

    def existing_activated(self, client, result, name):
        try:
            client.activate_connection_finish(result)
            self.status.set_text(f"Connection to {name} requested; waiting for the network…")
        except GLib.Error as error:
            self.pending_name = None
            self.status.set_text(f"Failed to connect to {name}: {error.message}")
        self.render()

    def new_activated(self, client, result, name):
        try:
            client.add_and_activate_connection_finish(result)
            self.status.set_text(f"Connection to {name} requested; waiting for the network…")
        except GLib.Error as error:
            self.pending_name = None
            self.status.set_text(f"Failed to connect to {name}: {error.message}")
        self.render()


if __name__ == "__main__":
    raise SystemExit(NetworkPopup().run())
