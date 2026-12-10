const { createSessionManager } = require('windows-media-sessions');

function startMediaMonitor(io, onMedia) {
    const sessionManager = createSessionManager();
    
    const unsubscribe = sessionManager.onSessionsChanged((sessions) => {
        if (sessions && sessions.length > 0) {
            // Find an active session (e.g., Spotify, Chrome/YouTube)
            const activeSession = sessions.find(s => s.playbackInfo && s.playbackInfo.playbackStatus === 4) || sessions[0];
            
            const mediaData = {
                title: activeSession.mediaProperties?.title || 'Unknown Title',
                artist: activeSession.mediaProperties?.artist || 'Unknown Artist',
                albumTitle: activeSession.mediaProperties?.albumTitle || '',
                sourceApp: activeSession.sourceAppUserModelId || 'Unknown App',
                playbackStatus: activeSession.playbackInfo?.playbackStatus || 0, // 4 = playing, 5 = paused
            };
            
            io.emit('media-update', mediaData);
            if (typeof onMedia === 'function') {
                try { onMedia(mediaData); } catch (err) { console.error('[Media] callback failed:', err.message); }
            }
        }
    });

    console.log('[Media] Monitor started');
    return async () => {
        unsubscribe();
        await sessionManager.stop();
    };
}

module.exports = { startMediaMonitor };
