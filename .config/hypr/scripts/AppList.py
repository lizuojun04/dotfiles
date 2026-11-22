#!/usr/bin/env python3
"""Search and launch applications registered in the desktop application menu."""

import sys

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, Gio, Gtk


def visible_apps():
    return sorted(
        (app for app in Gio.AppInfo.get_all() if app.should_show()),
        key=lambda app: app.get_display_name().casefold(),
    )


class AppList(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="local.zxcx.AppList")
        self.apps = visible_apps()
        self.rows = []
        self.query = ""

    def do_activate(self):
        if self.props.active_window:
            self.props.active_window.present()
            return

        window = Gtk.ApplicationWindow(application=self, title="Applications")
        window.set_default_size(620, 650)

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        outer.set_margin_top(18)
        outer.set_margin_bottom(18)
        outer.set_margin_start(18)
        outer.set_margin_end(18)
        window.set_child(outer)

        heading = Gtk.Label(label="Applications")
        heading.set_halign(Gtk.Align.START)
        heading.add_css_class("title-2")
        outer.append(heading)

        self.search = Gtk.SearchEntry()
        self.search.set_placeholder_text("Search applications by name or description…")
        self.search.connect("search-changed", self.on_search_changed)
        self.search.connect("activate", self.on_search_activate)
        outer.append(self.search)

        self.count = Gtk.Label()
        self.count.set_halign(Gtk.Align.START)
        outer.append(self.count)

        scroller = Gtk.ScrolledWindow()
        scroller.set_vexpand(True)
        outer.append(scroller)

        self.listbox = Gtk.ListBox()
        self.listbox.set_activate_on_single_click(True)
        self.listbox.add_css_class("boxed-list")
        self.listbox.set_placeholder(Gtk.Label(label="No matching applications found"))
        self.listbox.connect("row-activated", self.on_row_activated)
        scroller.set_child(self.listbox)

        for app in self.apps:
            row = Gtk.ListBoxRow()
            content = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
            content.set_margin_top(9)
            content.set_margin_bottom(9)
            content.set_margin_start(10)
            content.set_margin_end(10)

            icon = app.get_icon()
            image = (Gtk.Image.new_from_gicon(icon) if icon else
                     Gtk.Image.new_from_icon_name("application-x-executable"))
            image.set_pixel_size(32)
            content.append(image)

            text = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
            name = Gtk.Label(label=app.get_display_name())
            name.set_halign(Gtk.Align.START)
            name.set_xalign(0)
            text.append(name)
            description = app.get_description()
            if description:
                detail = Gtk.Label(label=description)
                detail.set_halign(Gtk.Align.START)
                detail.set_xalign(0)
                detail.set_ellipsize(3)  # Pango.EllipsizeMode.END
                detail.add_css_class("dim-label")
                text.append(detail)
            content.append(text)
            row.set_child(content)
            self.listbox.append(row)
            search_text = " ".join(filter(None, (app.get_display_name(), description))).casefold()
            self.rows.append((row, app, search_text))

        self.listbox.set_filter_func(self.matches_query)
        self.update_count()

        keys = Gtk.EventControllerKey()
        keys.connect("key-pressed", self.on_key_pressed)
        window.add_controller(keys)

        window.present()
        self.search.grab_focus()

    def matches_query(self, row):
        return any(item is row and self.query in text for item, _, text in self.rows)

    def on_search_changed(self, entry):
        self.query = entry.get_text().casefold().strip()
        self.listbox.invalidate_filter()
        self.update_count()

    def update_count(self):
        self.count.set_text(f"{sum(self.query in text for _, _, text in self.rows)} applications")

    def on_search_activate(self, _entry):
        for row, app, text in self.rows:
            if self.query in text:
                self.launch(app)
                return

    def on_row_activated(self, _listbox, selected):
        for row, app, _ in self.rows:
            if row is selected:
                self.launch(app)
                return

    def launch(self, app):
        try:
            app.launch([], Gdk.Display.get_default().get_app_launch_context())
        except Exception as error:
            print(f"Unable to launch {app.get_display_name()}: {error}", file=sys.stderr)
            return
        self.quit()

    def on_key_pressed(self, _controller, keyval, _keycode, _state):
        if keyval == Gdk.KEY_Escape:
            self.quit()
            return True
        return False


if __name__ == "__main__":
    if "--list" in sys.argv:
        for app in visible_apps():
            print(app.get_display_name())
    else:
        raise SystemExit(AppList().run(sys.argv))
