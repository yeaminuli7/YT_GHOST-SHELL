# GHOST-SHELL native Windows installer. Run in PowerShell, not as a pipe.
$ErrorActionPreference = 'Stop'
Write-Host "`n=== GHOST-SHELL Windows setup ===`n"
function Find-Command($name) { return Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 }
function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
$need = @()
if (-not (Find-Command 'py.exe') -and -not (Find-Command 'python.exe')) { $need += 'Python.Python.3.13' }
if (-not (Find-Command 'yt-dlp.exe')) { $need += 'yt-dlp.yt-dlp' }
if (-not (Find-Command 'ffmpeg.exe')) { $need += 'Gyan.FFmpeg' }
if (-not (Find-Command 'deno.exe')) { $need += 'DenoLand.Deno' }
if ($need.Count -gt 0) {
  Write-Host ('Missing packages: ' + ($need -join ', '))
  if (-not (Find-Command 'winget.exe')) { throw 'Install App Installer / winget first, then rerun setup.' }
  $answer = Read-Host 'Install these packages using winget? [y/N]'
  if ($answer -notmatch '^(y|yes)$') { throw 'Installation cancelled.' }
  foreach ($id in $need) {
    & winget install --id $id --exact --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "winget could not install $id (exit $LASTEXITCODE)." }
  }
  Refresh-Path
}
$python = Find-Command 'python.exe'
$pyLauncher = Find-Command 'py.exe'
if ($pyLauncher) { $pythonPath = & $pyLauncher.Source -3 -c 'import sys; print(sys.executable)' }
elseif ($python) { $pythonPath = & $python.Source -c 'import sys; print(sys.executable)' }
else { throw 'Python is not in PATH. Close and reopen PowerShell, then rerun setup.' }
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $pythonPath)) { throw 'Python could not start. Reopen PowerShell and rerun setup.' }
foreach ($name in @('yt-dlp.exe','ffmpeg.exe')) {
  $cmd = Find-Command $name
  if (-not $cmd) { throw "$name is not in PATH. Close and reopen PowerShell, then rerun setup." }
  $arg = if ($name -eq 'ffmpeg.exe') { '-version' } else { '--version' }
  & $cmd.Source $arg 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "$name could not start; run it with $arg to diagnose." }
}
$name = Read-Host 'Command name [d]'
if ([string]::IsNullOrWhiteSpace($name)) { $name = 'd' }
if ($name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]*$') { throw 'Invalid command name.' }
$dir = Join-Path $env:LOCALAPPDATA 'GhostShell'
$bin = Join-Path $dir 'bin'
New-Item -ItemType Directory -Force -Path $bin | Out-Null
$target = Join-Path $bin ($name + '.cmd')
if ((Test-Path $target) -or (Get-Command $name -ErrorAction SilentlyContinue)) {
  $answer = Read-Host 'Command exists. Replace target launcher if present? [y/N]'
  if ($answer -notmatch '^(y|yes)$') { throw 'Installation cancelled.' }
}
$app = Join-Path $dir 'ghost_app.py'
[IO.File]::WriteAllBytes($app, [Convert]::FromBase64String('IyEvdXNyL2Jpbi9lbnYgcHl0aG9uMwoiIiJHSE9TVC1TSEVMTCBjcm9zcy1wbGF0Zm9ybSBZb3VUdWJlIHRlcm1pbmFsIG1lbnUuIiIiCmltcG9ydCBvcywgc2h1dGlsLCBzdWJwcm9jZXNzLCBzeXMKZnJvbSBwYXRobGliIGltcG9ydCBQYXRoCgpST09UID0gUGF0aChvcy5lbnZpcm9uLmdldCgnR0hPU1RfRE9XTkxPQURfRElSJywgJy9zZGNhcmQvRG93bmxvYWQvWVQnIGlmIG9zLmVudmlyb24uZ2V0KCdQUkVGSVgnLCcnKS5lbmRzd2l0aCgnL2NvbS50ZXJtdXgvZmlsZXMvdXNyJykgZWxzZSBzdHIoUGF0aC5ob21lKCkgLyAnRG93bmxvYWRzJyAvICdZVCcpKSkuZXhwYW5kdXNlcigpCgpkZWYgcHJvbXB0KG1zZyk6CiAgICB0cnk6IHJldHVybiBpbnB1dChtc2cpLnN0cmlwKCkKICAgIGV4Y2VwdCAoRU9GRXJyb3IsIEtleWJvYXJkSW50ZXJydXB0KTogcHJpbnQoKTsgcmFpc2UgU3lzdGVtRXhpdCgwKQoKZGVmIHJ1bihhcmdzKToKICAgIGNtZCA9IFsneXQtZGxwJ10gKyBhcmdzCiAgICBpZiBzaHV0aWwud2hpY2goJ2Rlbm8nKTogY21kWzE6MV0gPSBbJy0tanMtcnVudGltZXMnLCAnZGVubyddCiAgICBlbGlmIHNodXRpbC53aGljaCgnbm9kZScpOiBjbWRbMToxXSA9IFsnLS1qcy1ydW50aW1lcycsICdub2RlJ10KICAgIHRyeToKICAgICAgICBjb2RlID0gc3VicHJvY2Vzcy5ydW4oY21kLCBjaGVjaz1GYWxzZSkucmV0dXJuY29kZQogICAgICAgIHByaW50KCdcbkZpbmlzaGVkIHN1Y2Nlc3NmdWxseS4nIGlmIGNvZGUgPT0gMCBlbHNlIGYnXG5Eb3dubG9hZCBmYWlsZWQgKGV4aXQge2NvZGV9KS4nKQogICAgZXhjZXB0IEZpbGVOb3RGb3VuZEVycm9yOiBwcmludCgneXQtZGxwIHdhcyBub3QgZm91bmQgaW4gUEFUSC4gUmVvcGVuIHRoZSB0ZXJtaW5hbCBvciByZWluc3RhbGwgZGVwZW5kZW5jaWVzLicpCgpkZWYgbWFpbigpOgogICAgdHJ5OiBST09ULm1rZGlyKHBhcmVudHM9VHJ1ZSwgZXhpc3Rfb2s9VHJ1ZSkKICAgIGV4Y2VwdCBPU0Vycm9yIGFzIGU6IHByaW50KGYnQ2Fubm90IGFjY2VzcyBkb3dubG9hZCBkaXJlY3Rvcnkge1JPT1R9OiB7ZX0nKTsgcmV0dXJuIDEKICAgIG91dHB1dCA9IHN0cihST09UIC8gJyUodGl0bGUpcyBbJShpZClzXS4lKGV4dClzJykKICAgIHdoaWxlIFRydWU6CiAgICAgICAgaWYgc3lzLnN0ZG91dC5pc2F0dHkoKTogb3Muc3lzdGVtKCdjbHMnIGlmIG9zLm5hbWUgPT0gJ250JyBlbHNlICdjbGVhcicpCiAgICAgICAgcHJpbnQoJycnPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiAgICAgICAgICAgICAgIFlULURMUCBHSE9TVC1TSEVMTCB2MC4wMQo9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIFsgVklERU8gRU5HSU5FIF0gICAgICAgICAgICAgICAgIFsgQVVESU8gRU5HSU5FIF0KIDEuIEJlc3QgLyA0SyBVSEQgICAgICAgICAgICAgICAgNi4gTVAzIGF1ZGlvCiAyLiBVcCB0byAxMDgwcCAgICAgICAgICAgICAgICAgIDcuIEZMQUMgYXVkaW8KIDMuIFVwIHRvIDcyMHAgICAgICAgICAgICAgICAgICAgOC4gTTRBIGF1ZGlvCiA0LiBVcCB0byA0ODBwICAgICAgICAgICAgICAgICAgIDkuIE9QVVMgYXVkaW8KIDUuIENob29zZSB2aWRlbyBmb3JtYXQgICAgICAgICAxMC4gQXVkaW8gcGxheWxpc3QKCiBbIFNVQlRJVExFUyAmIFRFWFQgXSAgICAgICAgICAgIFsgTUVUQURBVEEgJiBJTkZPIF0KMTEuIFZpZGVvIHN1YnRpdGxlcyAgICAgICAgICAgICAxNS4gSlNPTiBpbmZvCjEyLiBDaGFubmVsIHN1YnRpdGxlcyAgICAgICAgICAgMTYuIENvbW1lbnRzICsgSlNPTgoxMy4gUGxheWxpc3Qgc3VidGl0bGVzICAgICAgICAgIDE3LiBEZXNjcmlwdGlvbgoxNC4gQXV0byBzdWJ0aXRsZXMgICAgICAgICAgICAgIDE4LiBJRCwgdGl0bGUgYW5kIHRhZ3MKCiBbIEJVTEsgJiBQTEFZTElTVCBdICAgICAgICAgICAgIFsgQURWQU5DRUQgVE9PTFMgXQoxOS4gQ2hhbm5lbCBhcmNoaXZlICAgICAgICAgICAgIDI0LiBTcG9uc29yQmxvY2sKMjAuIFBsYXlsaXN0ICAgICAgICAgICAgICAgICAgICAyNS4gU3BsaXQgY2hhcHRlcnMKMjEuIExhdGVzdCBmaXZlICAgICAgICAgICAgICAgICAyNi4gTGl2ZSBmcm9tIHN0YXJ0CjIyLiBGaWx0ZXIgYnkgZGF0ZSAgICAgICAgICAgICAgMjcuIENvb2tpZXMgZmlsZQoyMy4gVGh1bWJuYWlscyAgICAgICAgICAgICAgICAgIDI4LiBMaXN0IGZvcm1hdHMKCiBoLiBIZWxwICB8ICBxLiBRdWl0Cj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PScnJykKICAgICAgICBwcmludCgnU2F2ZSBmb2xkZXI6JywgUk9PVCkKICAgICAgICBjaG9pY2UgPSBwcm9tcHQoJ1NlbGVjdCBtb2RlOiAnKS5sb3dlcigpCiAgICAgICAgaWYgY2hvaWNlIGluICgncScsJ3F1aXQnLCdleGl0Jyk6IHJldHVybiAwCiAgICAgICAgaWYgY2hvaWNlIGluICgnaCcsJ2hlbHAnKToKICAgICAgICAgICAgcHJpbnQoJ0Nob29zZSBhIG1vZGUsIHRoZW4gcGFzdGUgYSBZb3VUdWJlIFVSTC4gU2V0IEdIT1NUX0RPV05MT0FEX0RJUiB0byBjaGFuZ2UgdGhlIHNhdmUgZm9sZGVyLicpCiAgICAgICAgICAgIHByaW50KCdTb21lIG1vZGVzIHJlcXVpcmUgZmZtcGVnLCBzaXRlIHN1cHBvcnQsIGNvb2tpZXMgb3IgYSB3b3JraW5nIEphdmFTY3JpcHQgcnVudGltZS4nKQogICAgICAgICAgICBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgaWYgbm90IGNob2ljZS5pc2RpZ2l0KCkgb3Igbm90IDEgPD0gaW50KGNob2ljZSkgPD0gMjg6CiAgICAgICAgICAgIHByaW50KCdJbnZhbGlkIGNob2ljZS4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgIG4gPSBpbnQoY2hvaWNlKTsgdXJsID0gcHJvbXB0KCdFbnRlciBVUkw6ICcpCiAgICAgICAgaWYgbm90IHVybDogcHJpbnQoJ1VSTCByZXF1aXJlZC4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgIGNvbW1vbiA9IFsnLS1pZ25vcmUtY29uZmlnJywgJy0tbm8tb3ZlcndyaXRlcycsICctbycsIG91dHB1dF0KICAgICAgICBiZXN0ID0gWyctZicsICdidiorYmEvYiddCiAgICAgICAgb3B0cyA9IFtdCiAgICAgICAgaWYgbiA9PSAxOiBvcHRzID0gYmVzdCArIFsnLS1hZGQtbWV0YWRhdGEnXQogICAgICAgIGVsaWYgbiBpbiAoMiwzLDQpOgogICAgICAgICAgICBoID0gezI6MTA4MCwzOjcyMCw0OjQ4MH1bbl07IG9wdHMgPSBbJy1mJyxmJ2J2KltoZWlnaHQ8PXtofV0rYmEvYltoZWlnaHQ8PXtofV0nXQogICAgICAgIGVsaWYgbiA9PSA1OgogICAgICAgICAgICBmID0gcHJvbXB0KCdDb250YWluZXIgKG1wNC9ta3Yvd2VibTsgZW1wdHkgPSBiZXN0KTogJykubG93ZXIoKQogICAgICAgICAgICBpZiBmIG5vdCBpbiAoJycsJ21wNCcsJ21rdicsJ3dlYm0nKTogcHJpbnQoJ0ludmFsaWQgY29udGFpbmVyLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgIG9wdHMgPSBiZXN0ICsgKFsnLS1yZW11eC12aWRlbycsZl0gaWYgZiBlbHNlIFtdKQogICAgICAgIGVsaWYgbiBpbiAoNiw3LDgsOSwxMCk6CiAgICAgICAgICAgIGYgPSB7NjonbXAzJyw3OidmbGFjJyw4OidtNGEnLDk6J29wdXMnLDEwOidtcDMnfVtuXQogICAgICAgICAgICBvcHRzID0gWyctZicsJ2JhL2InLCcteCcsJy0tYXVkaW8tZm9ybWF0JyxmXQogICAgICAgICAgICBpZiBmICE9ICdmbGFjJzoKICAgICAgICAgICAgICAgIHEgPSBwcm9tcHQoJ0F1ZGlvIHRhcmdldCBiaXRyYXRlIDEyOC8xOTIvMjU2LzMyMCwgb3IgRW50ZXIgZm9yIGJlc3Q6ICcpCiAgICAgICAgICAgICAgICBpZiBxIG5vdCBpbiAoJycsJzEyOCcsJzE5MicsJzI1NicsJzMyMCcpOiBwcmludCgnSW52YWxpZCBiaXRyYXRlLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgICAgICBvcHRzICs9IFsnLS1hdWRpby1xdWFsaXR5JywgcSsnSycgaWYgcSBlbHNlICcwJ10KICAgICAgICAgICAgaWYgbiA9PSAxMDogb3B0cyArPSBbJy0teWVzLXBsYXlsaXN0J10KICAgICAgICBlbGlmIG4gaW4gKDExLDEyLDEzLDE0KTogb3B0cyA9IFsnLS1za2lwLWRvd25sb2FkJywnLS1jb252ZXJ0LXN1YnMnLCdzcnQnLCctLXN1Yi1sYW5ncycsJ2VuLiosYm4uKicgaWYgbj09MTQgZWxzZSAnYWxsLC1saXZlX2NoYXQnLCAnLS13cml0ZS1hdXRvLXN1YnMnIGlmIG49PTE0IGVsc2UgJy0td3JpdGUtc3VicyddICsgKFsnLS15ZXMtcGxheWxpc3QnXSBpZiBuIGluICgxMiwxMykgZWxzZSBbXSkKICAgICAgICBlbGlmIG49PTE1OiBvcHRzPVsnLS13cml0ZS1pbmZvLWpzb24nLCctLXNraXAtZG93bmxvYWQnXQogICAgICAgIGVsaWYgbj09MTY6IG9wdHM9WyctLXdyaXRlLWNvbW1lbnRzJywnLS13cml0ZS1pbmZvLWpzb24nLCctLXNraXAtZG93bmxvYWQnXQogICAgICAgIGVsaWYgbj09MTc6IG9wdHM9WyctLXdyaXRlLWRlc2NyaXB0aW9uJywnLS1za2lwLWRvd25sb2FkJ10KICAgICAgICBlbGlmIG49PTE4OiBvcHRzPVsnLS1wcmludCcsJyUoaWQpcyB8ICUodGl0bGUpcyB8ICUodGFncylzJ10KICAgICAgICBlbGlmIG49PTE5OiBvcHRzPVsnLS15ZXMtcGxheWxpc3QnLCctLWRvd25sb2FkLWFyY2hpdmUnLHN0cihST09ULydhcmNoaXZlLnR4dCcpXStiZXN0CiAgICAgICAgZWxpZiBuPT0yMDogb3B0cz1bJy0teWVzLXBsYXlsaXN0J10rYmVzdAogICAgICAgIGVsaWYgbj09MjE6IG9wdHM9WyctLXllcy1wbGF5bGlzdCcsJy0tcGxheWxpc3QtZW5kJywnNSddK2Jlc3QKICAgICAgICBlbGlmIG49PTIyOgogICAgICAgICAgICBkPXByb21wdCgnVXBsb2FkIGRhdGUgKFlZWVlNTUREKTogJykKICAgICAgICAgICAgaWYgbGVuKGQpIT04IG9yIG5vdCBkLmlzZGlnaXQoKTogcHJpbnQoJ0ludmFsaWQgZGF0ZS4nKTsgcHJvbXB0KCdQcmVzcyBFbnRlci4uLicpOyBjb250aW51ZQogICAgICAgICAgICBvcHRzPVsnLS15ZXMtcGxheWxpc3QnLCctLWRhdGUnLGRdK2Jlc3QKICAgICAgICBlbGlmIG49PTIzOiBvcHRzPVsnLS13cml0ZS10aHVtYm5haWwnLCctLWFsbC10aHVtYm5haWxzJywnLS1za2lwLWRvd25sb2FkJ10KICAgICAgICBlbGlmIG49PTI0OiBvcHRzPVsnLS1zcG9uc29yYmxvY2stcmVtb3ZlJywnYWxsJ10rYmVzdAogICAgICAgIGVsaWYgbj09MjU6IG9wdHM9WyctLXNwbGl0LWNoYXB0ZXJzJ10rYmVzdAogICAgICAgIGVsaWYgbj09MjY6IG9wdHM9WyctLWxpdmUtZnJvbS1zdGFydCddK2Jlc3QKICAgICAgICBlbGlmIG49PTI3OgogICAgICAgICAgICBwPXByb21wdCgnUGF0aCB0byBjb29raWVzLnR4dDogJykKICAgICAgICAgICAgaWYgbm90IFBhdGgocCkuaXNfZmlsZSgpOiBwcmludCgnQ29va2llIGZpbGUgbm90IGZvdW5kLicpOyBwcm9tcHQoJ1ByZXNzIEVudGVyLi4uJyk7IGNvbnRpbnVlCiAgICAgICAgICAgIG9wdHM9WyctLWNvb2tpZXMnLHBdK2Jlc3QKICAgICAgICBlbGlmIG49PTI4OiBvcHRzPVsnLUYnXQogICAgICAgIHJ1bihjb21tb24rb3B0cytbJy0tJyx1cmxdKTsgcHJvbXB0KCdQcmVzcyBFbnRlciB0byByZXR1cm4uLi4nKQppZiBfX25hbWVfXz09J19fbWFpbl9fJzogcmFpc2UgU3lzdGVtRXhpdChtYWluKCkpCg=='))
# Quote executable and path; forward all arguments.
$launcher = '@echo off' + "`r`n" + '"' + $pythonPath + '" "' + $app + '" %*' + "`r`n"
[IO.File]::WriteAllText($target, $launcher, [Text.Encoding]::Default)
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
if (($userPath -split ';') -notcontains $bin) {
  $answer = Read-Host "Add $bin to your user PATH? [y/N]"
  if ($answer -match '^(y|yes)$') {
    $newPath = if ([string]::IsNullOrWhiteSpace($userPath)) { $bin } else { $userPath.TrimEnd(';') + ';' + $bin }
    [Environment]::SetEnvironmentVariable('Path',$newPath,'User')
    $env:Path += ';' + $bin
  }
}
Write-Host "Installed: $target"
Write-Host "Run $name in a new terminal, or run the full launcher path above."
