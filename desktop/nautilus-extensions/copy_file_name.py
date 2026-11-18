# Adds "Copy File Name" to the Nautilus (GNOME Files) context menu.
# Multiple selected files are copied as newline-separated names.
#
# Install:
#   sudo apt install python3-nautilus        # Fedora: nautilus-python
#   mkdir -p ~/.local/share/nautilus-python/extensions
#   cp copy_file_name.py ~/.local/share/nautilus-python/extensions/
#   nautilus -q

import gi

gi.require_version("Gdk", "4.0")
from gi.repository import Nautilus, GObject, Gdk


def copy_to_clipboard(_menu, text):
    Gdk.Display.get_default().get_clipboard().set(text)


def make_item(name, label, files):
    text = "\n".join(f.get_name() for f in files)
    item = Nautilus.MenuItem(name=name, label=label, icon="edit-copy-symbolic")
    item.connect("activate", copy_to_clipboard, text)
    return item


class CopyFileNameMenuProvider(GObject.GObject, Nautilus.MenuProvider):
    def get_file_items(self, files):
        if not files:
            return []
        label = "Copy Name" if len(files) == 1 else "Copy Names"
        return [make_item("CopyFileName::files", label, files)]

    def get_background_items(self, folder):
        return [make_item("CopyFileName::folder", "Copy Name", [folder])]
