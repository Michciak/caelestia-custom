import Quickshell

PersistentProperties {
    required property ShellScreen modelData

    // Drawer visibilities
    property bool bar
    property bool osd
    property bool session
    property bool launcher
    property bool dashboard
    property bool utilities
    property bool sidebar

    // Name of the open launcher folder, empty for the normal app list
    property string launcherFolder

    // Dashboard state
    property int dashboardTab
    property date dashboardDate: new Date()
    // Set to a tab key (e.g. "calendar") to open that tab; the dashboard clears it
    property string dashboardTabRequest
    // Day selected in the Calendar tab
    property date calendarSelected: new Date()
    // Dashboard opened from the bar clock: close it a few seconds after the cursor moves away
    property bool dashboardAutoClose
}
