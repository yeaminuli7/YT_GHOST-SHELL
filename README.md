# 👻 YT GHOST-SHELL

### A cross-platform YouTube toolkit for your terminal

Download video and audio, collect subtitles and information, and work with playlists through an interactive menu powered by **yt-dlp**.

**Version 0.01** · **Termux** · **Debian / Ubuntu** · **macOS** · **Windows**

---

## ✨ Features

- Download the best detected video, or limit resolution to 1080p, 720p or 480p.
- Extract MP3, M4A, Opus or FLAC audio. Choose a target bitrate where supported.
- Download subtitles and thumbnails, and save descriptions, JSON and comments.
- Download playlists, archive a channel, filter by date or get the latest five items.
- Use chapter splitting, SponsorBlock, live-stream options, cookies and format listing.

Available quality and features depend on the video, installed tools and YouTube. Converting lossy audio to FLAC does not restore lost quality. Use this tool only for content you are authorized to download.

## 🚀 Installation

These installers include the downloader; a separate `ghost_app.py` download is not required. They check dependencies and ask before installing missing packages. Choose a command name during setup, or press Enter to use `d`.

> **Security:** Review scripts before running them. The commands below download from the repository's `main` branch, whose contents can change. Downloading to the shown filename overwrites any existing file with that name.

### Termux, macOS, Debian / Ubuntu

Download and run:

```bash
curl -fL https://raw.githubusercontent.com/yeaminuli7/YT_GHOST-SHELL/main/ghost-setup-unix.sh -o ghost-setup-unix.sh && bash ghost-setup-unix.sh
```

- **Termux:** root is not required. Setup offers to upgrade packages and request Android storage permission. If a mirror fails, run `termux-change-repo` and retry.
- **macOS:** install [Homebrew](https://brew.sh/) first. Missing dependencies are installed only after confirmation.
- **Debian / Ubuntu:** installing missing packages with apt may require `sudo`. The launcher is installed in `~/.local/bin`.
- If a JavaScript runtime is missing on Debian/Ubuntu, follow the installer's Deno guidance for improved YouTube support.

### Windows — native PowerShell

Download and run in **PowerShell**:

```powershell
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/yeaminuli7/YT_GHOST-SHELL/main/ghost-setup-windows.ps1' -OutFile 'ghost-setup-windows.ps1'; if ($?) { powershell -ExecutionPolicy Bypass -File .\ghost-setup-windows.ps1 }
```

Windows setup uses **winget** to offer installation of missing packages. It can optionally add the launcher folder to your user PATH. If newly installed tools are not immediately found, close and reopen PowerShell and rerun setup. WSL is not required.

> **Testing status:** The downloader's basic menu and Unix installer syntax have been checked; full installation and downloads have not yet been verified on every platform.

---

## ▶️ Getting Started

Run your selected command name, for example:

```text
d
```

Choose a menu option and enter the requested YouTube URL. Press `h` for help or `q` to quit.

### Download location

- **Termux:** `/sdcard/Download/YT`. Run `termux-setup-storage` and grant permission if required.
- **macOS, Linux and Windows:** `Downloads/YT` inside your home folder.

Set the `GHOST_DOWNLOAD_DIR` environment variable before launching to use another folder.

```bash
# Termux / macOS / Linux — for this terminal session
export GHOST_DOWNLOAD_DIR="$HOME/MyVideos"
d
```

```powershell
# Windows PowerShell — for this terminal session
$env:GHOST_DOWNLOAD_DIR = "$HOME\Videos\YT"
d
```

## 📦 Dependencies

The application uses Python 3, yt-dlp and the ffmpeg executable. Deno is recommended for YouTube's JavaScript challenges. On Debian/Ubuntu the setup may instead detect an existing Node runtime; runtime versions and yt-dlp EJS availability still matter. For current requirements, see the [yt-dlp EJS documentation](https://github.com/yt-dlp/yt-dlp/wiki/ejs).

## 🛠 Troubleshooting

- **Command not found:** Reopen your terminal and verify your chosen command name. On Linux/macOS, add `~/.local/bin` to `PATH` or run the launcher by full path printed during setup. On Windows, ensure the offered user PATH change was accepted.
- **Termux mirror error / HTTP 429:** Run `termux-change-repo`, select another mirror, then retry setup.
- **Termux storage error:** Run `termux-setup-storage` and grant Android permission.
- **FFmpeg linker error:** Update Termux packages together with `pkg upgrade`; consult the error before rerunning setup. Test with `ffmpeg -version`.
- **Missing formats or extraction errors:** Update yt-dlp using the package manager that installed it, check the JavaScript runtime and EJS, and consult yt-dlp's documentation. YouTube behavior can change.
- **Cookies:** Keep cookies files private, like passwords. Only use accounts and content you are authorized to access.

---

<p align="center"><strong>YT GHOST-SHELL</strong><br>Powered by yt-dlp.</p>
