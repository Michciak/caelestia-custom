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

    // Text to open the launcher with, e.g. ">clip "; the launcher clears it
    property string launcherRequest
    // What is typed in the open launcher
    property string launcherText

    // Open sidebar tab: "notifs", "todo", "timer" or "shelf"
    property string sidebarTab: "notifs"

    // The sidebar is open for files being dragged in or out: no focus grab, it goes away once the pointer has left it
    property bool fileDrag
    // The files are being dragged out of it, which closing it would cut short
    property bool shelfDrag

    onSidebarChanged: {
        if (!sidebar)
            fileDrag = false;
    }
    // Being used for something else
    onSidebarTabChanged: {
        if (sidebar && !shelfDrag)
            fileDrag = false;
    }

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
