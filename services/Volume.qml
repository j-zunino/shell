pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default audio sink state and controls. PwObjectTracker keeps the tracked sink
// populated and follows changes to the default device.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool hasSink: root.sink !== null
    readonly property bool ready: root.hasSink && root.sink.ready && !!root.sink.audio
    readonly property int level: root.ready ? Math.round(root.sink.audio.volume * 100) : 0
    readonly property bool muted: root.ready ? root.sink.audio.muted : false

    function setLevel(percent) {
        if (!root.ready)
            return;
        const value = Number(percent) / 100;
        if (!Number.isFinite(value) || value < 0 || value > 1)
            return;
        root.sink.audio.volume = value;
    }

    function setMuted(value) {
        if (!root.ready)
            return;
        root.sink.audio.muted = !!value;
    }

    function toggleMuted() {
        if (!root.ready)
            return;
        root.sink.audio.muted = !root.sink.audio.muted;
    }

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }
}
