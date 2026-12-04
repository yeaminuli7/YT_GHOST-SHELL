#!/usr/bin/env python3
"""GHOST-SHELL cross-platform YouTube terminal menu."""
import os, shutil, subprocess, sys
from pathlib import Path

ROOT = Path(os.environ.get('GHOST_DOWNLOAD_DIR', '/sdcard/Download/YT' if os.environ.get('PREFIX','').endswith('/com.termux/files/usr') else str(Path.home() / 'Downloads' / 'YT'))).expanduser()

def prompt(msg):
    try: return input(msg).strip()
    except (EOFError, KeyboardInterrupt): print(); raise SystemExit(0)

def run(args):
    cmd = ['yt-dlp'] + args
    if shutil.which('deno'): cmd[1:1] = ['--js-runtimes', 'deno']
    elif shutil.which('node'): cmd[1:1] = ['--js-runtimes', 'node']
    try:
        code = subprocess.run(cmd, check=False).returncode
        print('\nFinished successfully.' if code == 0 else f'\nDownload failed (exit {code}).')
    except FileNotFoundError: print('yt-dlp was not found in PATH. Reopen the terminal or reinstall dependencies.')

def main():
    try: ROOT.mkdir(parents=True, exist_ok=True)
    except OSError as e: print(f'Cannot access download directory {ROOT}: {e}'); return 1
    output = str(ROOT / '%(title)s [%(id)s].%(ext)s')
    while True:
        if sys.stdout.isatty(): os.system('cls' if os.name == 'nt' else 'clear')
        print('''======================================================
               YT-DLP GHOST-SHELL v0.01
======================================================
 [ VIDEO ENGINE ]                 [ AUDIO ENGINE ]
 1. Best / 4K UHD                6. MP3 audio
 2. Up to 1080p                  7. FLAC audio
 3. Up to 720p                   8. M4A audio
 4. Up to 480p                   9. OPUS audio
 5. Choose video format         10. Audio playlist

 [ SUBTITLES & TEXT ]            [ METADATA & INFO ]
11. Video subtitles             15. JSON info
12. Channel subtitles           16. Comments + JSON
13. Playlist subtitles          17. Description
14. Auto subtitles              18. ID, title and tags

 [ BULK & PLAYLIST ]             [ ADVANCED TOOLS ]
19. Channel archive             24. SponsorBlock
20. Playlist                    25. Split chapters
21. Latest five                 26. Live from start
22. Filter by date              27. Cookies file
23. Thumbnails                  28. List formats

 h. Help  |  q. Quit
======================================================''')
        print('Save folder:', ROOT)
        choice = prompt('Select mode: ').lower()
        if choice in ('q','quit','exit'): return 0
        if choice in ('h','help'):
            print('Choose a mode, then paste a YouTube URL. Set GHOST_DOWNLOAD_DIR to change the save folder.')
            print('Some modes require ffmpeg, site support, cookies or a working JavaScript runtime.')
            prompt('Press Enter...'); continue
        if not choice.isdigit() or not 1 <= int(choice) <= 28:
            print('Invalid choice.'); prompt('Press Enter...'); continue
        n = int(choice); url = prompt('Enter URL: ')
        if not url: print('URL required.'); prompt('Press Enter...'); continue
        common = ['--ignore-config', '--no-overwrites', '-o', output]
        best = ['-f', 'bv*+ba/b']
        opts = []
        if n == 1: opts = best + ['--add-metadata']
        elif n in (2,3,4):
            h = {2:1080,3:720,4:480}[n]; opts = ['-f',f'bv*[height<={h}]+ba/b[height<={h}]']
        elif n == 5:
            f = prompt('Container (mp4/mkv/webm; empty = best): ').lower()
            if f not in ('','mp4','mkv','webm'): print('Invalid container.'); prompt('Press Enter...'); continue
            opts = best + (['--remux-video',f] if f else [])
        elif n in (6,7,8,9,10):
            f = {6:'mp3',7:'flac',8:'m4a',9:'opus',10:'mp3'}[n]
            opts = ['-f','ba/b','-x','--audio-format',f]
            if f != 'flac':
                q = prompt('Audio target bitrate 128/192/256/320, or Enter for best: ')
                if q not in ('','128','192','256','320'): print('Invalid bitrate.'); prompt('Press Enter...'); continue
                opts += ['--audio-quality', q+'K' if q else '0']
            if n == 10: opts += ['--yes-playlist']
        elif n in (11,12,13,14): opts = ['--skip-download','--convert-subs','srt','--sub-langs','en.*,bn.*' if n==14 else 'all,-live_chat', '--write-auto-subs' if n==14 else '--write-subs'] + (['--yes-playlist'] if n in (12,13) else [])
        elif n==15: opts=['--write-info-json','--skip-download']
        elif n==16: opts=['--write-comments','--write-info-json','--skip-download']
        elif n==17: opts=['--write-description','--skip-download']
        elif n==18: opts=['--print','%(id)s | %(title)s | %(tags)s']
        elif n==19: opts=['--yes-playlist','--download-archive',str(ROOT/'archive.txt')]+best
        elif n==20: opts=['--yes-playlist']+best
        elif n==21: opts=['--yes-playlist','--playlist-end','5']+best
        elif n==22:
            d=prompt('Upload date (YYYYMMDD): ')
            if len(d)!=8 or not d.isdigit(): print('Invalid date.'); prompt('Press Enter...'); continue
            opts=['--yes-playlist','--date',d]+best
        elif n==23: opts=['--write-thumbnail','--all-thumbnails','--skip-download']
        elif n==24: opts=['--sponsorblock-remove','all']+best
        elif n==25: opts=['--split-chapters']+best
        elif n==26: opts=['--live-from-start']+best
        elif n==27:
            p=prompt('Path to cookies.txt: ')
            if not Path(p).is_file(): print('Cookie file not found.'); prompt('Press Enter...'); continue
            opts=['--cookies',p]+best
        elif n==28: opts=['-F']
        run(common+opts+['--',url]); prompt('Press Enter to return...')
if __name__=='__main__': raise SystemExit(main())
