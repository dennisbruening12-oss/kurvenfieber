#!/bin/bash
# build_voice.sh plan.json voice.wav out.mp4  (Filmlook + Stimme, Musik geduckt)
set -e
cd /tmp/tr
plan=$1; voice=$2; out=$3
python3 cut.py $plan game.mp4
GD=$(python3 -c "import json;p=json.load(open('$plan'));print(sum(s['n'] for s in p['segments'])/30)")
sed -n '/^python3 - \$plan <<.PY.$/,/^PY$/p' build.sh > /tmp/tr/_ga.sh
bash /tmp/tr/_ga.sh $plan 2>/dev/null || python3 - $plan < <(sed -n '/^import json,sys,subprocess$/,/^subprocess.run/p' build.sh)
END=6.5
TOT=$(python3 -c "print($GD+$END)")
IMP=$(python3 -c "print(round(($GD+0.8-0.3)*1000))")
MOFF=$(python3 -c "print(42.25-($GD+0.8))")
LOOK="eq=contrast=1.07:saturation=1.15:gamma=0.97,vignette=angle=PI/4.5,noise=alls=7:allf=t+u,unsharp=5:5:0.3"
ffmpeg -y -loglevel error -i game.mp4 -i end.mp4 -filter_complex "[0:v]$LOOK,format=yuv420p[g];[1:v]noise=alls=4:allf=t+u,format=yuv420p[e];[g][e]concat=n=2:v=1:a=0[v]" -map "[v]" -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -r 30 video.mp4
ffmpeg -y -loglevel error -ss $MOFF -i musik1.mp3 -i game.wav -i sfx_impact.mp3 -i $voice -filter_complex "\
[3:a]aresample=48000,asplit=2[vo][sc];\
[0:a]atrim=duration=$TOT,asetpts=PTS-STARTPTS,aresample=48000,volume=0.75,afade=t=in:d=0.15,afade=t=out:st=$(python3 -c "print($TOT-1.3)"):d=1.3[m0];\
[1:a]apad=whole_dur=$TOT,volume=0.8[g];\
[m0][g]amix=inputs=2:normalize=0:duration=first[bed];\
[bed][sc]sidechaincompress=threshold=0.03:ratio=8:attack=15:release=350:makeup=1[duck];\
[2:a]adelay=$IMP|$IMP,aresample=48000,volume=0.7[i];\
[vo]volume=1.9[v];\
[duck][i][v]amix=inputs=3:normalize=0:duration=first,alimiter=limit=0.95,loudnorm=I=-14:TP=-1.0[a]" -map "[a]" -ar 48000 audio.m4a
ffmpeg -y -loglevel error -i video.mp4 -i audio.m4a -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart $out
ffprobe -v error -show_entries format=duration -of csv=p=0 $out
