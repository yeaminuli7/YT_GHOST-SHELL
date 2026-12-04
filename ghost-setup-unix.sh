#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "Setup failed. Check the error above; no installation success is assumed." >&2' ERR
printf '\n=== GHOST-SHELL setup | Termux, macOS, Debian/Ubuntu ===\n'
[[ -t 0 ]] || { echo 'Run interactively.' >&2; exit 1; }
if [[ ${PREFIX:-} == */com.termux/files/usr ]] && command -v pkg >/dev/null; then
  platform=termux; bin="$PREFIX/bin"; data="$PREFIX/share/ghost-shell"
elif [[ $(uname -s) == Darwin ]]; then
  platform=mac; bin="$HOME/.local/bin"; data="$HOME/.local/share/ghost-shell"
elif command -v apt-get >/dev/null; then
  platform=linux; bin="$HOME/.local/bin"; data="$HOME/.local/share/ghost-shell"
else echo 'Unsupported system. Use Termux, macOS with Homebrew, or Debian/Ubuntu.' >&2; exit 1; fi
if [[ $platform == termux ]]; then
  read -r -p 'Update and upgrade Termux packages first? [Y/n] ' ans
  case $ans in ''|y|yes) if ! pkg update || ! pkg upgrade; then echo 'Update failed. For mirror errors run termux-change-repo, then retry.' >&2; exit 1; fi;; *) echo 'Skipped; outdated packages may cause errors.';; esac
  if [[ ! -w /sdcard/Download ]]; then
    read -r -p 'Request Android storage access? [Y/n] ' ans
    case $ans in ''|y|yes) termux-setup-storage || echo 'Request failed; retry termux-setup-storage.';; esac
  fi
fi
missing=()
for cmd in python3 yt-dlp ffmpeg deno; do command -v "$cmd" >/dev/null || missing+=("$cmd"); done
if (( ${#missing[@]} )); then
  printf 'Missing: %s\n' "${missing[*]}"
  if [[ $platform == mac ]]; then
    command -v brew >/dev/null || { echo 'Install Homebrew first: https://brew.sh/'; exit 1; }
    packages=(); for x in "${missing[@]}"; do [[ $x == python3 ]] && x=python; packages+=("$x"); done
    read -r -p 'Install missing packages with Homebrew? [y/N] ' ans
    [[ $ans == y || $ans == Y || $ans == yes || $ans == YES ]] || exit 1
    brew install "${packages[@]}"
  elif [[ $platform == termux ]]; then
    packages=(); for x in "${missing[@]}"; do [[ $x == python3 ]] && x=python; packages+=("$x"); done
    read -r -p 'Install missing packages with pkg? [y/N] ' ans
    [[ $ans == y || $ans == Y || $ans == yes || $ans == YES ]] || exit 1
    pkg install "${packages[@]}"
  else
    # Deno is not consistently available in Debian/Ubuntu repos; provide explicit guidance.
    packages=(); for x in "${missing[@]}"; do [[ $x == deno ]] && continue; packages+=("$x"); done
    if (( ${#packages[@]} )); then
      read -r -p 'Install missing packages using apt? [y/N] ' ans
      [[ $ans == y || $ans == Y || $ans == yes || $ans == YES ]] || exit 1
      if [[ $(id -u) -eq 0 ]]; then apt-get update && apt-get install -y "${packages[@]}";
      elif command -v sudo >/dev/null; then sudo apt-get update && sudo apt-get install -y "${packages[@]}";
      else echo 'Administrator access needed for apt.' >&2; exit 1; fi
    fi
    if ! command -v deno >/dev/null && ! command -v node >/dev/null; then
      echo 'Warning: install Deno 2.3+ for full YouTube support: https://docs.deno.com/runtime/getting_started/installation/'
    fi
  fi
fi
for cmd in python3 yt-dlp ffmpeg; do
  command -v "$cmd" >/dev/null || { echo "Missing: $cmd" >&2; exit 1; }
  flag=--version; [[ $cmd == ffmpeg ]] && flag=-version
  "$cmd" "$flag" >/dev/null || { echo "$cmd cannot start; inspect its error above." >&2; exit 1; }
done
read -r -p 'Command name [d]: ' name; name=${name:-d}
[[ $name =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]] || { echo 'Invalid command name.' >&2; exit 1; }
mkdir -p "$bin" "$data"
if [[ -e $bin/$name || -L $bin/$name ]] || command -v "$name" >/dev/null; then
  read -r -p 'This name exists. Continue and replace the target launcher if present? [y/N] ' ans
  [[ $ans == y || $ans == Y || $ans == yes || $ans == YES ]] || exit 1
fi
python3 - "$data/ghost_app.py" <<'PAYLOAD'
import base64, pathlib, sys
pathlib.Path(sys.argv[1]).write_bytes(base64.b64decode(
"IyEvdXNyL2Jpbi9lbnYgcHl0aG9uMwoiIiJHSE9TVC1TSEVMTCBjcm9zcy1wbGF0Zm9ybSBZb3VUdWJlIHRlcm1pbmFsIG1lbnUuIiIiCmltcG9ydCBvcywgc2h1dGlsLCBzdWJwcm9jZXNzLCBzeXMKZnJvbSBwYXRobGliIGltcG9ydCBQYXRoCgpST09UID0gUGF0aChvcy5lbnZpcm9uLmdldCgnR0hPU1RfRE9XTkxPQURfRElSJywgJy9zZGNhcmQvRG93bmxvYWQvWVQnIGlmIG9zLmVudmlyb24uZ2V0KCdQUkVGSVgnLCcnKS5lbmRzd2l0aCgnL2NvbS50ZXJtdXgvZmlsZXMvdXNyJykgZWxzZSBzdHIoUGF0aC5ob21lKCkgLyAnRG93bmxvYWRzJyAvICdZVCcpKSkuZXhwYW5kdXNlcigpCgpkZWYgcHJvbXB0KG1zZyk6CiAgICB0cnk6IHJldHVybiBpbnB1dChtc2cpLnN0cmlwKCkKICAgIGV4Y2VwdCAoRU9GRXJyb3IsIEtleWJvYXJkSW50ZXJydXB0KTogcHJpbnQoKTsgcmFpc2UgU3lzdGVtRXhpdCgwKQoKZGVmIHJ1bihhcmdzKToKICAgIGNtZCA9IFsneXQtZGxwJ10gKyBhcmdzCiAgICBpZiBzaHV0aWwud2hpY2goJ2Rlbm8nKTogY21kWzE6MV0gPSBbJy0tanMtcnVudGltZXMnLCAnZGVubyddCiAgICBlbGlmIHNodXRpbC53aGljaCgnbm9kZScpOiBjbWRbMToxXSA9IFsnLS1qcy1ydW50aW1lcycsICdub2RlJ10KICAgIHRyeToKICAgICAgICBjb2RlID0gc3VicHJvY2Vzcy5ydW4oY21kLCBjaGVjaz1GYWxzZSkucmV0dXJuY29kZQogICAgICAgIHByaW50KCdcbkZpbmlzaGVkIHN1Y2Nlc3NmdWxseS4nIGlmIGNvZGUgPT0gMCBlbHNlIGYnXG5Eb3dubG9hZCBmYWlsZWQgKGV4aXQge2NvZGV9KS4nKQogICAgZXhjZXB0IEZpbGVOb3RGb3VuZEVycm9yOiBwcmludCgneXQtZGxwIHdhcyBub3QgZm91bmQgaW4gUEFUSC4gUmVvcGVuIHRoZSB0ZXJtaW5hbCBvciByZWluc3RhbGwgZGVwZW5kZW5jaWVzLicpCgpkZWYgbWFpbigpOgogICAgdHJ5OiBST09ULm1rZGlyKHBhcmVudHM9VHJ1ZSwgZXhpc3Rfb2s9VHJ1ZSkKICAgIGV4Y2VwdCBPU0Vycm9yIGFzIGU6IHByaW50KGYnQ2Fubm90IGFjY2VzcyBkb3dubG9hZCBkaXJlY3Rvcnkge1JPT1R9OiB7ZX0nKTsgcmV0dXJuIDEKICAgIG91dHB1dCA9IHN0cihST09UIC8gJyUodGl0bGUpcyBbJShpZClzXS4lKGV4dClzJykKICAgIHdoaWxlIFRydWU6CiAgICAgICAgaWYgc3lzLnN0ZG91dC5pc2F0dHkoKTogb3Muc3lzdGVtKCdjbHMnIGlmIG9zLm5hbWUgPT0gJ250JyBlbHNlICdjbGVhcicpCiAgICAgICAgcHJpbnQoJycnPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiAgICAgICAgICAgICAgIFlULURMUCBHSE9TVC1TSEVMTCB2MC4wMQo9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIFsgVklERU8gRU5HSU5FIF0gICAgICAgICAgICAgICAgIFsgQVVESU8gRU5HSU5FIF0KIDEuIEJlc3QgLyA0SyBVSEQgICAgICAgICAgICAgICAgNi4gTVAzIGF1ZGlvCiAyLiBVcCB0byAxMDgwcCAgICAgICAgICAgICAgICAgIDcuIEZMQUMgYXVkaW8KIDMuIFVwIHRvIDcyMHAgICAgICAgICAgICAgICAgICAgOC4gTTRBIGF1ZGlvCiA0LiBVcCB0byA0ODBwICAgICAgICAgICAgICAgICAgIDkuIE9QVVMgYXVkaW8KIDUuIENob29zZSB2aWRlbyBmb3JtYXQgICAgICAgICAxMC4gQXVkaW8gcGxheWxpc3QKCiBbIFNVQlRJVExFUyAmIFRFWFQgXSAgICAgICAgICAgIFsgTUVUQURBVEEgJiBJTkZPIF0KMTEuIFZpZGVvIHN1YnRpdGxlcyAgICAgICAgICAgICAxNS4gSlNPTiBpbmZvCjEyLiBDaGFubmVsIHN1YnRpdGxlcyAgICAgICAgICAgMTYuIENvbW1lbnRzICsgSlNPTgoxMy4gUGxheWxpc3Qgc3VidGl0bGVzICAgICAgICAgIDE3LiBEZXNjcmlwdGlvbgoxNC4gQXV0byBzdWJ0aXRsZXMgICAgICAgICAgICAgIDE4LiBJRCwgdGl0bGUgYW5kIHRhZ3MKCiBbIEJVTEsgJiBQTEFZTElTVCBdICAgICAgICAgICAgIFsgQURWQU5DRUQgVE9PTFMgXQoxOS4gQ2hhbm5lbCBhcmNoaXZlICAgICAgICAgICAgIDI0LiBTcG9uc29yQmxvY2sKMjAuIFBsYXlsaXN0ICAgICAgICAgICAgICAgICAgICAyNS4gU3BsaXQgY2hhcHRlcnMKMjEuIExhdGVzdCBmaXZlICAgICAgICAgICAgICAgICAyNi4gTGl2ZSBmcm9tIHN0YXJ0CjIyLiBGaWx0ZXIgYnkgZGF0ZSAgICAgICAgICAgICAgMjcuIENvb2tpZXMgZmlsZQoyMy4gVGh1bWJuYWlscyAgICAgICAgICAgICAgICAgIDI4LiBMaXN0IGZvcm1hdHMKCiBoLiBIZWxwICB8ICBxLiBRdWl0Cj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PScnJykKICAgICAgICBwcmludCgnU2F2ZSBmb2xkZXI6JywgUk9PVCkKICAgICAgICBjaG9pY2UgPSBwcm9tcHQoJ1NlbGVjdCBtb2RlOiAnKS5sb3dlcigpCiAgICAgICAgaWYgY2hvaWNlIGluICgncScsJ3F1aXQnLCdleGl0Jyk6IHJldHVybiAwCiAgICAgICAgaWYgY2hvaWNlIGluICgnaCcsJ2hlbHAnKToKICAgICAgICAgICAgcHJpbnQoJ0Nob29zZSBhIG1vZGUsIHRoZW4gcGFzdGUgYSBZb3VUdWJlIFVSTC4gU2V0IEdIT1NUX0RPV05MT0FEX0RJUiB0byBjaGFuZ2UgdGhlIHNhdmUgZm9sZGVyLicpCiAgICAgICAgICAgIHByaW50KCdTb21lIG1vZGVzIHJlcXVpcmUgZmZtcGVnLCBzaXRlIHN1cHBvcnQsIGNvb2tpZXMgb3IgYSB3b3JraW5nIEphdmFTY3JpcHQgcnVudGltZS4nKQogICAgICAgICAgICBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgaWYgbm90IGNob2ljZS5pc2RpZ2l0KCkgb3Igbm90IDEgPD0gaW50KGNob2ljZSkgPD0gMjg6CiAgICAgICAgICAgIHByaW50KCdJbnZhbGlkIGNob2ljZS4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgIG4gPSBpbnQoY2hvaWNlKTsgdXJsID0gcHJvbXB0KCdFbnRlciBVUkw6ICcpCiAgICAgICAgaWYgbm90IHVybDogcHJpbnQoJ1VSTCByZXF1aXJlZC4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgIGNvbW1vbiA9IFsnLS1pZ25vcmUtY29uZmlnJywgJy0tbm8tb3ZlcndyaXRlcycsICctbycsIG91dHB1dF0KICAgICAgICBiZXN0ID0gWyctZicsICdidiorYmEvYiddCiAgICAgICAgb3B0cyA9IFtdCiAgICAgICAgaWYgbiA9PSAxOiBvcHRzID0gYmVzdCArIFsnLS1hZGQtbWV0YWRhdGEnXQogICAgICAgIGVsaWYgbiBpbiAoMiwzLDQpOgogICAgICAgICAgICBoID0gezI6MTA4MCwzOjcyMCw0OjQ4MH1bbl07IG9wdHMgPSBbJy1mJyxmJ2J2KltoZWlnaHQ8PXtofV0rYmEvYltoZWlnaHQ8PXtofV0nXQogICAgICAgIGVsaWYgbiA9PSA1OgogICAgICAgICAgICBmID0gcHJvbXB0KCdDb250YWluZXIgKG1wNC9ta3Yvd2VibTsgZW1wdHkgPSBiZXN0KTogJykubG93ZXIoKQogICAgICAgICAgICBpZiBmIG5vdCBpbiAoJycsJ21wNCcsJ21rdicsJ3dlYm0nKTogcHJpbnQoJ0ludmFsaWQgY29udGFpbmVyLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgIG9wdHMgPSBiZXN0ICsgKFsnLS1yZW11eC12aWRlbycsZl0gaWYgZiBlbHNlIFtdKQogICAgICAgIGVsaWYgbiBpbiAoNiw3LDgsOSwxMCk6CiAgICAgICAgICAgIGYgPSB7NjonbXAzJyw3OidmbGFjJyw4OidtNGEnLDk6J29wdXMnLDEwOidtcDMnfVtuXQogICAgICAgICAgICBvcHRzID0gWyctZicsJ2JhL2InLCcteCcsJy0tYXVkaW8tZm9ybWF0JyxmXQogICAgICAgICAgICBpZiBmICE9ICdmbGFjJzoKICAgICAgICAgICAgICAgIHEgPSBwcm9tcHQoJ0F1ZGlvIHRhcmdldCBiaXRyYXRlIDEyOC8xOTIvMjU2LzMyMCwgb3IgRW50ZXIgZm9yIGJlc3Q6ICcpCiAgICAgICAgICAgICAgICBpZiBxIG5vdCBpbiAoJycsJzEyOCcsJzE5MicsJzI1NicsJzMyMCcpOiBwcmludCgnSW52YWxpZCBiaXRyYXRlLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgICAgICBvcHRzICs9IFsnLS1hdWRpby1xdWFsaXR5JywgcSsnSycgaWYgcSBlbHNlICcwJ10KICAgICAgICAgICAgaWYgbiA9PSAxMDogb3B0cyArPSBbJy0teWVzLXBsYXlsaXN0J10KICAgICAgICBlbGlmIG4gaW4gKDExLDEyLDEzLDE0KTogb3B0cyA9IFsnLS1za2lwLWRvd25sb2FkJywnLS1jb252ZXJ0LXN1YnMnLCdzcnQnLCctLXN1Yi1sYW5ncycsJ2VuLiosYm4uKicgaWYgbj09MTQgZWxzZSAnYWxsLC1saXZlX2NoYXQnLCAnLS13cml0ZS1hdXRvLXN1YnMnIGlmIG49PTE0IGVsc2UgJy0td3JpdGUtc3VicyddICsgKFsnLS15ZXMtcGxheWxpc3QnXSBpZiBuIGluICgxMiwxMykgZWxzZSBbXSkKICAgICAgICBlbGlmIG49PTE1OiBvcHRzPVsnLS13cml0ZS1pbmZvLWpzb24nLCctLXNraXAtZG93bmxvYWQnXQogICAgICAgIGVsaWYgbj09MTY6IG9wdHM9WyctLXdyaXRlLWNvbW1lbnRzJywnLS13cml0ZS1pbmZvLWpzb24nLCctLXNraXAtZG93bmxvYWQnXQogICAgICAgIGVsaWYgbj09MTc6IG9wdHM9WyctLXdyaXRlLWRlc2NyaXB0aW9uJywnLS1za2lwLWRvd25sb2FkJ10KICAgICAgICBlbGlmIG49PTE4OiBvcHRzPVsnLS1wcmludCcsJyUoaWQpcyB8ICUodGl0bGUpcyB8ICUodGFncylzJ10KICAgICAgICBlbGlmIG49PTE5OiBvcHRzPVsnLS15ZXMtcGxheWxpc3QnLCctLWRvd25sb2FkLWFyY2hpdmUnLHN0cihST09ULydhcmNoaXZlLnR4dCcpXStiZXN0CiAgICAgICAgZWxpZiBuPT0yMDogb3B0cz1bJy0teWVzLXBsYXlsaXN0J10rYmVzdAogICAgICAgIGVsaWYgbj09MjE6IG9wdHM9WyctLXllcy1wbGF5bGlzdCcsJy0tcGxheWxpc3QtZW5kJywnNSddK2Jlc3QKICAgICAgICBlbGlmIG49PTIyOgogICAgICAgICAgICBkPXByb21wdCgnVXBsb2FkIGRhdGUgKFlZWVlNTUREKTogJykKICAgICAgICAgICAgaWYgbGVuKGQpIT04IG9yIG5vdCBkLmlzZGlnaXQoKTogcHJpbnQoJ0ludmFsaWQgZGF0ZS4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgICAgICBvcHRzPVsnLS15ZXMtcGxheWxpc3QnLCctLWRhdGUnLGRdK2Jlc3QKICAgICAgICBlbGlmIG49PTIzOiBvcHRzPVsnLS13cml0ZS10aHVtYm5haWwnLCctLWFsbC10aHVtYm5haWxzJywnLS1za2lwLWRvd25sb2FkJ10KICAgICAgICBlbGlmIG49PTI0OiBvcHRzPVsnLS1zcG9uc29yYmxvY2stcmVtb3ZlJywnYWxsJ10rYmVzdAogICAgICAgIGVsaWYgbj09MjU6IG9wdHM9WyctLXNwbGl0LWNoYXB0ZXJzJ10rYmVzdAogICAgICAgIGVsaWYgbj09MjY6IG9wdHM9WyctLWxpdmUtZnJvbS1zdGFydCddK2Jlc3QKICAgICAgICBlbGlmIG49PTI3OgogICAgICAgICAgICBwPXByb21wdCgnUGF0aCB0byBjb29raWVzLnR4dDogJykKICAgICAgICAgICAgaWYgbm90IFBhdGgocCkuaXNfZmlsZSgpOiBwcmludCgnQ29va2llIGZpbGUgbm90IGZvdW5kLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgIG9wdHM9WyctLWNvb2tpZXMnLHBdK2Jlc3QKICAgICAgICBlbGlmIG49PTI4OiBvcHRzPVsnLUYnXQogICAgICAgIHJ1bihjb21tb24rb3B0cytbJy0tJyx1cmxdKTsgcHJvbXB0KCdQcmVzcyBFbnRlciB0byByZXR1cm4uLi4nKQppZiBfX25hbWVfXz09J19fbWFpbl9fJzogcmFpc2UgU3lzdGVtRXhpdChtYWluKCkpCg=="
))
PAYLOAD
printf '#!/bin/sh\nexec %s %s "$@"\n' "$(printf %q "$(command -v python3)")" "$(printf %q "$data/ghost_app.py")" > "$bin/$name"
chmod +x "$bin/$name"
printf '\nInstalled: %s\n' "$bin/$name"
case ":$PATH:" in *":$bin:"*) echo "Run: $name";; *) printf 'Add %s to PATH or run the full launcher path above.\n' "$bin";; esac
