pragma Singleton

import Quickshell

Singleton {
    id: root

    function create(fields) {
        const item = Object.assign({}, fields);
        item.key = Matcher.normalize(item.title ?? "");
        return item;
    }
}
