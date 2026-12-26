import Quickshell
import qs.services

// One window per screen, of which only the one it was opened on is shown, and only then is the camera on
Variants {
    model: Screens.screens

    WebcamWindow {}
}
