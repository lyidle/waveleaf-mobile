package app.waveleaf.mobile

import android.content.Intent
import androidx.media3.common.*
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService
import app.waveleaf.mobile.data.Listening

class PlaybackService : MediaSessionService() {
    companion object {
        var active = false
            private set
    }

    private val history by lazy { Listening(applicationContext) }
    private lateinit var session: MediaSession

    override fun onCreate() {
        super.onCreate()
        val attributes =
            AudioAttributes.Builder()
                .setUsage(C.USAGE_MEDIA)
                .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
                .build()
        val player =
            ExoPlayer.Builder(this)
                .setAudioAttributes(attributes, true)
                .setHandleAudioBecomingNoisy(true)
                .build()
        player.addListener(
            object : Player.Listener {
                override fun onEvents(player: Player, events: Player.Events) {
                    if (events.contains(Player.EVENT_MEDIA_ITEM_TRANSITION)) history.finished()
                    if (
                        player.isPlaying &&
                            events.containsAny(
                                Player.EVENT_MEDIA_ITEM_TRANSITION,
                                Player.EVENT_IS_PLAYING_CHANGED,
                            )
                    ) {
                        player.currentMediaItem?.mediaId?.let(history::started)
                    }
                    if (
                        events.containsAny(
                            Player.EVENT_MEDIA_ITEM_TRANSITION,
                            Player.EVENT_IS_PLAYING_CHANGED,
                            Player.EVENT_POSITION_DISCONTINUITY,
                            Player.EVENT_PLAYBACK_STATE_CHANGED,
                        )
                    ) {
                        saveProgress(this@PlaybackService, player)
                    }
                }
            }
        )
        session = MediaSession.Builder(this, player).build()
        active = true
    }

    @androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? =
        if (controllerInfo.packageName == packageName || controllerInfo.isTrusted) session else null

    override fun onTaskRemoved(rootIntent: Intent?) {
        saveProgress(this, session.player)
        if (!session.player.playWhenReady || session.player.playbackState == Player.STATE_ENDED)
            stopSelf()
        else super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        active = false
        saveProgress(this, session.player)
        session.player.release()
        session.release()
        history.close()
        super.onDestroy()
    }
}
