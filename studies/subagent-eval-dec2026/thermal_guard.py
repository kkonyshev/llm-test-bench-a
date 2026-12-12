#!/usr/bin/env python3
"""Thermal guard for the benchmark runs on this host (P620): pause the Aider containers when it gets hot, resume when cool.
Rules (2026-12-03, from the user): pause at once if CPU Tctl >= 89 C (85 until 01:25), GPU >= 70 C or NVMe >= 60 C; stay paused at least
30 minutes, then resume only when all three are below their limits; repeat with the same rules.
Pausing = `docker pause` of every running aider-benchmark container: the request already on the server finishes, no new one
starts, so the load (and heat) drops within minutes; `docker unpause` continues exactly where it stopped.
Every check is appended to logs/thermal.log; every pause/resume to logs/thermal_events.log (the watcher reads it).
Usage: thermal_guard.py [--interval 30] [--min-pause 1800] [--cpu 89] [--gpu 70] [--nvme 60]"""
import argparse, json, os, re, subprocess, time

LIMITS = {"cpu": 89.0, "gpu": 70.0, "nvme": 60.0}   # P620 defaults; Fedora runs with --cpu 90 --gpu 75 --nvme 65
HERE = os.path.dirname(os.path.abspath(__file__))


def sh(cmd):
    return subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, universal_newlines=True).stdout


def temps():
    s = sh("sensors")
    cpu = re.search(r"^Tctl:\s*\+([\d.]+)", s, re.M)
    nvme = re.search(r"^Composite:\s*\+([\d.]+)", s, re.M)
    gpu = sh("nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits").split()
    return {"cpu": float(cpu.group(1)) if cpu else None, "gpu": float(gpu[0]) if gpu else None,
            "nvme": float(nvme.group(1)) if nvme else None}


def containers(state):
    return sh("docker ps -q --filter ancestor=aider-benchmark --filter status=%s" % state).split()


def log(name, rec):
    with open(os.path.join(HERE, "logs", name), "a") as f:
        f.write(json.dumps(rec) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--interval", type=int, default=30)
    ap.add_argument("--min-pause", type=int, default=1800)
    for k in LIMITS:
        ap.add_argument("--" + k, type=float, default=LIMITS[k])
    a = ap.parse_args()
    for k in LIMITS:
        LIMITS[k] = getattr(a, k)
    log("thermal_events.log", dict(ts=time.strftime("%Y-%m-%dT%H:%M:%S"), event="start", limits=LIMITS))
    paused_at = time.time() if containers("paused") else None   # a restarted guard keeps a pause it finds
    while True:
        t = temps()
        hot = [k for k, lim in LIMITS.items() if t.get(k) is not None and t[k] >= lim]
        now = time.strftime("%Y-%m-%dT%H:%M:%S")
        log("thermal.log", dict(ts=now, paused=paused_at is not None, **t))
        if paused_at is None and hot:
            ids = containers("running")
            if ids:
                sh("docker pause " + " ".join(ids))
                paused_at = time.time()
                log("thermal_events.log", dict(ts=now, event="pause", hot=hot, containers=len(ids), **t))
        elif paused_at is not None and time.time() - paused_at >= a.min_pause and not hot:
            ids = containers("paused")
            if ids:
                sh("docker unpause " + " ".join(ids))
            log("thermal_events.log", dict(ts=now, event="resume", paused_min=round((time.time() - paused_at) / 60), **t))
            paused_at = None
        time.sleep(a.interval)


if __name__ == "__main__":
    main()
