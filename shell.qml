//@ pragma Env QS_CRASHREPORT_URL=https://github.com/caelestia-dots/shell/issues/new?template=crash.yml
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.background
import qs.modules.drawers
import qs.modules.lock
import qs.modules.pairing
import qs.modules.switcher
import qs.modules.webcam
import qs.daemons

ShellRoot {
    id: root

    settings.watchFiles: true

    Component.onCompleted: {
        // Force certain singletons to load on shell init instead of lazily
        Notifs;
        Players;
        Brightness;
        LibConfig;
        NightLight;
        Calendar; // reminders run even when the calendar is never opened
        KeepAwake;
        PowerModes; // applied even when the battery popout is never opened
        Pointers; // the settings of mice are there from the start
        AudioMirror;
        Todo; // reminders run even when the sidebar is never opened
        Weather.reload();

        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }

    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    // Modules
    Background {}
    Drawers {}
    Switcher {}
    Pairing {}
    WebcamMirror {}

    Loader {
        active: Config.lock.enabled
        sourceComponent: Lock {}
    }

    // Daemons
    Shortcuts {}
    CaptureTools {}
    IpcReceiver {}
    BatteryMonitor {}
    BlurController {}
    GameMode {}
    IdleInhibit {}
    IdleMonitors {}
}
