#!/bin/bash
# rec.sh OUTDIR FRAMES -- game args
out=$1; n=$2; shift 2
rm -rf $out; mkdir -p $out
export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json GALLIVM_PERF=no_aos_sampling LP_PERF=no_rast_linear
cd /home/user/kurvenfieber
timeout 7000 xvfb-run -a -s "-screen 0 1280x1920x24" godot --path . --windowed --write-movie $out/f.png --fixed-fps 30 --quit-after $n res://scenes/race.tscn -- --autopilot --bots=7 --trailer "$@" > $out.log 2>&1
grep -E "TRAILER|average|SCRIPT ERROR" $out.log
