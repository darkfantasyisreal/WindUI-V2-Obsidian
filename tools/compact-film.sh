# Join the rendered desktop tour and the recorded phone menu at 30 fps.
set -eu
cd tests/out/web
ffmpeg -y -loglevel error -threads 2 -i WindUI-Sidebar.mp4 -vf 'fps=30,scale=-2:720:flags=lanczos,pad=1280:720:(ow-iw)/2:0:0x09090b,setsar=1' -threads 2 -c:v libx264 -preset veryfast -crf 14 -pix_fmt yuv420p -an sidebar720.mp4
printf "%s\n" "file 'WindUI-HD.mp4'" "file 'sidebar720.mp4'" > film-list.txt
ffmpeg -y -loglevel error -f concat -safe 0 -i film-list.txt -c copy -movflags +faststart WindUI-Showcase.mp4
