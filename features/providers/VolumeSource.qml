import QtQuick
import qs.config
import qs.features.picker
import qs.services

Source {
    id: root

    // Static items participate in normal matching for partial input; match()
    // only builds complete commands and invalid-argument hints.
    items: Volume.ready ? [root.statusItem(), root.muteItem(), root.unmuteItem()] : []
    match: parsed => root.buildItems(parsed)

    function buildItems(parsed) {
        const text = String(parsed.text ?? "");
        const lower = text.toLowerCase();
        if (!lower)
            return [];

        const head = String(parsed.head ?? "").toLowerCase();
        const rest = String(parsed.rest ?? "").trim();
        const lowerRest = rest.toLowerCase();

        if (rest === "" && head === "mute")
            return root.readyOrUnavailable(root.muteItem());
        if (rest === "" && head === "unmute")
            return root.readyOrUnavailable(root.unmuteItem());
        if (head !== "volume")
            return [];

        if (rest === "")
            return root.readyOrUnavailable(root.statusItem());

        const numeric = lowerRest.match(/^(\d+)%?$/);
        if (numeric) {
            const value = Number(numeric[1]);
            if (Number.isInteger(value) && value >= 0 && value <= 100)
                return root.readyOrUnavailable(root.setItem(value));
            return [root.invalidItem()];
        }

        if (lowerRest === "mute")
            return root.readyOrUnavailable(root.muteItem());
        if (lowerRest === "unmute")
            return root.readyOrUnavailable(root.unmuteItem());
        if (lowerRest === "toggle")
            return root.readyOrUnavailable(root.toggleItem());

        return [root.invalidItem()];
    }

    function readyOrUnavailable(item) {
        return [Volume.ready ? item : root.unavailableItem()];
    }

    function unavailableItem() {
        if (!Volume.hasSink) {
            return {
                id: "volume:no-sink",
                title: "No audio sink",
                subtitle: "No default audio sink is available",
                glyph: Icons.volume,
                actions: []
            };
        }

        return {
            id: "volume:not-ready",
            title: "Audio sink not ready",
            subtitle: "Waiting for the default audio sink",
            glyph: Icons.volume,
            actions: []
        };
    }

    function invalidItem() {
        return {
            id: "volume:invalid",
            title: "Invalid volume command",
            subtitle: "Use: volume | volume <0-100>% | volume mute | volume unmute | volume toggle | mute | unmute",
            glyph: Icons.volume,
            actions: []
        };
    }

    function statusItem() {
        const muted = Volume.muted;
        return {
            id: "volume:status",
            title: "Volume " + Volume.level + "%",
            subtitle: muted ? "Muted — Enter to unmute" : "Unmuted — Enter to mute",
            keywords: ["volume", "sound", "audio"],
            glyph: Icons.volume,
            actions: [{
                id: "toggle-mute",
                label: "Toggle mute",
                run: ctx => {
                    ctx.close();
                    Volume.toggleMuted();
                }
            }]
        };
    }

    function setItem(value) {
        return {
            id: "volume:set",
            title: "Set volume to " + value + "%",
            subtitle: Volume.muted ? "Sink is muted" : "",
            glyph: Icons.volume,
            actions: [{
                id: "set-volume",
                label: "Set volume",
                run: ctx => {
                    ctx.close();
                    Volume.setLevel(value);
                }
            }]
        };
    }

    function muteItem() {
        return {
            id: "volume:mute",
            title: "Mute",
            keywords: ["mute", "sound", "audio"],
            glyph: Icons.volume,
            actions: [{
                id: "mute",
                label: "Mute",
                run: ctx => {
                    ctx.close();
                    Volume.setMuted(true);
                }
            }]
        };
    }

    function unmuteItem() {
        return {
            id: "volume:unmute",
            title: "Unmute",
            keywords: ["unmute", "sound", "audio"],
            glyph: Icons.volume,
            actions: [{
                id: "unmute",
                label: "Unmute",
                run: ctx => {
                    ctx.close();
                    Volume.setMuted(false);
                }
            }]
        };
    }

    function toggleItem() {
        return {
            id: "volume:toggle",
            title: "Toggle mute",
            glyph: Icons.volume,
            actions: [{
                id: "toggle",
                label: "Toggle mute",
                run: ctx => {
                    ctx.close();
                    Volume.toggleMuted();
                }
            }]
        };
    }
}
