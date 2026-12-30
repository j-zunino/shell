pragma Singleton

import Quickshell

// Builds Items from source fields with a normalized title `key`.
Singleton {
    id: root

    function create(fields) {
        const item = Object.assign({}, fields);
        item.key = Matcher.normalize(item.title ?? "");
        return item;
    }
}
