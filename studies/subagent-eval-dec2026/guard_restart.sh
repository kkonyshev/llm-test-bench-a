#!/bin/sh
cd $(dirname $(readlink -f $0))
[ -s logs/thermal_guard.pid ] && kill $(cat logs/thermal_guard.pid) 2>/dev/null
setsid nohup python3 thermal_guard.py --cpu 90 --gpu 75 --nvme 65 > logs/thermal_guard.out 2>&1 < /dev/null &
echo $! > logs/thermal_guard.pid
