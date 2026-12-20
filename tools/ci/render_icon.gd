# ============================================================================
# 文件：tools/ci/render_icon.gd
# 作用：CI 辅助脚本，使用 Godot 无头模式将 icon.svg 渲染为 256x256 PNG。
# 用法：godot --headless --path <临时目录> --script tools/ci/render_icon.gd -- <icon.svg> <out.png>
# ============================================================================
extends SceneTree


# 读取 SVG 参数、渲染为 256x256 PNG 并退出；失败时返回非零退出码。
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("用法：-- <icon.svg> <output.png>")
		quit(2)
		return
	var bytes := FileAccess.get_file_as_bytes(args[0])
	if bytes.is_empty():
		push_error("无法读取 SVG 文件：%s" % args[0])
		quit(1)
		return
	var image := Image.new()
	var load_error := image.load_svg_from_buffer(bytes, 1.0)
	if load_error != OK:
		push_error("渲染 SVG 失败：%s" % load_error)
		quit(1)
		return
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var save_error := image.save_png(args[1])
	if save_error != OK:
		push_error("保存 PNG 失败：%s" % save_error)
		quit(1)
		return
	quit(0)
