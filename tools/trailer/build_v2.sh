#!/bin/bash
# build_v2.sh plan.json voice.wav music.mp3 MOFF end.mp4 out.mp4
set -e
cd /tmp/tr
plan=$1; voice=$2; music=$3; MOFF=$4; endv=$5; out=$6
[ -n "$SKIPCUT" ] || python3 cut.py $plan game.mp4
GD=$(python3 -c "import json;p=json.load(open('$plan'));print(sum(s['n'] for s in p['segments'])/30)")
sed -n '/^python3 - \$plan <<.PY.$/,/^PY$/p' build.sh > /tmp/tr/_ga.sh
plan=$plan bash /tmp/tr/_ga.sh
ED=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $endv)
TOT=$(python3 -c "print($GD+$ED)")
IMP2=$(python3 -c "print(round(($GD+0.5)*1000))")
LOOK="eq=contrast=1.07:saturation=1.15:gamma=0.97,vignette=angle=PI/4.5,noise=alls=6:allf=t+u"
ffmpeg -y -loglevel error -i game.mp4 -i $endv -filter_complex "[0:v]$LOOK,format=yuv420p[g];[1:v]noise=alls=4:allf=t+u,format=yuv420p[e];[g][e]concat=n=2:v=1:a=0[v]" -map "[v]" -c:v libx264 -preset slow -crf 20 -maxrate 14M -bufsize 28M -pix_fmt yuv420p -r 30 video.mp4
ffmpeg -y -loglevel error -ss $MOFF -i $music -i game.wav -i sfx_impact.mp3 -i $voice -filter_complex "\
[3:a]aresample=48000,adelay=2200|2200,apad=whole_dur=$TOT,asplit=2[vo][sc];\
[0:a]atrim=duration=$TOT,asetpts=PTS-STARTPTS,aresample=48000,volume=0.8,afade=t=out:st=$(python3 -c "print($TOT-1.5)"):d=1.5[m0];\
[1:a]apad=whole_dur=$TOT,volume=0.8[g];\
[m0][g]amix=inputs=2:normalize=0:duration=first[bed];\
[bed][sc]sidechaincompress=threshold=0.03:ratio=8:attack=15:release=350:makeup=1[duck];\
[2:a]asplit=2[i1][i2];[i1]adelay=1350|1350,aresample=48000,volume=0.8[ia];[i2]adelay=$IMP2|$IMP2,aresample=48000,volume=0.5[ib];\
[vo]volume=1.9[v];\
[duck][ia][ib][v]amix=inputs=4:normalize=0:duration=first,alimiter=limit=0.95,loudnorm=I=-14:TP=-1.0[a]" -map "[a]" -ar 48000 audio.m4a
ffmpeg -y -loglevel error -i video.mp4 -i audio.m4a -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart $out
ffprobe -v error -show_entries format=duration -of csv=p=0 $out
