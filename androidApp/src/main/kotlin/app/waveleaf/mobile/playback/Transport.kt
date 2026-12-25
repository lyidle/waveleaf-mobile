package app.waveleaf.mobile

import android.app.Application
import android.content.*
import androidx.compose.runtime.*
import androidx.core.content.ContextCompat
import androidx.core.content.edit
import androidx.media3.common.*
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import app.waveleaf.mobile.core.Song

/** Media3 owns playback. The UI reads the clock only while a visible timeline needs it. */
class Transport(private val app: Application, private val notice: (String) -> Unit) :
    Player.Listener {
    private val prefs = app.getSharedPreferences(SESSION, Context.MODE_PRIVATE)
    private var player: MediaController? = null
    private var paused: PausedQueue? = PausedQueue(app)
    private var pending: ((MediaController) -> Unit)? = null
    private var releasePending: (() -> Unit)? = null
    var current by mutableStateOf("")
        private set

    var playing by mutableStateOf(false)
        private set

    var duration by mutableLongStateOf(0)
        private set

    var seekRevision by mutableIntStateOf(0)
        private set

    var ids by mutableStateOf<List<String>>(emptyList())
        private set

    var mode by mutableIntStateOf(prefs.getInt("mode", 0).coerceIn(0, 3))
        private set

    val modeLabel
        get() = listOf("顺序播放", "列表循环", "单曲循环", "随机播放")[mode]

    private fun connect(action: (MediaController) -> Unit) {
        player?.let {
            action(it)
            return
        }
        pending = action
        if (releasePending != null) return
        val token = SessionToken(app, ComponentName(app, PlaybackService::class.java))
        val future = MediaController.Builder(app, token).buildAsync()
        releasePending = { MediaController.releaseFuture(future) }
        future.addListener(
            {
                if (releasePending == null) return@addListener
                releasePending = null
                val next = pending
                pending = null
                try {
                    val connected = future.get()
                    player = connected
                    connected.addListener(this)
                    setMode(connected)
                    next?.invoke(connected)
                    sync(connected, true)
                } catch (_: Exception) {
                    notice("无法连接播放器，请重试")
                }
            },
            ContextCompat.getMainExecutor(app),
        )
    }

    fun restore(index: Map<String, Song>) {
        paused?.load(index)
        syncPaused()
        if (PlaybackService.active) resume {}
    }

    private fun syncPaused() {
        val queue = paused ?: return
        current = queue.current
        ids = queue.ids
        duration = queue.duration
        seekRevision++
    }

    private fun resume(action: (MediaController) -> Unit) = connect { c ->
        paused?.applyTo(c)
        paused = null
        action(c)
    }

    fun start(songs: List<Song>, target: Song) {
        val at = songs.indexOfFirst { it.id == target.id }
        if (at < 0) return
        connect { c ->
            c.setMediaItems(songs.map { it.item() }, at, 0L)
            paused = null
            c.prepare()
            c.play()
        }
    }

    fun toggle() = resume { c ->
        if (c.playWhenReady && c.playbackState != Player.STATE_ENDED) {
            c.pause()
            return@resume
        }
        if (c.playbackState == Player.STATE_ENDED) c.seekToDefaultPosition(0)
        if (c.playbackState == Player.STATE_IDLE) c.prepare()
        c.play()
    }

    fun select(id: String) {
        val at = ids.indexOf(id)
        if (at < 0) return
        resume { c ->
            c.seekToDefaultPosition(at)
            c.prepare()
            c.play()
        }
    }

    fun skip(forward: Boolean) = resume { c ->
        if (c.mediaItemCount == 0) return@resume
        if (forward) {
            if (c.hasNextMediaItem()) c.seekToNextMediaItem() else c.seekToDefaultPosition(0)
        } else {
            if (c.hasPreviousMediaItem()) c.seekToPreviousMediaItem()
            else c.seekToDefaultPosition(c.mediaItemCount - 1)
        }
        c.prepare()
        c.play()
    }

    fun enqueue(song: Song, next: Boolean) {
        if (song.id == current) {
            notice("这首歌正在队列中")
            return
        }
        val dormant = paused
        if (dormant != null) {
            dormant.enqueue(song, next)
            syncPaused()
        } else {
            val c = player ?: return
            val old = ids.indexOf(song.id)
            val destination =
                if (next && ids.isNotEmpty()) c.currentMediaItemIndex + 1 else ids.size
            if (old < 0) c.addMediaItem(destination, song.item())
            else c.moveMediaItem(old, if (old < destination) destination - 1 else destination)
        }
        notice(if (next) "已设为下一首" else "已加入队尾")
    }

    fun append(songs: List<Song>) {
        val tail = songs.filterNot { it.id == current }.distinctBy { it.id }
        if (tail.isEmpty()) {
            notice("这首歌正在队列中")
            return
        }
        val dormant = paused
        if (dormant != null) {
            dormant.append(tail)
            syncPaused()
        } else {
            val controller = player ?: return
            controller.appendTracks(tail)
        }
        notice("已加入队尾")
    }

    fun remove(id: String) {
        val at = ids.indexOf(id)
        if (at < 0) return
        paused?.let {
            it.remove(id)
            syncPaused()
            return
        }
        player?.removeMediaItem(at)
    }

    fun position() = player?.currentPosition?.coerceAtLeast(0) ?: paused?.position ?: 0L

    fun seek(milliseconds: Long) {
        val target = milliseconds.coerceAtLeast(0)
        paused?.let {
            it.seek(target)
            seekRevision++
            return
        }
        player?.seekTo(target)
    }

    fun nextMode() {
        mode = (mode + 1) % 4
        prefs.edit { putInt("mode", mode) }
        player?.let(::setMode)
    }

    private fun setMode(p: Player) {
        p.repeatMode =
            when (mode) {
                1,
                3 -> Player.REPEAT_MODE_ALL
                2 -> Player.REPEAT_MODE_ONE
                else -> Player.REPEAT_MODE_OFF
            }
        p.shuffleModeEnabled = mode == 3
    }

    override fun onEvents(player: Player, events: Player.Events) {
        sync(player, events.contains(Player.EVENT_TIMELINE_CHANGED))
    }

    private fun sync(p: Player, queueChanged: Boolean) {
        playing = p.isPlaying
        current = p.currentMediaItem?.mediaId.orEmpty()
        duration = p.duration.coerceAtLeast(0)
        seekRevision++
        if (queueChanged) {
            val next = List(p.mediaItemCount) { p.getMediaItemAt(it).mediaId }
            if (ids != next) {
                ids = next
                prefs.edit { putString("queue", ids.joinToString("\n")) }
            }
        }
    }

    override fun onPlayerError(error: PlaybackException) {
        notice("播放失败，请检查音频格式和文件权限")
    }

    fun save() {
        player?.let { saveProgress(app, it) }
    }

    fun release() {
        releasePending?.invoke()
        releasePending = null
        pending = null
        save()
        player?.removeListener(this)
        player?.release()
        player = null
    }
}
