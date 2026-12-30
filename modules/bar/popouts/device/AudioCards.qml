import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards

// Volume and codec of headphones or a speaker, and whether they are what the sound goes to and comes from
SmoothColumn {
    id: root

    required property BluetoothDevice device
    readonly property PwNode sink: Audio.sinks.find(isOwn) ?? null
    readonly property PwNode mic: Audio.sources.find(isOwn) ?? null
    property bool shown: !!sink || switching

    // Its sound card, and the best codec first
    property string card
    property string profile
    property var codecs: []
    property string wanted // The profile it is on the way to
    readonly property bool switching: !!wanted

    // How things are, and how they were before the change, as its sound is gone for a moment then
    readonly property var now: sink && !switching ? ({
            volume: sink.audio?.volume ?? 0,
            muted: sink.audio?.muted ?? false,
            isOutput: Audio.sink === sink,
            output: nameOf(Audio.sink),
            hasMic: !!mic,
            isInput: !!mic && Audio.source === mic,
            input: nameOf(Audio.source)
        }) : null
    property var last: ({
            volume: 0,
            muted: false,
            isOutput: false,
            output: "",
            hasMic: false,
            isInput: false,
            input: ""
        })

    function isOwn(node: PwNode): bool {
        return !!root.device && /^bluez_/.test(node?.name ?? "") && node.name.replace(/_/g, ":").includes(root.device.address);
    }

    function nameOf(node: PwNode): string {
        if (!node)
            return Tr.trCtx("None", "audio device");
        if (node === sink || node === mic)
            return Tr.tr("This device");
        return /^alsa_.*pci-/.test(node.name) ? Tr.tr("Laptop") : node.description || node.name;
    }

    // Something to use instead: the laptop's own if there is
    function another(nodes: list<PwNode>, own: PwNode, builtIn: var): PwNode {
        const others = nodes.filter(n => n !== own);
        return others.find(n => builtIn.test(n.name)) ?? others.find(n => /^alsa_/.test(n.name)) ?? others[0] ?? null;
    }

    function readCards(text: string): void {
        const found = JSON.parse(text).find(c => c.properties["api.bluez5.address"] === device?.address);
        card = found?.name ?? "";
        profile = found?.active_profile ?? "";

        const next = Object.entries(found?.profiles ?? {}).filter(([id, p]) => id.startsWith("a2dp") && p.available).sort((a, b) => b[1].priority - a[1].priority).map(([id, p]) => ({
                    id,
                    text: /codec ([^)]+)/.exec(p.description)?.[1] ?? "A2DP"
                }));
        if (JSON.stringify(next) !== JSON.stringify(codecs))
            codecs = next;
    }

    function describe(codec: string): string {
        switch (codec) {
        case "LDAC":
            return Tr.tr("Best sound, needs a strong signal");
        case "aptX HD":
            return Tr.tr("Very good sound, needs a strong signal");
        case "aptX":
        case "AAC":
            return Tr.tr("Good sound");
        case "SBC-XQ":
            return Tr.tr("Good sound, needs a strong signal");
        case "SBC":
            return Tr.tr("Basic sound, the most reliable");
        default:
            return codec;
        }
    }

    onSinkChanged: {
        if (sink)
            list.running = true;
    }

    onNowChanged: {
        if (now)
            last = now;
    }

    Process {
        id: list

        running: root.shown
        command: ["pactl", "-f", "json", "list", "cards"]
        environment: ({
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: root.readCards(text)
        }
    }

    Process {
        id: change

        command: ["pactl", "set-card-profile", root.card, root.wanted]
        onExited: list.running = true
    }

    // Done once its sound is back, or it never comes
    Timer {
        running: root.switching
        interval: root.sink && !change.running && !list.running ? 400 : 6000
        onTriggered: root.wanted = ""
    }

    Card {
        RowLayout {
            spacing: Tokens.spacing.extraSmall

            CardSlider {
                Layout.fillWidth: true
                enabled: !root.switching
                label: Tr.tr("Volume")
                text: root.last.muted ? Tr.trCtx("Muted", "audio device") : Strings.percentOne(value)
                value: root.last.volume
                to: GlobalConfig.services.maxVolume
                onMoved: value => Audio.setStreamVolume(root.sink, value)
            }

            RowButton {
                icon: Icons.getVolumeIcon(root.last.volume, root.last.muted)
                onClicked: Audio.setStreamMuted(root.sink, !root.last.muted)
            }
        }
    }

    Card {
        shown: root.codecs.length > 1

        CardHead {
            icon: "graphic_eq"
            title: Tr.tr("Sound quality")
            subtitle: {
                const codec = root.codecs[choice.hovered >= 0 ? choice.hovered : choice.current];
                return codec ? root.describe(codec.text) : Tr.tr("Low while the microphone is in use");
            }
            busy: root.switching
        }

        CardChoice {
            id: choice

            choices: root.codecs
            current: root.codecs.findIndex(c => c.id === (root.wanted || root.profile))
            onPicked: index => {
                if (root.switching || index === current)
                    return;
                root.wanted = root.codecs[index].id;
                change.running = true;
            }
        }
    }

    CardPair {
        ToggleCard {
            icon: "headphones"
            title: Tr.trCtx("Output", "where the sound goes")
            subtitle: root.last.output
            active: root.last.isOutput
            onClicked: Audio.setAudioSink(active ? root.another(Audio.sinks, root.sink, /speaker/i) : root.sink)
        }

        ToggleCard {
            visible: root.last.hasMic
            icon: "mic"
            title: Tr.tr("Microphone")
            subtitle: root.last.input
            active: root.last.isInput
            onClicked: Audio.setAudioSource(active ? root.another(Audio.sources, root.mic, /__mic__/i) : root.mic)
        }
    }
}
