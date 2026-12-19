#!/bin/bash
# build.sh plan.json out.mp4
set -e
cd /tmp/tr
plan=$1; out=$2
python3 cut.py $plan game.mp4
GD=$(python3 -c "import json;p=json.load(open('$plan'));print(sum(s['n'] for s in p['segments'])/30)")
# Spielsound der Segmente
python3 - $plan <<'PY'
import json,sys,subprocess
p=json.load(open(sys.argv[1]))
ins=[];fl=[];k=0
for i,s in enumerate(p['segments']):
    ins+=['-i','/tmp/shots/%s/f.wav'%s['shot']]
    vol=0.0 if s.get('mute') else s.get('gvol',0.55)
    fl.append('[%d:a]atrim=start=%f:duration=%f,asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,volume=%f[a%d]'%(i,s['start']/30,s['n']/30,vol,i))
fl.append(''.join('[a%d]'%i for i in range(len(p['segments'])))+'concat=n=%d:v=0:a=1[g]'%len(p['segments']))
subprocess.run(['ffmpeg','-y','-loglevel','error']+ins+['-filter_complex',';'.join(fl),'-map','[g]','game.wav'],check=True)
PY
END=6.5
TOT=$(python3 -c "print($GD+$END)")
IMP=$(python3 -c "print(round(($GD+0.8-0.3)*1000))")
MOFF=$(python3 -c "print(42.25-($GD+0.8))")
BOX=$(python3 -c "import json;p=json.load(open('$plan'));print(round(p.get('box_sfx',0)*1000))")
ffmpeg -y -loglevel error -i game.mp4 -i end.mp4 -filter_complex "[0:v][1:v]concat=n=2:v=1:a=0[v]" -map "[v]" -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -r 30 video.mp4
ffmpeg -y -loglevel error -ss $MOFF -i musik1.mp3 -i game.wav -i sfx_impact.mp3 -i sfx_box.mp3 -filter_complex "\
[0:a]atrim=duration=$TOT,asetpts=PTS-STARTPTS,aresample=48000,volume=0.9,afade=t=in:d=0.15,afade=t=out:st=$(python3 -c "print($TOT-1.3)"):d=1.3[m];\
[1:a]apad=whole_dur=$TOT,volume=1.0[g];\
[2:a]adelay=$IMP|$IMP,aresample=48000,volume=1.1[i];\
[3:a]adelay=$BOX|$BOX,aresample=48000,volume=0.8[b];\
[m][g][i][b]amix=inputs=4:normalize=0:duration=first,alimiter=limit=0.95,loudnorm=I=-14:TP=-1.0[a]" -map "[a]" -ar 48000 audio.m4a
ffmpeg -y -loglevel error -i video.mp4 -i audio.m4a -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart $out
ffprobe -v error -show_entries format=duration -of csv=p=0 $out
