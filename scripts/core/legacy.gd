class_name Legacy
## The Legacy game mode: the earliest Toybox Mayhem there is, the standalone web build from 17 October 2026,
## unmodified. It ships inside the game. On Windows it plays inside the game's own window: an Edge app window is
## made a child of the game window (below a bar the game draws, with Back), by a small PowerShell helper that also
## closes it again. If that can't be set up (no Edge, no PowerShell) it opens in its own window like before.

const SRC := "res://assets/legacy/ToyboxMayhem-2026-10-17.html"
const DIR := "user://legacy"
const BAR := 56  # px at 1080p; the game draws the Back bar in this strip, the page sits below it

static var pid := -1


## Copies the build out of the package and opens it. Returns "embedded", "window" or "" if it couldn't.
static func open() -> String:
	var bytes := FileAccess.get_file_as_bytes(SRC)
	if bytes.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "/ToyboxMayhem-2026-10-17.html"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	var full := ProjectSettings.globalize_path(path)
	if OS.get_name() == "Windows":
		var url := "file:///" + full.replace("\\", "/").uri_encode().replace("%2F", "/").replace("%3A", ":")
		for root in [OS.get_environment("ProgramFiles(x86)"), OS.get_environment("ProgramFiles")]:
			var edge: String = root + "\\Microsoft\\Edge\\Application\\msedge.exe"
			if FileAccess.file_exists(edge):
				var ps := _helper(full.get_base_dir())
				if ps != "":
					var win := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE, 0)
					var bar := maxi(40, int(BAR * float(DisplayServer.window_get_size().y) / 1080.0))
					var stop := full.get_base_dir() + "\\stop.flag"
					DirAccess.remove_absolute(stop)
					pid = OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", ps,
						"-Parent", str(win), "-Edge", edge, "-Url", url, "-GamePid", str(OS.get_process_id()), "-Bar", str(bar), "-Stop", stop])
					if pid > 0:
						return "embedded"
				pid = -1
				return "window" if OS.create_process(edge, ["--app=" + url, "--start-maximized"]) > 0 else ""
	return "window" if OS.shell_open(full) == OK else ""


## Close the embedded page (the helper sees the flag, closes Edge and exits).
static func close() -> void:
	var stop := ProjectSettings.globalize_path(DIR) + "\\stop.flag"
	var f := FileAccess.open(DIR + "/stop.flag", FileAccess.WRITE)
	if f:
		f.close()
	pid = -1


static func _helper(dir: String) -> String:
	var path := dir + "\\embed.ps1"
	var f := FileAccess.open(DIR + "/embed.ps1", FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(HELPER)
	f.close()
	return path


const HELPER := """param([long]$Parent, [string]$Edge, [string]$Url, [int]$GamePid, [int]$Bar, [string]$Stop)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern IntPtr SetParent(IntPtr c, IntPtr p);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
'@
[void][W]::SetProcessDPIAware()
$prof = Join-Path $env:TEMP 'toybox-legacy-profile'
$p = Start-Process -FilePath $Edge -ArgumentList @("--app=$Url", "--user-data-dir=$prof", "--no-first-run", "--disable-features=msEdgeSidebar") -PassThru
$h = [IntPtr]::Zero
for ($i = 0; $i -lt 100 -and $h -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Milliseconds 150
  $p.Refresh()
  if ($p.HasExited) { break }
  $h = $p.MainWindowHandle
}
$par = [IntPtr]$Parent
if ($h -ne [IntPtr]::Zero) {
  $st = [W]::GetWindowLong($h, -16)
  $st = ($st -band (-bnot 0x00CF0000)) -band (-bnot 0x80000000)   # no caption / frame / popup
  $st = $st -bor 0x40000000 -bor 0x10000000                          # child, visible
  [void][W]::SetWindowLong($h, -16, $st)
  [void][W]::SetParent($h, $par)
}
while ($true) {
  Start-Sleep -Milliseconds 250
  if ((Test-Path $Stop) -or -not (Get-Process -Id $GamePid -ErrorAction SilentlyContinue) -or $p.HasExited -or -not [W]::IsWindow($par)) { break }
  if ($h -ne [IntPtr]::Zero) {
    $r = New-Object W+RECT
    [void][W]::GetClientRect($par, [ref]$r)
    [void][W]::SetWindowPos($h, [IntPtr]::Zero, 0, $Bar, $r.R - $r.L, [Math]::Max(100, $r.B - $r.T - $Bar), 0x0044)
  }
}
Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object { $_.CommandLine -like "*toybox-legacy-profile*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Remove-Item $Stop -ErrorAction SilentlyContinue
"""
