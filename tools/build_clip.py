"""A clip for the list of skills out of any video, as the game's own are: H.264 High, 320 x 180, 30000/1001 frames a second, no sound, about 1 Mbit/s, the header first; what isn't 16:9 is cut to it from the middle.
usage: python3 tools/build_clip.py <video> <name> <private folder with natives/> [from s] [to s] [cut=w:h:x:y] [picture=s]      name: PC_WildStomp, PC_TwosomeStomp, PC_FreeRide (tools/build_menu.py)
cut: the part of the video's picture to take, to bring him closer; picture: the second of the video whose frame becomes the still picture of the list (tools/build_picture.py), with the same cut.
The game's files (read 2026-12-27): natives/x64/ui/... holds only a pointer, REMV and "dummy.mp4", the same for all; the film itself lies under natives/x64/streaming/ui/... The pak of the last update has them as MP4 (.mov.1), the first one as WMV (.mov.1.x64). Needs ffmpeg."""
import os, struct, subprocess, sys
FOLDER = 'ui/gui/ui2000/movie/shop_dante/pc/'
def clip(video, name, out, start=None, end=None, first=''):
    a, b = (os.path.join(out, 'natives/x64', x + FOLDER) for x in ('', 'streaming/'))
    for x in (a, b): os.makedirs(x, exist_ok=True)
    open(a + name.lower() + '.mov.1', 'wb').write(b'REMV' + struct.pack('<4I', 1, 0, 0, 9) + 'dummy.mp4'.encode('utf-16le')); film = b + name.lower() + '.mov.1'
    cut = (['-ss', str(start)] if start else []) + (['-to', str(end)] if end else [])
    subprocess.run(['ffmpeg', '-y', '-v', 'error', *cut, '-i', video, '-an', '-sn', '-dn', '-map_metadata', '-1', '-vf', first + 'crop=min(iw\\,ih*16/9):min(ih\\,iw*9/16),fps=30000/1001,scale=320:180:flags=lanczos:out_color_matrix=smpte170m:out_range=tv,setsar=1,format=yuv420p',
        '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.2', '-preset', 'veryslow', '-b:v', '1200k', '-maxrate', '2000k', '-bufsize', '2000k', '-bf', '1', '-g', '30', '-colorspace', 'smpte170m', '-color_primaries', 'smpte170m', '-color_trc', 'smpte170m', '-color_range', 'tv',
        '-f', 'mp4', '-brand', 'mp42', '-movflags', '+faststart', film], check=True); return film
if __name__ == '__main__':
    more = dict(a.split('=', 1) for a in sys.argv[4:] if '=' in a); cut = f"crop={more['cut']}," if 'cut' in more else ''
    f = clip(*sys.argv[1:4], *[a for a in sys.argv[4:] if '=' not in a], first=cut); print(os.path.getsize(f), f)
    if 'picture' in more:
        from build_picture import picture; f = picture(sys.argv[1], sys.argv[2], sys.argv[3], more['picture'], cut); print(os.path.getsize(f), f)
