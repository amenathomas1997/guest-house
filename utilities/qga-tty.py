#!/usr/bin/env python3
"""
qga-tty.py v3 - a real pty in a QEMU guest, carried by qemu-guest-agent.

  python3 qga-tty.py                  attach to a live session, else spawn one
  python3 qga-tty.py --new            kill any live session, start fresh
  python3 qga-tty.py --user alice     login shell as that user
  python3 qga-tty.py --install-python allow apt/dnf/apk to install python3
  python3 qga-tty.py --detach         kill the client only, session survives
  Ctrl-]                              quit (Ctrl-C goes to the guest)

The session lives in the guest. Killing this client does not kill it.
"""
import argparse
import base64
import hashlib
import os
import random
import select
import signal
import socket
import sys
import termios
import time
import tty
import json

VERSION = "3"
SENTINEL = b"\x18QGA-TTY-EXIT\x18"
QUIT_BYTE = 0x1D
POLL_BUSY, POLL_IDLE = 0.005, 0.030
QUIET = float(os.environ.get("QGA_TTY_QUIET", "0.06"))
VM_ROOT = os.environ.get("QGA_TTY_ROOT", "/tmp/avm-%d" % os.getuid())
VMDIR_DEFAULT = os.environ.get("QGA_TTY_VMDIR", "")

# --------------------------------------------------------------------------
# guest half. positional argv: dir user shell term
# --------------------------------------------------------------------------
HELPER = r'''#!/usr/bin/env python3
"""Guest half of qga-tty: owns the pty, speaks through ordinary files."""
import fcntl, os, pty, select, signal, struct, sys, termios

CHUNK = 65536
EXIT = b"\x18QGA-TTY-EXIT\x18"
_d, _user, _shell, _term = (list(sys.argv) + ["", "", "", ""])[1:5]
_d = _d or "/run/qga-tty"
_shell = _shell or "/bin/sh"
_term = _term or "xterm-256color"
IN, OUT, WIN = _d + ".in", _d + ".out", _d + ".win"
PID, ERR = _d + ".pid", _d + ".err"

def winsize(fallback):
    try:
        a, b = open(WIN).read().split()
        return int(a), int(b)
    except Exception:
        return fallback

def apply_size(fd, rows, cols):
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))

rows, cols = winsize((24, 80))

pid, mfd = pty.fork()
if pid == 0:
    try:
        os.environ["TERM"] = _term
        if _user:
            os.execvp("su", ["su", "-", _user])
        os.execv(_shell, ["-" + os.path.basename(_shell)])
    finally:
        os._exit(127)

with open(PID, "w") as fh:
    fh.write(str(os.getpid()))
    fh.flush()

def _bye(signum, frame):
    try:
        os.kill(pid, signal.SIGHUP)
    except OSError:
        pass
    raise SystemExit(0)

signal.signal(signal.SIGTERM, _bye)
signal.signal(signal.SIGHUP, _bye)

os.set_blocking(mfd, False)
apply_size(mfd, rows, cols)

fin = os.open(IN, os.O_RDONLY | os.O_CREAT, 0o600)
fout = os.open(OUT, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o600)
in_off = os.lseek(fin, 0, os.SEEK_END)
win_seen = None
ended = ""

while not ended:
    try:
        if select.select([mfd], [], [], 0.02)[0]:
            try:
                data = os.read(mfd, CHUNK)
            except OSError:
                data = b""
            if data:
                os.write(fout, data)

        while True:
            chunk = os.pread(fin, CHUNK, in_off)
            if not chunk:
                break
            try:
                n = os.write(mfd, chunk)
            except OSError:
                break
            if n <= 0:
                break
            in_off += n
            if n < len(chunk):
                break

        try:
            mt = os.stat(WIN).st_mtime_ns
        except OSError:
            mt = win_seen
        if mt != win_seen:
            win_seen = mt
            new = winsize((rows, cols))
            if new != (rows, cols):
                rows, cols = new
                apply_size(mfd, rows, cols)
                os.kill(pid, signal.SIGWINCH)

        if os.waitpid(pid, os.WNOHANG)[0] == pid:
            ended = "shell exited"
    except OSError:
        ended = "pty closed"

try:
    os.write(fout, ("\r\n[qga-tty: %s]\r\n" % ended).encode())
    os.write(fout, EXIT)
    os.fsync(fout)
except OSError:
    pass
'''


class GuestError(RuntimeError):
    pass


class SessionEnded(Exception):
    pass


def shq(s):
    return "'" + str(s).replace("'", "'\\''") + "'"


# --------------------------------------------------------------------------
# wire
# --------------------------------------------------------------------------
class Wire:
    def __init__(self, path, qmp, timeout=3.0):
        self.path, self.qmp, self.n, self.buf = path, qmp, 0, b""
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.connect(path)
        self.sock.settimeout(timeout)

    def _fill(self):
        try:
            data = self.sock.recv(262144)
        except socket.timeout:
            raise GuestError("timeout on %s" % os.path.basename(self.path))
        if not data:
            raise GuestError("EOF on %s" % os.path.basename(self.path))
        self.buf += data

    def _line(self):
        while b"\n" not in self.buf:
            self._fill()
        line, self.buf = self.buf.split(b"\n", 1)
        return line

    def handshake(self):
        if self.qmp:
            greet = json.loads(self._line().strip() or b"{}")
            if "QMP" not in greet:
                raise GuestError("no QMP greeting")
            self.call("qmp_capabilities")
        want = random.getrandbits(64)
        req = {"execute": "guest-sync-delimited", "arguments": {"id": want}}
        self.sock.sendall(b"\xff" + json.dumps(req).encode() + b"\n")
        while True:
            while b"\xff" not in self.buf:
                self._fill()
            self.buf = self.buf[self.buf.index(b"\xff") + 1:]
            line = self._line().strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except ValueError:
                continue
            if msg.get("return") == want:
                return self

    def call(self, execute, arguments=None):
        self.n += 1
        msg = {"execute": execute, "id": self.n}
        if arguments is not None:
            msg["arguments"] = arguments
        self.sock.sendall(json.dumps(msg).encode() + b"\n")
        while True:
            line = self._line().strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except ValueError:
                continue
            if "event" in msg:
                continue
            if self.qmp and msg.get("id") != self.n:
                continue
            if "error" in msg:
                raise GuestError(msg["error"].get("desc", "unknown error"))
            return msg["return"]

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass


def _sockets_in(target):
    """[(path, is_qmp)] for a vmdir, or for a single .sock path."""
    if os.path.isfile(target):
        return [(target, "qmp" in os.path.basename(target))]
    out = []
    for name, qmp in (("qga.sock", False), ("qmp2.sock", True)):
        q = os.path.join(target, name)
        if os.path.exists(q):
            out.append((q, qmp))
    return out


def discover():
    """[(vmdir, [(sock, is_qmp)])] for every VM under VM_ROOT."""
    found = []
    try:
        names = sorted(os.listdir(VM_ROOT))
    except OSError:
        return found
    for name in names:
        d = os.path.join(VM_ROOT, name)
        socks = _sockets_in(d)
        if socks:
            found.append((d, socks))
    return found


def format_candidates(cands):
    rows = []
    for d, socks in cands:
        rows.append("  %s  (%s)" % (d, ", ".join(
            os.path.basename(s) + (", qmp" if q else "") for s, q in socks)))
    return "\n".join(rows) or "  (no sockets found)"


def connect(target, tries=6, delay=0.4):
    if target:
        socks = _sockets_in(target)
        if not socks:
            raise SystemExit(
                "[qga-tty] no qga.sock or qmp2.sock at %s\n"
                "           python3 qga-tty.py --list shows what is available" % target)
        cands = [(os.path.dirname(os.path.abspath(target)), socks)]
    else:
        cands = discover()
        if not cands:
            raise SystemExit(
                "[qga-tty] no QGA sockets under %s\n"
                "           pass --vmdir DIR_OR_SOCK, or set QGA_TTY_VMDIR\n"
                "           (QGA_TTY_ROOT if Guest House stores VMs elsewhere)" % VM_ROOT)
        if len(cands) > 1:
            raise SystemExit(
                "[qga-tty] %d VMs found; choose one with --vmdir\n%s"
                % (len(cands), format_candidates(cands)))

    errs = []
    for _ in range(tries):
        for _, socks in cands:
            for path, qmp in socks:
                w = None
                try:
                    w = Wire(path, qmp)
                    w.handshake()
                    w.sock.settimeout(60.0)
                    print("[qga-tty] channel %s" % path, file=sys.stderr)
                    return w
                except Exception as e:
                    errs.append("%s: %s" % (os.path.basename(path), e))
                    if w is not None:
                        w.close()
        time.sleep(delay)
    raise SystemExit("[qga-tty] no usable channel after %d tries:\n%s"
                     % (tries, "\n".join("  " + e for e in errs[-4:])))


def run_capture(w, cmd, stdin_b64=None, timeout=120.0):
    args = {"path": "/bin/sh", "arg": ["-c", cmd], "capture-output": True}
    if stdin_b64:
        args["input-data"] = stdin_b64
    pid = w.call("guest-exec", args)["pid"]
    deadline = time.time() + timeout
    while True:
        st = w.call("guest-exec-status", {"pid": pid})
        if st.get("exited"):
            out = base64.b64decode(st.get("out-data") or "").decode("utf-8", "replace")
            err = base64.b64decode(st.get("err-data") or "").decode("utf-8", "replace")
            rc = st.get("exitcode")
            if st.get("signal"):
                err += "\n[signal %s]" % st["signal"]
                rc = -1 if rc is None else rc
            return rc, out, err
        if time.time() > deadline:
            raise GuestError("timed out running: %s" % cmd)
        time.sleep(0.05)


def exec_detached(w, cmd):
    # No capture-output: no pipe for a daemon to inherit, nothing to wait on.
    w.call("guest-exec", {"path": "/bin/sh", "arg": ["-c", cmd]})


# --------------------------------------------------------------------------
# guest inventory
# --------------------------------------------------------------------------
PROBE = r'''
echo "PY=$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)"
echo "SH=$(command -v bash 2>/dev/null || command -v sh 2>/dev/null || true)"
echo "SETSID=$(command -v setsid 2>/dev/null || true)"
echo "SU=$(command -v su 2>/dev/null || true)"
for d in /run /var/run /tmp; do
  if [ -d "$d" ] && [ -w "$d" ]; then echo "RUNDIR=$d/qga-tty"; break; fi
done
PY=$(command -v python3 2>/dev/null || command -v python 2>/dev/null || true)
if [ -n "$PY" ]; then
  echo "PYOK=$($PY -c 'import pty,termios,fcntl,select,struct,signal;print(1)' 2>/dev/null || echo 0)"
  echo "PYVER=$($PY -c 'import sys;print("%d.%d"%sys.version_info[:2])' 2>/dev/null || echo 0)"
else
  echo "PYOK=0"
  echo "PYVER=0"
fi
'''

INSTALL_PY = r'''
ok=0
if command -v apt-get >/dev/null 2>&1; then
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends python3 >>/tmp/qga-install.log 2>&1 && ok=1
elif command -v dnf >/dev/null 2>&1; then
  dnf install -y python3 >>/tmp/qga-install.log 2>&1 && ok=1
elif command -v yum >/dev/null 2>&1; then
  yum install -y python3 >>/tmp/qga-install.log 2>&1 && ok=1
elif command -v zypper >/dev/null 2>&1; then
  zypper -n install python3 >>/tmp/qga-install.log 2>&1 && ok=1
elif command -v apk >/dev/null 2>&1; then
  apk add --no-cache python3 >>/tmp/qga-install.log 2>&1 && ok=1
elif command -v pacman >/dev/null 2>&1; then
  pacman -S --noconfirm python >>/tmp/qga-install.log 2>&1 && ok=1
fi
[ "$ok" = 1 ] && [ -n "$(command -v python3 2>/dev/null || command -v python 2>/dev/null)" ] && echo INSTALLED || echo NOINSTALL
'''


def probe(w):
    rc, out, err = run_capture(w, PROBE)
    env = {}
    for line in out.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            env[k.strip()] = v.strip()
    return env


def ensure_python(w, env, allow_install):
    if env.get("PYOK") == "1" and env.get("PY"):
        return env
    if not allow_install:
        raise SystemExit(
            "[qga-tty] guest python3 is missing or lacks pty/termios (%s).\n"
            "           rerun with --install-python to fetch it"
            % ("none found" if not env.get("PY") else "found %s, PYOK=0" % env["PY"]))
    print("[qga-tty] installing python3 in guest (needs network)", file=sys.stderr)
    rc, out, err = run_capture(w, INSTALL_PY, timeout=600)
    if "INSTALLED" not in out:
        raise SystemExit("[qga-tty] install failed: %s%s\n%s"
                         % (out.strip(), err.strip(),
                            "see /tmp/qga-install.log in the guest"))
    env = probe(w)
    if env.get("PYOK") != "1":
        raise SystemExit("[qga-tty] python3 present but pty/termios missing; "
                         "install the full python3 stdlib package")
    return env


# --------------------------------------------------------------------------
# install / start / attach
# --------------------------------------------------------------------------
def helper_path():
    tag = hashlib.sha256((VERSION + HELPER).encode()).hexdigest()[:12]
    return "/usr/local/lib/qga-ttyd-%s.py" % tag


def install_helper(w, path):
    rc, out, err = run_capture(w, "test -s %s && wc -c < %s || echo 0" % (shq(path), shq(path)))
    if out.strip().isdigit() and int(out.strip()) == len(HELPER.encode()):
        return False

    src = HELPER.encode()
    payload = base64.b64encode(src).decode()
    tmp = path + ".tmp"
    rc, out, err = run_capture(w, "umask 022; mkdir -p /usr/local/lib && : > %s" % shq(tmp))
    if rc != 0:
        raise SystemExit("[qga-tty] cannot create %s: %s%s" % (tmp, out, err))
    h = w.call("guest-file-open", {"path": tmp, "mode": "w"})
    written = 0
    try:
        for i in range(0, len(payload), 4096):
            chunk = payload[i:i + 4096]
            want = len(base64.b64decode(chunk))
            r = w.call("guest-file-write", {"handle": h, "buf-b64": chunk})
            if r.get("count", 0) != want:
                raise GuestError("short write at offset %d" % written)
            written += want
        w.call("guest-file-flush", {"handle": h})
    finally:
        w.call("guest-file-close", {"handle": h})

    rc, out, err = run_capture(w, (
        'mv -f {t} {p} && chmod 700 {p} && wc -c < {p} && '
        '{py} -c \'import py_compile,sys;'
        'py_compile.compile(sys.argv[1], cfile="/tmp/.qga-chk", doraise=True);'
        'print("COMPILES")\' {p}'
    ).format(t=shq(tmp), p=shq(path), py=shq(env_py)))
    if "COMPILES" not in out:
        raise SystemExit("[qga-tty] helper install failed: %s%s" % (out, err))
    return True


def session_state(w, d):
    cmd = (
        'p=$(cat {pid} 2>/dev/null); '
        'if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then '
        '  c=$(head -c 4096 /proc/$p/cmdline 2>/dev/null); '
        '  case "$c" in *qga-ttyd*) echo ALIVE ;; *) echo STALE ;; esac; '
        'else echo DEAD; fi'
    ).format(pid=shq(d + ".pid"))
    rc, out, err = run_capture(w, cmd)
    lines = out.strip().splitlines()
    return lines[-1] if lines else "DEAD"


def kill_session(w, d):
    run_capture(w, (
        'p=$(cat {pid} 2>/dev/null); [ -n "$p" ] && kill -TERM "$p" 2>/dev/null; '
        'sleep 0.2; [ -n "$p" ] && kill -KILL "$p" 2>/dev/null; '
        'rm -f {pid}; echo done'
    ).format(pid=shq(d + ".pid")))


def prepare_files(w, d):
    run_capture(w, (
        'rm -f {o} {i} {w} {e}; : > {o}; : > {i}; printf "24 80" > {w}; echo ok'
    ).format(o=shq(d + ".out"), i=shq(d + ".in"), w=shq(d + ".win"), e=shq(d + ".err")))


def start_helper(w, env, d, path, user, shell, term):
    parts = []
    if env.get("SETSID"):
        parts.append(shq(env["SETSID"]))
    parts += [shq(env["PY"]), shq(path), shq(d), shq(user), shq(shell), shq(term)]
    cmd = " ".join(parts) + " </dev/null >>%s 2>&1 & echo spawned" % shq(d + ".err")
    exec_detached(w, cmd)


def push_winsize(w, winpath, rows, cols):
    try:
        h = w.call("guest-file-open", {"path": winpath, "mode": "w"})
        try:
            w.call("guest-file-write", {"handle": h,
                   "buf-b64": base64.b64encode(("%d %d" % (rows, cols)).encode()).decode()})
            w.call("guest-file-flush", {"handle": h})
        finally:
            w.call("guest-file-close", {"handle": h})
    except GuestError:
        pass


def open_handles(w, d, to_end):
    h_out = w.call("guest-file-open", {"path": d + ".out", "mode": "r"})
    if to_end:
        try:
            w.call("guest-file-seek", {"handle": h_out, "offset": 0, "whence": 2})
        except GuestError:
            pass
    h_in = w.call("guest-file-open", {"path": d + ".in", "mode": "a"})
    return h_in, h_out


# --------------------------------------------------------------------------
# reader
# --------------------------------------------------------------------------
class Reader:
    def __init__(self):
        self.pending = b""

    @staticmethod
    def _partial(buf):
        for k in range(len(SENTINEL) - 1, 0, -1):
            if buf.endswith(SENTINEL[:k]):
                return k
        return 0

    def feed(self, w, handle):
        try:
            r = w.call("guest-file-read", {"handle": handle, "count": 65536})
        except GuestError as e:
            msg = str(e)
            if "failed to read" in msg or "EOF" in msg:
                return b""
            raise
        blob = r.get("buf-b64")
        if blob:
            self.pending += base64.b64decode(blob)
        i = self.pending.find(SENTINEL)
        if i >= 0:
            head, self.pending = self.pending[:i], b""
            if head:
                os.write(1, head)
            raise SessionEnded()
        hold = self._partial(self.pending)
        if hold:
            out, self.pending = self.pending[:-hold], self.pending[-hold:]
        else:
            out, self.pending = self.pending, b""
        return out

    def drain(self, w, handle, first, quiet=QUIET, cap=0.40):
        buf = first
        t0 = last = time.time()
        try:
            while True:
                now = time.time()
                if now - last >= quiet or now - t0 >= cap:
                    return buf
                more = self.feed(w, handle)
                if more:
                    buf += more
                    last = time.time()
                else:
                    time.sleep(0.004)
        except SessionEnded:
            if buf:
                os.write(1, buf)
            raise


def send_keys(w, handle, data):
    try:
        r = w.call("guest-file-write", {"handle": handle,
               "buf-b64": base64.b64encode(data).decode()})
    except GuestError as e:
        raise e
    if r.get("count", 0) != len(data):
        print("\r\n[qga-tty] short write %s/%d" % (r.get("count"), len(data)), file=sys.stderr)
    try:
        w.call("guest-file-flush", {"handle": handle})
    except GuestError:
        pass


# --------------------------------------------------------------------------
# main
# --------------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="interactive pty in a QEMU guest over QGA")
    ap.add_argument("--vmdir", default=VMDIR_DEFAULT)
    ap.add_argument("--list", action="store_true",
                    help="list VM socket directories and exit")
    ap.add_argument("--user", default="")
    ap.add_argument("--shell", default="")
    ap.add_argument("--term", default="")
    ap.add_argument("--new", action="store_true", help="replace any live session")
    ap.add_argument("--detach", action="store_true", help="leave the session running")
    ap.add_argument("--keep-helper", action="store_true", help="alias for --detach")
    ap.add_argument("--install-python", action="store_true")
    ap.add_argument("--status", action="store_true", help="report session state and exit")
    args = ap.parse_args()

    if args.list:
        print("root  %s" % VM_ROOT)
        print(format_candidates(discover()))
        return

    if not sys.stdin.isatty():
        raise SystemExit("[qga-tty] stdin is not a terminal")

    global env_py
    w = connect(args.vmdir)

    info = w.call("guest-info")
    have = {c["name"] for c in info.get("supported_commands", [])
            if c.get("enabled", True)}
    need = {"guest-exec", "guest-file-open", "guest-file-read",
            "guest-file-write", "guest-file-close", "guest-file-flush"}
    missing = sorted(need - have)
    if missing:
        raise SystemExit("[qga-tty] agent RPCs unavailable: %s\n"
                         "           on RHEL/SUSE check --allow-rpcs in the "
                         "qemu-guest-agent unit" % ", ".join(missing))

    env = probe(w)
    d = env.get("RUNDIR") or "/run/qga-tty"
    if args.status:
        print("python3  %s (ok=%s, %s)" % (env.get("PY"), env.get("PYOK"), env.get("PYVER")))
        print("shell    %s" % env.get("SH"))
        print("setsid   %s" % (env.get("SETSID") or "absent"))
        print("rundir   %s" % d)
        print("session  %s" % session_state(w, d))
        return

    env = ensure_python(w, env, args.install_python)
    env_py = env["PY"]
    shell = args.shell or env.get("SH") or "/bin/sh"
    term = args.term or os.environ.get("TERM") or "xterm-256color"
    if args.user and not env.get("SU"):
        raise SystemExit("[qga-tty] no su in guest; drop --user")

    path = helper_path()
    if install_helper(w, path):
        print("[qga-tty] helper installed (%d bytes) -> %s"
              % (len(HELPER.encode()), path), file=sys.stderr)

    state = session_state(w, d)
    spawned = False
    if state == "ALIVE" and not args.new:
        print("[qga-tty] attached to live session", file=sys.stderr)
    else:
        if state in ("ALIVE", "STALE"):
            kill_session(w, d)
        for attempt in (1, 2):
            prepare_files(w, d)
            start_helper(w, env, d, path, args.user, shell, term)
            h_in, h_out = open_handles(w, d, to_end=False)
            rd = Reader()
            got = b""
            deadline = time.time() + 4.0
            while time.time() < deadline:
                try:
                    got += rd.feed(w, h_out)
                except SessionEnded:
                    break
                if got:
                    break
                time.sleep(0.02)
            if got:
                spawned = True
                break
            try:
                w.call("guest-file-close", {"handle": h_in})
                w.call("guest-file-close", {"handle": h_out})
            except GuestError:
                pass
            rc, out, err = run_capture(w, "head -c 2000 %s 2>/dev/null" % shq(d + ".err"))
            print("[qga-tty] attempt %d produced no output%s"
                  % (attempt, ("; helper said:\n" + out.strip()) if out.strip() else ""),
                  file=sys.stderr)
            kill_session(w, d)
        else:
            raise SystemExit("[qga-tty] helper will not start; see messages above")
        os.write(1, rd.drain(w, h_out, got))
    if not spawned and state == "ALIVE" and not args.new:
        h_in, h_out = open_handles(w, d, to_end=True)
        rd = Reader()
    else:
        h_in, h_out = open_handles(w, d, to_end=False) if spawned else (h_in, h_out)

    fd = sys.stdin.fileno()
    size = os.get_terminal_size(fd)
    push_winsize(w, d + ".win", size.lines, size.columns)

    resized = [False]

    def on_winch(signum, frame):
        resized[0] = True

    def on_term(signum, frame):
        raise SystemExit(0)

    signal.signal(signal.SIGWINCH, on_winch)
    signal.signal(signal.SIGTERM, on_term)
    saved = termios.tcgetattr(fd)
    delay = POLL_IDLE
    reconnects = 5
    clean_exit = False

    try:
        tty.setraw(fd)
        while True:
            if resized[0]:
                resized[0] = False
                sz = os.get_terminal_size(fd)
                push_winsize(w, d + ".win", sz.lines, sz.columns)

            if select.select([fd], [], [], delay)[0]:
                data = os.read(fd, 8192)
                if not data:
                    break
                if QUIT_BYTE in data:
                    head = data.split(bytes([QUIT_BYTE]))[0]
                    if head:
                        send_keys(w, h_in, head)
                    break
                send_keys(w, h_in, data)

            chunk = rd.feed(w, h_out)
            if chunk:
                os.write(1, rd.drain(w, h_out, chunk))
                delay = POLL_BUSY
            else:
                delay = POLL_IDLE
    except SessionEnded:
        clean_exit = True
        sys.stderr.write("\r\n[qga-tty] session ended\r\n")
    except GuestError as e:
        if reconnects <= 0:
            sys.stderr.write("\r\n[qga-tty] %s (giving up)\r\n" % e)
        else:
            reconnects -= 1
            sys.stderr.write("\r\n[qga-tty] channel lost (%s); reconnecting\r\n" % e)
            w.close()
            try:
                w = connect(args.vmdir)
                h_in, h_out = open_handles(w, d, to_end=True)
                rd = Reader()
                sz = os.get_terminal_size(fd)
                push_winsize(w, d + ".win", sz.lines, sz.columns)
                sys.stderr.write("[qga-tty] reattached\r\n")
            except SystemExit:
                pass
    except KeyboardInterrupt:
        pass
    finally:
        signal.signal(signal.SIGWINCH, signal.SIG_DFL)
        signal.signal(signal.SIGTERM, signal.SIG_DFL)
        termios.tcsetattr(fd, termios.TCSADRAIN, saved)
        sys.stdout.write("\r\n")
        sys.stdout.flush()
        for h in (h_in, h_out):
            try:
                w.call("guest-file-close", {"handle": h})
            except Exception:
                pass
        if (clean_exit or args.detach or args.keep_helper):
            try:
                run_capture(w, "rm -f %s; echo ok" % shq(d + ".in"), timeout=10)
            except Exception:
                pass
        else:
            try:
                kill_session(w, d)
                run_capture(w, "rm -f %s.in %s.out %s.win %s.err %s; echo ok"
                            % ((shq(d),) * 5), timeout=10)
            except Exception:
                pass
        w.close()


env_py = "python3"

if __name__ == "__main__":
    main()
