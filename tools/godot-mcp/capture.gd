extends SceneTree

# This MCP action is always headless. The renderer can only be created
# through the private-desktop launcher. Never fall back to a normal window.
# Keep cancellation scoped to this job even if the MCP kills the headless parent.
const WATCH := """
import ctypes as c, pathlib, runpy, sys, threading
sys.argv.pop(0)
k = c.WinDLL('kernel32', use_last_error=True)
k.OpenProcess.restype = c.c_void_p
parent = k.OpenProcess(0x100000, False, int(sys.argv[-1]))
if not parent: raise c.WinError(c.get_last_error())
cancel = pathlib.Path(sys.argv[-2]) / 'cancel'
def watch():
    if k.WaitForSingleObject(c.c_void_p(parent), 0xffffffff) == 0:
        cancel.touch()
threading.Thread(target=watch,daemon=True).start()
runpy.run_path(sys.argv[0],run_name='__main__')
"""
const ACTION := "classic.capture_charge"
const LAUNCHER_HASH := "086311b05455b64f1384a657e1478a306057400c1a7988f67e0f23e83751de46"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var home := OS.get_environment("CODEX_HOME")
	if home.is_empty() or not FileAccess.file_exists(home.path_join("skills/godot-visual-validation/scripts/desktop.py")):
		home = "E:/zhanggenhua/codex"
	var launcher := home.path_join("skills/godot-visual-validation/scripts/desktop.py")
	if OS.get_name() != "Windows" or DisplayServer.get_name() != "headless" or home.is_empty() \
			or not FileAccess.file_exists(launcher) or FileAccess.get_sha256(launcher) != LAUNCHER_HASH:
		_fail("Private desktop launcher missing or changed. Check CODEX_HOME and review desktop.py.")
		return
	var project := ProjectSettings.globalize_path("res://")
	var temp := OS.get_environment("TEMP")
	if not temp.is_absolute_path() or temp.to_lower().begins_with(project.to_lower()):
		_fail("Expected external TEMP")
		return
	var dest := temp.path_join("xu-charge-" + Crypto.new().generate_random_bytes(8).hex_encode())
	var log := dest.path_join("render.log")
	var driver := ProjectSettings.globalize_path("res://tools/godot-mcp/capture_charge.gd")
	print("CHECK_PROGRESS ", JSON.stringify({"phase":"isolated-render","output":dest}))
	var start := Time.get_ticks_msec()
	var output := []
	var code := OS.execute("python.exe", PackedStringArray([
		"-I", "-B", "-X", "utf8", "-c", WATCH, launcher, "--godot", OS.get_executable_path(),
		"--project", project.trim_suffix("/"), "--script", driver, "--log", log,
		"--timeout", "78", "--max-fps", "0", "--disable-vsync", "--size", "1280x720",
		"--", dest, str(OS.get_process_id())
	]), output, true, false)
	var elapsed := Time.get_ticks_msec() - start
	var trace := str(output[0]) if output else ""
	if code != 0 or not trace.begins_with("GodotTest_") or not FileAccess.file_exists(log) \
			or not FileAccess.get_file_as_string(log).contains("CAPTURE_COMPLETE"):
		_fail("Isolated capture failed. " + log + " " + trace.right(1400))
		return
	print("CHECK_PROGRESS ", JSON.stringify({"phase":"encode","output":dest}))
	var video := dest.path_join("charge.mp4")
	output.clear()
	code = OS.execute("ffmpeg.exe", PackedStringArray(["-nostdin","-v","error","-n",
		"-framerate","60","-i",dest.path_join("r3-%03d.png"),"-frames:v","64",
		"-c:v","libx264","-preset","veryfast","-crf","15","-pix_fmt","yuv420p",video]),output,true,false)
	if code != 0 or not FileAccess.file_exists(video):
		_fail("Encoding failed " + str(output))
		return
	print("CHECK_RESULT ", JSON.stringify({"action":ACTION,"project":project,
		"main":ProjectSettings.get_setting("application/run/main_scene"),"output":dest,
		"desktop":trace.get_slice(" ",0),"frames_per_view":64,"fps":60,"angles":[0,23],
		"render_ms":elapsed,"total_ms":Time.get_ticks_msec()-start,"video":video}))
	quit()


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)


