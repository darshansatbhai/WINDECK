const { createSessionManager } = require('windows-media-sessions');

/**
 * Watches the Windows media sessions (the same data the keyboard media keys
 * use) and pushes the active track to the phone and the desktop UI.
 *
 * windows-media-sessions returns flat sessions:
 *   { title, artist, albumTitle, sourceAppDisplayName, playbackStatus: 'playing', ... }
 * `playbackStatus` is a STRING, not a number. Older builds of WinDeck read
 * `playbackInfo.playbackStatus` and `mediaProperties.title`, which never exist,
 * so every track showed as "Nothing playing". The payload below keeps the old
 * numeric `playbackStatus` (4 / 5 / 0) for the widgets that still check it, and
 * adds `isPlaying` plus `status` for new code.
 */
function toPayload(session) {
    if (!session) {
        return {
            title: null,
            artist: '',
            albumTitle: '',
            sourceApp: '',
            playbackStatus: 0,
            isPlaying: false,
            status: 'stopped',
            thumbnail: null,
            positionMs: 0,
            durationMs: 0,
        };
    }
    const status = session.playbackStatus || 'stopped';
    const playing = status === 'playing';
    return {
        title: session.title || 'Unknown Title',
        artist: session.artist || '',
        albumTitle: session.albumTitle || '',
        sourceApp: session.sourceAppDisplayName || session.sourceAppUserModelId || '',
        playbackStatus: playing ? 4 : 5,
        isPlaying: playing,
        status: status,
        canSkipNext: session.controls ? !!session.controls.canSkipNext : true,
        canSkipPrevious: session.controls ? !!session.controls.canSkipPrevious : true,
        thumbnail: session.thumbnail || null,
        positionMs: session.timeline ? (session.timeline.positionMs || 0) : 0,
        durationMs: session.timeline ? (session.timeline.durationMs || 0) : 0,
    };
}

function pickSession(sessions) {
    const list = Array.isArray(sessions) ? sessions.filter(Boolean) : [];
    // A playing session wins; a paused one still gives the phone the track name.
    return (
        list.find((s) => s.playbackStatus === 'playing') ||
        list.find((s) => s.playbackStatus === 'paused') ||
        list.find((s) => s.playbackStatus === 'changing' || s.playbackStatus === 'opened') ||
        null
    );
}

function startMediaMonitor(io, onMedia) {
    const sessionManager = createSessionManager();
    let lastKey = null;
    let lastPayload = toPayload(null);

    function publish(sessions) {
        const payload = toPayload(pickSession(sessions));
        const key = JSON.stringify(payload);
        if (key === lastKey) return;
        lastKey = key;
        lastPayload = payload;
        io.emit('media-update', payload);
        if (typeof onMedia === 'function') {
            try { onMedia(payload); } catch (err) { console.error('[Media] callback failed:', err.message); }
        }
    }

    const unsubscribe = sessionManager.onSessionsChanged((sessions) => publish(sessions));

    // Push one snapshot right away so a phone that connects later is not left
    // on "Nothing playing" until the next track change.
    Promise.resolve()
        .then(() => sessionManager.getAllSessions())
        .then((sessions) => publish(sessions))
        .catch((err) => console.error('[Media] initial snapshot failed:', err.message));

    console.log('[Media] Monitor started');
    return {
        getSnapshot: () => lastPayload,
        stop: async () => {
            try { unsubscribe(); } catch (_) { /* already detached */ }
            try { await sessionManager.stop(); } catch (_) { /* backend already gone */ }
        },
    };
}

module.exports = { startMediaMonitor };
