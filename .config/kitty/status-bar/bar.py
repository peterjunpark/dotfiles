#!/usr/bin/env python3
"""GPU-accelerated status bar for niri, rendered by `kitten panel`.

    bar.py                 # supervisor: one panel per connected output
    bar.py render OUTPUT   # draw the bar for a single niri output

Each panel runs its own renderer, so every output can show its own workspace state while
sharing the same system metrics. See panel.conf for the kitty-side styling.
"""

from __future__ import annotations

import fcntl
import glob
import json
import os
import queue
import re
import shutil
import signal
import subprocess
import sys
import threading
import time
import unicodedata
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
SELF = Path(__file__).resolve()
PANEL_CONF = HERE / "panel.conf"
LOCK_PATH = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "kitty-status-bar.lock"
KITTEN = shutil.which("kitten") or "kitten"

# nvimdefault palette, kept in sync with ~/.config/kitty/kitty.conf.
FG = (224, 226, 234)
DIM = (196, 198, 205)
MUTED = (155, 158, 164)
ACCENT = (140, 248, 247)
INFO = (166, 219, 255)
WARN = (252, 224, 148)
ERROR = (255, 192, 185)
BG1 = (44, 46, 51)
BG2 = (79, 82, 88)

RAMPS = "\u2581\u2582\u2583\u2584\u2585\u2586\u2587\u2588"
RESET = "\x1b[0m"
HIDE_CURSOR = "\x1b[?25l"
SHOW_CURSOR = "\x1b[?25h"
NO_WRAP = "\x1b[?7l"
WRAP = "\x1b[?7h"

COLOR_RANK = {MUTED: 0, DIM: 1, INFO: 1, WARN: 2, ERROR: 3}


# --------------------------------------------------------------------------- #
# helpers
# --------------------------------------------------------------------------- #

def sgr(fg=None, bg=None, bold=False):
    attrs = []
    if bold:
        attrs.append("1")
    if fg:
        attrs.append(f"38;2;{fg[0]};{fg[1]};{fg[2]}")
    if bg:
        attrs.append(f"48;2;{bg[0]};{bg[1]};{bg[2]}")
    return f"\x1b[{';'.join(attrs)}m" if attrs else ""


def run(cmd, timeout=1.5):
    try:
        return subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
            stdin=subprocess.DEVNULL,
        ).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def niri_json(*args):
    raw = run(["niri", "msg", "--json", *args])
    try:
        return json.loads(raw)
    except (TypeError, ValueError):
        return None


def read_text(path):
    try:
        return Path(path).read_text(encoding="utf-8", errors="replace").strip()
    except OSError:
        return ""


def read_int(path):
    try:
        return int(Path(path).read_text(encoding="ascii").strip().split()[0])
    except (OSError, ValueError):
        return None


def clean(text):
    if not text:
        return ""
    text = str(text).replace("\n", " ").replace("\r", " ").replace("\t", " ")
    text = "".join(ch if ch >= " " and ch != "\x7f" else " " for ch in text)
    return " ".join(text.split())


def char_width(ch):
    if ch in "\ufe0e\ufe0f\u200d":
        return 0
    if unicodedata.combining(ch):
        return 0
    return 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1


def text_width(text):
    return sum(char_width(ch) for ch in text)


def truncate(text, max_width):
    if max_width <= 0:
        return ""
    if text_width(text) <= max_width:
        return text
    out = []
    used = 0
    for ch in text:
        width = char_width(ch)
        if used + width > max_width - 1:
            break
        out.append(ch)
        used += width
    return "".join(out) + "\u2026"


def parts_width(parts):
    return sum(text_width(text) for text, _ in parts)


def render_parts(parts):
    return "".join(style + text + RESET if style else text for text, style in parts)


def worse(a, b):
    return a if COLOR_RANK.get(a, 0) >= COLOR_RANK.get(b, 0) else b


def load_color(percent):
    if percent is None:
        return MUTED
    if percent >= 95:
        return ERROR
    if percent >= 80:
        return WARN
    return DIM


def temp_color(celsius):
    if celsius is None:
        return MUTED
    if celsius >= 85:
        return ERROR
    if celsius >= 70:
        return WARN
    return DIM


def cpu_times():
    try:
        with open("/proc/stat", "r", encoding="ascii") as handle:
            fields = handle.readline().split()
        values = [int(value) for value in fields[1:]]
    except (OSError, ValueError):
        return None
    if len(values) < 4:
        return None
    idle = values[3] + (values[4] if len(values) > 4 else 0)
    return sum(values), idle


def hwmons_named(name):
    for path in glob.glob("/sys/class/hwmon/hwmon*"):
        hwmon = Path(path)
        if read_text(hwmon / "name") == name:
            yield hwmon


def gpu_hwmon():
    """The amdgpu hwmon device belonging to card0 (the discrete GPU)."""
    try:
        target = Path("/sys/class/drm/card0/device").resolve()
    except OSError:
        target = None
    fallback = None
    for hwmon in hwmons_named("amdgpu"):
        if fallback is None:
            fallback = hwmon
        try:
            if target is not None and (hwmon / "device").resolve() == target:
                return hwmon
        except OSError:
            pass
    return fallback


# MPRIS
def gvariant_unescape(text):
    out = []
    index = 0
    while index < len(text):
        char = text[index]
        if char != "\\" or index + 1 >= len(text):
            out.append(char)
            index += 1
            continue
        escaped = text[index + 1]
        if escaped == "u" and index + 5 < len(text):
            try:
                out.append(chr(int(text[index + 2:index + 6], 16)))
                index += 6
                continue
            except ValueError:
                pass
        out.append(
            {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", "'": "'", '"': '"'}.get(
                escaped, escaped
            )
        )
        index += 2
    return "".join(out)


def gvariant_string(text, key):
    match = re.search(rf"'{re.escape(key)}':\s*<'((?:\\.|[^'])*)'>", text)
    return gvariant_unescape(match.group(1)) if match else ""


def gvariant_strings(text, key):
    match = re.search(rf"'{re.escape(key)}':\s*<\[(.*?)\]>", text, re.DOTALL)
    if not match:
        return []
    return [
        gvariant_unescape(value)
        for value in re.findall(r"'((?:\\.|[^'])*)'", match.group(1))
    ]


def mpris_players():
    output = run(
        [
            "gdbus",
            "call",
            "--session",
            "--dest", "org.freedesktop.DBus",
            "--object-path", "/org/freedesktop/DBus",
            "--method", "org.freedesktop.DBus.ListNames",
        ],
        timeout=1.5,
    )
    return re.findall(r"org\.mpris\.MediaPlayer2\.[A-Za-z0-9_.-]+", output)



# --------------------------------------------------------------------------- #
# bar state + rendering
# --------------------------------------------------------------------------- #

class Bar:
    def __init__(self, output):
        self.output = output
        self.workspaces = []
        self.focused = None
        self.media = None
        self.cpu = None
        self.mem = None
        self.cpu_temp = None
        self.gpu_load = None
        self.gpu_temp = None
        self.volume = None
        self.muted = False
        self.net = {"kind": "off"}

        self.prev_cpu = cpu_times()
        self.cpu_hwmon = next(hwmons_named("k10temp"), None)
        self.gpu_hwmon = gpu_hwmon()
        self.gpu_busy = Path("/sys/class/drm/card0/device/gpu_busy_percent")

        self.intervals = {
            "cpu": 1.0,
            "mem": 2.0,
            "thermal": 2.0,
            "volume": 1.0,
            "network": 5.0,
            "media": 2.0,
        }
        self.next_sample = {}

    def prime(self):
        self.prev_cpu = cpu_times()
        self.sample_mem()
        self.sample_thermal()
        self.sample_volume()
        self.sample_network()
        self.sample_media()
        now = time.monotonic()
        for name, interval in self.intervals.items():
            self.next_sample[name] = now + interval

    def sample_due(self, now):
        for name, interval in self.intervals.items():
            if now >= self.next_sample.get(name, 0.0):
                getattr(self, "sample_" + name)()
                self.next_sample[name] = now + interval

    def refresh_state(self):
        workspaces = niri_json("workspaces")
        if isinstance(workspaces, list):
            self.workspaces = workspaces
        focused = niri_json("focused-window")
        self.focused = focused if isinstance(focused, dict) else None

    def sample_cpu(self):
        current = cpu_times()
        if current is None:
            return
        if self.prev_cpu is not None:
            total = current[0] - self.prev_cpu[0]
            idle = current[1] - self.prev_cpu[1]
            if total > 0:
                self.cpu = max(0, min(100, round(100.0 * (1.0 - idle / total))))
        self.prev_cpu = current

    def sample_mem(self):
        info = {}
        try:
            with open("/proc/meminfo", "r", encoding="ascii") as handle:
                for line in handle:
                    key, value = line.split(":", 1)
                    info[key] = int(value.split()[0])
        except (OSError, ValueError):
            return
        total = info.get("MemTotal")
        available = info.get("MemAvailable")
        if total and available is not None:
            self.mem = max(0, min(100, round(100.0 * (1.0 - available / total))))

    def sample_thermal(self):
        if self.cpu_hwmon is not None:
            value = read_int(self.cpu_hwmon / "temp1_input")
            self.cpu_temp = value // 1000 if value is not None else None
        if self.gpu_hwmon is not None:
            value = read_int(self.gpu_hwmon / "temp1_input")
            self.gpu_temp = value // 1000 if value is not None else None
        self.gpu_load = read_int(self.gpu_busy)

    def sample_volume(self):
        output = run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"], timeout=1.0)
        match = re.search(r"Volume:\s*([0-9]+(?:\.[0-9]+)?)", output)
        self.muted = "[MUTED]" in output
        self.volume = float(match.group(1)) if match else None

    def sample_network(self):
        try:
            names = sorted(os.listdir("/sys/class/net"))
        except OSError:
            self.net = {"kind": "off"}
            return
        wireless = []
        for name in names:
            if name == "lo" or name.startswith(
                ("docker", "veth", "br-", "virbr", "tun", "tap", "wg")
            ):
                continue
            state = read_text(f"/sys/class/net/{name}/operstate")
            if name.startswith(("en", "eth")):
                if state == "up":
                    self.net = {"kind": "eth"}
                    return
            elif name.startswith("wl") and state == "up":
                wireless.append(name)
        for name in wireless:
            output = run(["iw", "dev", name, "link"], timeout=2.0)
            ssid = re.search(r"^\s*SSID:\s*(.+)$", output, re.MULTILINE)
            signal = re.search(r"^\s*signal:\s*(-?\d+)\s*dBm", output, re.MULTILINE)
            if ssid is None and signal is None:
                continue
            percent = None
            if signal is not None:
                percent = max(0, min(100, 2 * (int(signal.group(1)) + 100)))
            self.net = {
                "kind": "wifi",
                "ssid": clean(ssid.group(1)) if ssid is not None else "",
                "pct": percent,
            }
            return
        self.net = {"kind": "off"}

    def sample_media(self):
        chosen = None
        for player in mpris_players():
            output = run(
                [
                    "gdbus",
                    "call",
                    "--session",
                    "--dest", player,
                    "--object-path", "/org/mpris/MediaPlayer2",
                    "--method", "org.freedesktop.DBus.Properties.GetAll",
                    "org.mpris.MediaPlayer2.Player",
                ],
                timeout=2.0,
            )
            status = gvariant_string(output, "PlaybackStatus").lower()
            if status not in ("playing", "paused"):
                continue
            title = clean(gvariant_string(output, "xesam:title"))
            artists = gvariant_strings(output, "xesam:artist")
            if artists:
                artist = clean(", ".join(artists))
            else:
                artist = clean(gvariant_string(output, "xesam:artist"))
            if not (title or artist):
                continue
            candidate = {"status": status, "artist": artist, "title": title}
            if status == "playing":
                chosen = candidate
                break
            if chosen is None:
                chosen = candidate
        self.media = chosen

    # -- rendering ---------------------------------------------------------

    def workspace_parts(self):
        # niri always keeps an empty workspace at the end of each output. Hide
        # empty, inactive workspaces, but keep the active one (so the bar still
        # reflects where you are when you switch to it) and any urgent one.
        workspaces = sorted(
            (
                workspace
                for workspace in self.workspaces
                if workspace.get("output") == self.output
                and (
                    workspace.get("is_active")
                    or workspace.get("is_urgent")
                    or workspace.get("active_window_id") is not None
                )
            ),
            key=lambda workspace: workspace.get("idx") or 0,
        )
        parts = []
        for workspace in workspaces:
            label = truncate(clean(workspace.get("name") or workspace.get("idx") or "?"), 24)
            if workspace.get("is_urgent"):
                style = sgr(fg=ERROR, bg=BG1, bold=True)
            elif workspace.get("is_focused"):
                style = sgr(fg=ACCENT, bg=BG1, bold=True)
            elif workspace.get("is_active"):
                style = sgr(fg=FG, bg=BG1)
            else:
                style = sgr(fg=MUTED)
            if parts:
                parts.append((" ", ""))
            parts.append((f" {label} ", style))
        return parts

    def focused_title(self):
        focused = self.focused
        if not isinstance(focused, dict):
            return ""
        workspace_id = focused.get("workspace_id")
        if workspace_id is None:
            return ""
        if not any(
            workspace.get("id") == workspace_id and workspace.get("output") == self.output
            for workspace in self.workspaces
        ):
            return ""
        return clean(focused.get("title") or focused.get("app_id") or "")

    def right_parts(self, drop=frozenset()):
        parts = []

        def add(text, color):
            if not text:
                return
            if parts:
                parts.append((" \u2502 ", sgr(fg=BG2)))
            parts.append((text, sgr(fg=color)))

        if "media" not in drop and self.media is not None:
            media = self.media
            label = media["title"]
            if media["artist"]:
                label = f"{label} \u2014 {media['artist']}" if label else media["artist"]
            label = truncate(label, 44)
            if label:
                add("\u266a " + label, FG if media["status"] == "playing" else MUTED)

        if self.volume is not None:
            if self.muted:
                add("mute", MUTED)
            else:
                percent = round(self.volume * 100)
                index = max(0, min(len(RAMPS) - 1, int(percent / (100 / len(RAMPS)))))
                add(f"{RAMPS[index]} {percent}%", DIM)

        cpu_text = "cpu --" if self.cpu is None else f"cpu {self.cpu}%"
        cpu_color = load_color(self.cpu)
        if self.cpu_temp is not None:
            cpu_text += f" {self.cpu_temp}\u00b0C"
            cpu_color = worse(cpu_color, temp_color(self.cpu_temp))
        add(cpu_text, cpu_color)

        if "mem" not in drop:
            add("mem --" if self.mem is None else f"mem {self.mem}%", load_color(self.mem))

        if "gpu" not in drop and (self.gpu_load is not None or self.gpu_temp is not None):
            bits = []
            if self.gpu_load is not None:
                bits.append(f"{self.gpu_load}%")
            if self.gpu_temp is not None:
                bits.append(f"{self.gpu_temp}\u00b0C")
            add(
                "gpu " + " ".join(bits),
                worse(load_color(self.gpu_load), temp_color(self.gpu_temp)),
            )

        net = self.net
        if net["kind"] == "wifi":
            label = "wifi"
            if net.get("ssid"):
                label += " " + truncate(net["ssid"], 22)
            if net.get("pct") is not None:
                label += f" {net['pct']}%"
            add(label, DIM)
        elif net["kind"] == "eth":
            add("eth", DIM)
        else:
            add("off", MUTED)

        now = datetime.now()
        if parts:
            parts.append((" \u2502 ", sgr(fg=BG2)))
        parts.append((now.strftime("%a %e %b"), sgr(fg=MUTED)))
        parts.append((" ", ""))
        parts.append((now.strftime("%H:%M"), sgr(fg=ACCENT)))
        return parts


def compose(width, bar):
    workspaces = bar.workspace_parts()
    workspaces_width = parts_width(workspaces)
    title = bar.focused_title()

    drops = (
        frozenset(),
        frozenset({"media"}),
        frozenset({"media", "gpu"}),
        frozenset({"media", "gpu", "mem"}),
    )
    for drop in drops:
        right = bar.right_parts(drop)
        right_width = parts_width(right)
        room = width - right_width - 1
        if room < workspaces_width + 2:
            continue
        left = list(workspaces)
        title_room = room - workspaces_width - 2
        if title and title_room > 6:
            left.append(("  ", ""))
            left.append((truncate(title, min(title_room, 60)), sgr(fg=MUTED)))
        left_width = parts_width(left)
        padding = width - left_width - right_width
        if padding >= 1:
            return render_parts(left) + " " * padding + render_parts(right)

    # Degenerate narrow terminal: keep the clock and whatever fits.
    right = bar.right_parts(frozenset({"media", "gpu", "mem"}))
    right_width = parts_width(right)
    room = max(0, width - right_width - 1)
    left = []
    for part in workspaces:
        if parts_width(left + [part]) > room:
            break
        left.append(part)
    left_width = parts_width(left)
    padding = max(1, width - left_width - right_width)
    return render_parts(left) + " " * padding + render_parts(right)


# --------------------------------------------------------------------------- #
# renderer
# --------------------------------------------------------------------------- #

def term_width():
    try:
        return max(20, os.get_terminal_size(sys.stdout.fileno()).columns)
    except OSError:
        return 120


def read_niri_events(stream, events):
    try:
        for line in stream.stdout:
            events.put(("niri", line))
    finally:
        events.put(("niri", None))


def read_pactl_events(stream, events):
    # Sink changes give us near-instant volume feedback. Everything else in
    # pactl's stream is client churn caused by wpctl itself, which would only
    # cause redundant queries.
    try:
        for line in stream.stdout:
            if " on sink #" in line or " on server" in line:
                events.put(("volume", None))
    except (OSError, ValueError):
        pass


def render(output):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except (AttributeError, ValueError):
        pass

    def stop(*_):
        sys.exit(0)

    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(sig, stop)

    bar = Bar(output)
    bar.refresh_state()
    bar.prime()

    events = queue.Queue()
    stream = subprocess.Popen(
        ["niri", "msg", "--json", "event-stream"],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )
    threading.Thread(target=read_niri_events, args=(stream, events), daemon=True).start()

    try:
        volume_stream = subprocess.Popen(
            ["pactl", "subscribe"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            encoding="utf-8",
            errors="replace",
            bufsize=1,
        )
    except OSError:
        volume_stream = None
    if volume_stream is not None:
        threading.Thread(
            target=read_pactl_events, args=(volume_stream, events), daemon=True
        ).start()

    stdout = sys.stdout
    stdout.write(NO_WRAP + HIDE_CURSOR + "\x1b[2J")
    stdout.flush()

    last_line = None
    try:
        while True:
            try:
                kind, payload = events.get(timeout=0.25)
            except queue.Empty:
                kind, payload = "", None
            if kind == "niri":
                if payload is None:
                    break
                bar.refresh_state()
            elif kind == "volume":
                bar.sample_volume()
                bar.next_sample["volume"] = (
                    time.monotonic() + bar.intervals["volume"]
                )
            bar.sample_due(time.monotonic())
            line = compose(term_width(), bar)
            if line != last_line:
                stdout.write("\x1b[H" + line + "\x1b[K")
                stdout.flush()
                last_line = line
    except (BrokenPipeError, KeyboardInterrupt):
        pass
    finally:
        for proc in (stream, volume_stream):
            if proc is None:
                continue
            try:
                proc.terminate()
            except OSError:
                pass
        try:
            stdout.write(RESET + WRAP + SHOW_CURSOR)
            stdout.flush()
        except (OSError, ValueError):
            pass
    return 0


# --------------------------------------------------------------------------- #
# supervisor
# --------------------------------------------------------------------------- #

def panel_cmd(output):
    return [
        KITTEN,
        "panel",
        "--config", str(PANEL_CONF),
        "--edge=top",
        "--layer=top",
        "--lines=1",
        f"--output-name={output}",
        "--app-id=kitty-bar",
        "--focus-policy=not-allowed",
        sys.executable,
        str(SELF),
        "render",
        output,
    ]


def list_outputs():
    raw = run(["niri", "msg", "--json", "outputs"])
    try:
        data = json.loads(raw)
    except (TypeError, ValueError):
        return None
    return sorted(data) if isinstance(data, dict) else None


def terminate(proc):
    if proc.poll() is not None:
        return
    try:
        proc.terminate()
    except OSError:
        return
    try:
        proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        try:
            proc.kill()
            proc.wait(timeout=2)
        except (OSError, subprocess.TimeoutExpired):
            pass


def supervise():
    try:
        lock = open(LOCK_PATH, "w", encoding="ascii")
    except OSError as error:
        print(f"status bar: cannot open lock {LOCK_PATH}: {error}", file=sys.stderr)
        return 1
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        print("status bar: supervisor already running", file=sys.stderr)
        return 0
    lock.write(f"{os.getpid()}\n")
    lock.flush()

    children = {}
    started = {}
    failures = {}
    retry_at = {}
    stopping = False

    def stop(*_):
        nonlocal stopping
        stopping = True

    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(sig, stop)

    last_report = None
    try:
        while not stopping:
            outputs = list_outputs()
            if outputs is None:
                time.sleep(2)
                continue
            now = time.monotonic()
            if outputs != last_report:
                print(f"status bar: outputs {outputs}", file=sys.stderr, flush=True)
                last_report = outputs

            for output in outputs:
                proc = children.get(output)
                if proc is not None and proc.poll() is None:
                    continue
                if proc is not None:
                    lifetime = now - started.get(output, now)
                    if lifetime > 20:
                        failures[output] = 0
                    failures[output] = failures.get(output, 0) + 1
                    delay = min(30, 2 ** min(failures[output], 4))
                    retry_at[output] = now + delay
                    print(
                        f"status bar: panel for {output} exited "
                        f"({proc.returncode}), retry in {delay}s",
                        file=sys.stderr,
                        flush=True,
                    )
                    children.pop(output, None)
                if now < retry_at.get(output, 0):
                    continue
                try:
                    children[output] = subprocess.Popen(
                        panel_cmd(output),
                        stdin=subprocess.DEVNULL,
                        stdout=subprocess.DEVNULL,
                        stderr=None,
                    )
                    started[output] = now
                except OSError as error:
                    retry_at[output] = now + 5
                    print(
                        f"status bar: cannot start panel for {output}: {error}",
                        file=sys.stderr,
                        flush=True,
                    )

            for output in list(children):
                if output not in outputs:
                    print(
                        f"status bar: output {output} gone, closing panel",
                        file=sys.stderr,
                        flush=True,
                    )
                    terminate(children.pop(output))
                    started.pop(output, None)
                    failures.pop(output, None)
                    retry_at.pop(output, None)

            time.sleep(2)
    finally:
        for proc in children.values():
            terminate(proc)
        lock.close()
    return 0


def main(argv):
    if len(argv) >= 2 and argv[1] == "render":
        if len(argv) < 3:
            print("usage: bar.py render OUTPUT", file=sys.stderr)
            return 2
        return render(argv[2])
    if len(argv) == 1 or argv[1] == "supervise":
        return supervise()
    print("usage: bar.py [supervise | render OUTPUT]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
