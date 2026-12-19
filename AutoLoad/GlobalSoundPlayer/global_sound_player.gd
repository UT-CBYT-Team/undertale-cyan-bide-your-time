# ============================================================================
# 文件：AutoLoad/GlobalSoundPlayer/global_sound_player.gd
# 作用：全局多音轨音效播放器（Autoload：GlobalSoundPlayer）。
# 读码提示：对应的场景把一个 polyphony=128 的 AudioStreamPolyphonic 挂到 AudioStreamPlayer 上，因此可以叠加播放短音效。
# ============================================================================
#
extends AudioStreamPlayer


var play_back : AudioStreamPlaybackPolyphonic


# 如果播放器还没有开始播放就先 play()；之后取得 AudioStreamPlaybackPolyphonic，调用 play_stream() 叠加播放传入的音效。
func play_sound(_stream : AudioStream) -> void:
	if !playing :
		play()
	play_back = get_stream_playback()
	if (play_back):
		play_back.play_stream(_stream)
		
