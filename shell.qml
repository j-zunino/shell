import Quickshell
import qs.features.picker
import qs.features.providers

ShellRoot {
    PickerWindow {
        providers: [
            AppsProvider {}
        ]
    }
}
