import QtQuick
import qs.config
import qs.features.picker
import qs.services

Source {
    id: root

    items: [
        {
            id: "command:open-clipboard",
            title: "Open clipboard",
            keywords: ["clipboard", "history", "clip"],
            glyph: Icons.clip,
            actions: [{
                id: "open",
                label: "Open",
                run: ctx => ctx.open("clipboard")
            }]
        },
        {
            id: "command:open-calculator",
            title: "Open calculator",
            keywords: ["calculator", "calc", "math"],
            glyph: Icons.calc,
            actions: [{
                id: "open",
                label: "Open",
                run: ctx => ctx.open("calculator")
            }]
        },
        {
            id: "command:clear-clipboard",
            title: "Clear clipboard",
            keywords: ["clear", "wipe", "clipboard", "delete"],
            glyph: Icons.clip,
            actions: [{
                id: "clear",
                label: "Clear",
                confirm: true,
                run: ctx => {
                    ctx.close();
                    ClipboardWipe.wipe();
                }
            }]
        },
        {
            id: "command:refresh-rates",
            title: "Refresh exchange rates",
            keywords: ["refresh", "exchange", "rates", "currency", "qalc"],
            glyph: Icons.calc,
            actions: [{
                id: "refresh",
                label: "Refresh",
                run: ctx => {
                    ctx.close();
                    ExchangeRates.refresh(ok => ctx.notify(ok ? "Exchange rates updated" : "Couldn't update exchange rates"));
                }
            }]
        }
    ]
}
