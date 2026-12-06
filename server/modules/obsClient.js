'use strict';

// Minimal obs-websocket v5 client used by the phone's OBS tiles.
// OBS 28+ ships the server; it is disabled by default at 127.0.0.1:4455.

const WebSocket = require('ws');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const os = require('os');

const CONFIG_DIR = path.join(os.homedir(), '.windeck');
const CONFIG_PATH = path.join(CONFIG_DIR, 'obs.json');

const DEFAULTS = {
    host: '127.0.0.1',
    port: 4455,
    password: '',
    micSource: 'Mic/Aux',
    camSource: 'Video Capture Device'
};

let socket = null;
let identified = false;
let connectPromise = null;
let seq = 0;
const pending = new Map();

function readConfig() {
    try {
        return Object.assign({}, DEFAULTS, JSON.parse(fs.readFileSync(CONFIG_PATH, 'utf8')));
    } catch (err) {
        return Object.assign({}, DEFAULTS);
    }
}

function writeConfig(partial) {
    try {
        const merged = Object.assign({}, readConfig(), partial || {});
        fs.mkdirSync(CONFIG_DIR, { recursive: true });
        fs.writeFileSync(CONFIG_PATH, JSON.stringify(merged, null, 2));
        return merged;
    } catch (err) {
        console.error('[OBS] Could not save config:', err.message);
        return null;
    }
}

function request(requestType, requestData) {
    return new Promise((resolve, reject) => {
        if (!socket || !identified) return reject(new Error('OBS not connected'));
        const requestId = 'wd-' + (++seq);
        const timer = setTimeout(() => {
            pending.delete(requestId);
            reject(new Error('OBS request timed out: ' + requestType));
        }, 4000);
        pending.set(requestId, { resolve, reject, timer });
        socket.send(JSON.stringify({ op: 6, d: { requestType, requestId, requestData: requestData || {} } }));
    });
}

function reset() {
    identified = false;
    connectPromise = null;
    if (socket) {
        try { socket.removeAllListeners(); socket.terminate(); } catch (e) { /* ignore */ }
    }
    socket = null;
    for (const entry of pending.values()) {
        clearTimeout(entry.timer);
        entry.reject(new Error('OBS disconnected'));
    }
    pending.clear();
}

function connect(cfg) {
    if (identified && socket && socket.readyState === WebSocket.OPEN) return Promise.resolve();
    if (connectPromise) return connectPromise;

    connectPromise = new Promise((resolve, reject) => {
        const url = 'ws://' + cfg.host + ':' + cfg.port;
        const ws = new WebSocket(url);
        socket = ws;

        const fail = (err) => {
            reset();
            reject(err instanceof Error ? err : new Error(String(err)));
        };
        const timer = setTimeout(() => fail(new Error('OBS connection timed out (' + url + ')')), 4000);

        ws.on('message', (raw) => {
            let msg;
            try { msg = JSON.parse(raw.toString()); } catch (e) { return; }

            if (msg.op === 0) {
                const hello = msg.d || {};
                const auth = hello.authentication;
                const identify = { rpcVersion: 1, eventSubscriptions: 0 };
                if (auth) {
                    if (!cfg.password) return fail(new Error('OBS requires a password'));
                    const secret = crypto.createHash('sha256').update(cfg.password + auth.salt).digest('base64');
                    identify.authentication = crypto.createHash('sha256').update(secret + auth.challenge).digest('base64');
                }
                ws.send(JSON.stringify({ op: 1, d: identify }));
                return;
            }

            if (msg.op === 2) {
                identified = true;
                clearTimeout(timer);
                resolve();
                return;
            }

            if (msg.op === 7) {
                const data = msg.d || {};
                if (data.requestStatus && data.requestStatus.result === false) {
                    const entry = pending.get(data.requestId);
                    if (entry) {
                        clearTimeout(entry.timer);
                        pending.delete(data.requestId);
                        entry.reject(new Error(data.requestStatus.comment || 'OBS rejected the request'));
                    }
                }
                return;
            }

            if (msg.op === 9) return; // RequestResponse

            if (msg.op === 5) {
                const entry = pending.get(msg.d && msg.d.requestId);
                if (entry) {
                    clearTimeout(entry.timer);
                    pending.delete(msg.d.requestId);
                    entry.resolve(msg.d.responseData || {});
                }
            }
        });

        ws.on('error', (err) => { clearTimeout(timer); fail(err); });
        ws.on('close', () => { clearTimeout(timer); reset(); });
    });

    return connectPromise;
}

async function execute(action) {
    const cfg = readConfig();
    try {
        await connect(cfg);

        switch (action) {
            case 'obs-mic-toggle': {
                const name = cfg.micSource;
                const state = await request('GetInputMute', { inputName: name });
                await request('SetInputMute', { inputName: name, inputMuted: !state.inputMuted });
                return { success: true, message: state.inputMuted ? 'Mic on' : 'Mic muted' };
            }
            case 'obs-cam-toggle': {
                const scene = await request('GetCurrentProgramScene');
                const list = await request('GetSceneItemList', { sceneName: scene.currentProgramSceneName });
                const item = (list.sceneItems || []).find((i) => i.sourceName === cfg.camSource);
                if (!item) return { success: false, message: 'Camera source not found: ' + cfg.camSource };
                await request('SetSceneItemEnabled', {
                    sceneName: scene.currentProgramSceneName,
                    sceneItemId: item.sceneItemId,
                    sceneItemEnabled: !item.sceneItemEnabled
                });
                return { success: true, message: item.sceneItemEnabled ? 'Camera off' : 'Camera on' };
            }
            case 'obs-stream-toggle': {
                const status = await request('GetStreamStatus');
                if (status.outputActive) await request('StopStream');
                else await request('StartStream');
                return { success: true, message: status.outputActive ? 'Stream stopped' : 'Stream started' };
            }
            case 'obs-record-toggle': {
                const status = await request('GetRecordStatus');
                if (status.outputActive) await request('StopRecord');
                else await request('StartRecord');
                return { success: true, message: status.outputActive ? 'Recording stopped' : 'Recording started' };
            }
            case 'obs-replay-save': {
                await request('SaveReplayBuffer');
                return { success: true, message: 'Replay saved' };
            }
            case 'obs-scene-next': {
                const list = await request('GetSceneList');
                const names = (list.scenes || []).map((s) => s.sceneName).reverse();
                if (!names.length) return { success: false, message: 'No scenes in OBS' };
                const idx = names.indexOf(list.currentProgramSceneName);
                const next = names[(idx + 1) % names.length];
                await request('SetCurrentProgramScene', { sceneName: next });
                return { success: true, message: 'Scene: ' + next };
            }
            default:
                return { success: false, message: 'Unknown OBS action: ' + action };
        }
    } catch (err) {
        console.error('[OBS]', action, err.message);
        reset();
        return { success: false, message: err.message };
    }
}

module.exports = { execute, readConfig, writeConfig };
