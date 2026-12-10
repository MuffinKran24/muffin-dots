//@ pragma UseQApplication
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

Scope {
  id: root

  property color colBg: "#1d2021"
  property color colFg: "#ebdbb2"
  property color colMuted: "#665c54"
  property color colCyan: "#83a598"
  property color colBlue: "#458588"
  property color colYellow: "#fabd2f"
  property color colRed: "#cc241d"
  property color colGreen: "#98971a"
  property color colOrange: "#fe8019"

  property string fontFamily: "CaskaydiaCove Nerd Font"
  property int fontSize: 15
  property int bubbleRadius: 10

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource

  PwObjectTracker {
    objects: [root.sink, root.source]
  }

  Variants {
    model: Quickshell.screens

    Item {
      id: screenScope
      required property var modelData

      property bool menuOpen: false

      PanelWindow {
        id: barWindow
        screen: screenScope.modelData

        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 36
        color: "transparent"

        RowLayout {
          anchors.fill: parent
          anchors.margins: 6
          spacing: 8

          // workspaces
          Rectangle {
            color: root.colBg
            radius: root.bubbleRadius
            implicitWidth: wsRow.implicitWidth + 16
            implicitHeight: 30

            RowLayout {
              id: wsRow
              anchors.centerIn: parent
              spacing: 6

              Repeater {
                model: {
                  const occupiedIds = Hyprland.workspaces.values.map(w => w.id);
                  const currentId = Hyprland.focusedWorkspace?.id ?? 1;

                  const activeSet = new Set([...occupiedIds, currentId]);

                  return Array.from(activeSet).sort((a, b) => a - b);
                }

                Text {
                  required property int modelData

                  property bool isActive: Hyprland.focusedWorkspace?.id === modelData
                  property var ws: Hyprland.workspaces.values.find(w => w.id === modelData)

                  text: modelData
                  color: isActive ? root.colBlue : (ws ? root.colFg : root.colMuted)
                  font { family: root.fontFamily; pixelSize: root.fontSize; bold: isActive }

                  MouseArea {
                    anchors.fill: parent
                    onClicked: Hyprland.dispatch("workspace " + parent.modelData)
                  }
                }
              }
            }
          }

          // filler
          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            color: root.colBg
            radius: root.bubbleRadius
            visible: true
          }  
            
          // system tray
          Rectangle {
            color: root.colBg
            radius: root.bubbleRadius
            implicitWidth: trayRow.implicitWidth + 16
            implicitHeight: 30
            visible: SystemTray.items.values.length > 0

            RowLayout {
              id: trayRow
              anchors.centerIn: parent
              spacing: 4

              Repeater {
                model: SystemTray.items

                Item {
                  id: trayItem
                  implicitWidth: 20
                  implicitHeight: 20

                  QsMenuAnchor {
                    id: menuAnchor
                    anchor.window: barWindow

                    menu: modelData.menu
                  }

                  IconImage {
                    anchors.fill: parent
                    source: modelData.icon

                    MouseArea {
                      anchors.fill: parent
                      acceptedButtons: Qt.LeftButton | Qt.RightButton

                      onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                          if (modelData.hasMenu && menuAnchor.menu) {
                            menuAnchor.open();
                          } else {
                            modelData.display();
                          }
                        } else if (mouse.button === Qt.LeftButton) {
                          modelData.activate();
                        }
                      }
                    }
                  }
                }
              }
            }
          }

          // volume control
          Rectangle {
            color: root.colBg
            radius: root.bubbleRadius
            implicitWidth: audioRow.implicitWidth + 16
            implicitHeight: 30

            RowLayout {
              id: audioRow
              anchors.centerIn: parent
              spacing: 10

              Text {
                property bool isMuted: root.sink?.audio?.muted ?? false
                property int volPercent: Math.round((root.sink?.audio?.volume ?? 0) * 100)

                text: isMuted ? "  " : "   " + volPercent + "%"
                color: isMuted ? root.colMuted : root.colGreen
                font { family: root.fontFamily; pixelSize: root.fontSize; bold: false }

                MouseArea {
                  anchors.fill: parent
                  acceptedButtons: Qt.LeftButton
                  onClicked: {
                    if (root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted
                  }
                  onWheel: (wheel) => {
                    if (root.sink?.audio) {
                      let step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                      root.sink.audio.volume = Math.max(0.0, Math.min(1.5, root.sink.audio.volume + step))
                    }
                  }
                }
              }

              Rectangle { width: 1; height: 14; color: root.colMuted }

              Text {
                property bool isMuted: root.source?.audio?.muted ?? false
                property int micPercent: Math.round((root.source?.audio?.volume ?? 0) * 100)

                text: isMuted ? "  " : " " + micPercent + "% "
                color: isMuted ? root.colRed : root.colCyan
                font { family: root.fontFamily; pixelSize: root.fontSize; bold: false }

                MouseArea {
                  anchors.fill: parent
                  acceptedButtons: Qt.LeftButton
                  onClicked: {
                    if (root.source?.audio) root.source.audio.muted = !root.source.audio.muted
                  }
                  onWheel: (wheel) => {
                    if (root.source?.audio) {
                      let step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                      root.source.audio.volume = Math.max(0.0, Math.min(2, root.source.audio.volume + step))
                    }
                  }
                }
              }
            }
          }

          // bar clock
          Rectangle {
            color: clockMouse.containsMouse || screenScope.menuOpen ? "#282828" : root.colBg
            radius: root.bubbleRadius
            implicitWidth: clockText.implicitWidth + 16
            implicitHeight: 30

            Text {
              id: clockText
              anchors.centerIn: parent
              color: root.colOrange
              font { family: root.fontFamily; pixelSize: root.fontSize; bold: false }
              text: Qt.formatDateTime(new Date(), " ddd, dd. MMM - HH:mm ")

              Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: clockText.text = Qt.formatDateTime(new Date(), " ddd, dd. MMM - HH:mm ")
              }
            }

            MouseArea {
              id: clockMouse
              anchors.fill: parent
              hoverEnabled: true
              onClicked: screenScope.menuOpen = !screenScope.menuOpen
            }
          }
        }
      }

      // popup menu in clock
      PanelWindow {
        id: clockMenu
        screen: screenScope.modelData
        visible: animator.opacity > 0

        anchors.top: true
        anchors.right: true
        margins.top: 10
        margins.right: 10

        implicitWidth: 290
        implicitHeight: menuContent.implicitHeight + 24
        color: "transparent"

        property var activePlayer: {
          let players = Mpris.players.values;
          return players.find(p => p.playbackState === MprisPlaybackState.Playing) || players[0] || null;
        }

        Rectangle {
          id: animator
          anchors.fill: parent
          color: root.colBg
          border.color: root.colMuted
          border.width: 1
          radius: root.bubbleRadius

          opacity: screenScope.menuOpen ? 1.0 : 0.0

          Behavior on opacity {
            NumberAnimation { duration: 500; easing.type: Easing.OutCubic }
          }


          ColumnLayout {
            id: menuContent
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            // clock widget
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 2

              Text {
                id: popupDateText
                text: Qt.formatDateTime(new Date(), "dddd, MMMM d, yyyy")
                color: root.colMuted
                font { family: root.fontFamily; pixelSize: root.fontSize - 1 }

                Timer {
                  interval: 60000
                  running: true
                  repeat: true
                  onTriggered: popupDateText.text = Qt.formatDateTime(new Date(), "dddd, MMMM d, yyyy")
                }
              }

              Text {
                id: popupClockText
                text: Qt.formatDateTime(new Date(), "hh:mm:ss")
                color: root.colOrange
                font { family: root.fontFamily; pixelSize: root.fontSize + 6; bold: true }

                Timer {
                  interval: 1000
                  running: true
                  repeat: true
                  onTriggered: popupClockText.text = Qt.formatDateTime(new Date(), "hh:mm:ss")
                }
              }
            }

            Rectangle {
              Layout.fillWidth: true
              height: 1
              color: root.colMuted
            }

            // media control
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 6
              visible: Mpris.players.values.length > 0

              RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // thumbnail
                Rectangle {
                  Layout.preferredWidth: 56
                  Layout.preferredHeight: 56
                  radius: 6
                  color: "#282828"
                  clip: true

                  Image {
                    anchors.fill: parent
                    source: clockMenu.activePlayer?.trackArtUrl || ""
                    fillMode: Image.PreserveAspectCrop
                  }

                  Text {
                    anchors.centerIn: parent
                    text: "󰝚"
                    color: root.colYellow
                    font { family: root.fontFamily; pixelSize: 18 }
                    visible: !clockMenu.activePlayer?.trackArtUrl
                  }
                }

                // media info
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 2

                  Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: clockMenu.activePlayer?.trackTitle || "No media playing"
                    color: root.colFg
                    font { family: root.fontFamily; pixelSize: root.fontSize - 1; bold: true }
                  }

                  Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: clockMenu.activePlayer?.trackArtist || "Unknown Artist"
                    color: root.colMuted
                    font { family: root.fontFamily; pixelSize: root.fontSize - 2 }
                  }
                }
              }

              // media buttons
              RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 20
                Layout.topMargin: 2

                Rectangle {
                  width: 32; height: 28; radius: 6
                  color: prevMouse.containsMouse ? "#3c3836" : "#282828"
                  Text {
                    anchors.centerIn: parent
                    text: "󰒮"
                    color: root.colFg
                    font { family: root.fontFamily; pixelSize: root.fontSize }
                  }
                  MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                      if (clockMenu.activePlayer && clockMenu.activePlayer.canGoPrevious) {
                        clockMenu.activePlayer.previous();
                      }
                    }
                  }
                }

                Rectangle {
                  width: 38; height: 32; radius: 6
                  color: ppMouse.containsMouse ? "#3c3836" : "#282828"
                  Text {
                    anchors.centerIn: parent
                    text: (clockMenu.activePlayer?.isPlaying ?? false) ? "󰏤" : "󰐊"
                    color: root.colGreen
                    font { family: root.fontFamily; pixelSize: root.fontSize }
                  }
                  MouseArea {
                    id: ppMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                      if (clockMenu.activePlayer) {
                        clockMenu.activePlayer.togglePlaying();
                      }
                    }
                  }
                }

                Rectangle {
                  width: 32; height: 28; radius: 6
                  color: nextMouse.containsMouse ? "#3c3836" : "#282828"
                  Text {
                    anchors.centerIn: parent
                    text: "󰒭"
                    color: root.colFg
                    font { family: root.fontFamily; pixelSize: root.fontSize }
                  }
                  MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                      if (clockMenu.activePlayer && clockMenu.activePlayer.canGoNext) {
                        clockMenu.activePlayer.next();
                      }
                    }
                  }
                }
              }

              Rectangle {
                Layout.fillWidth: true
                height: 1
                color: root.colMuted
                Layout.topMargin: 4
              }
            }

            // output slider
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 4

              RowLayout {
                Layout.fillWidth: true
                Text {
                  property bool isMuted: root.sink?.audio?.muted ?? false
                  text: isMuted ? "  Output (Muted)" : "  Output"
                  color: isMuted ? root.colMuted : root.colGreen
                  font { family: root.fontFamily; pixelSize: root.fontSize }
                  MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted
                  }
                }
                Item { Layout.fillWidth: true }
                Text {
                  text: Math.round((root.sink?.audio?.volume ?? 0) * 100) + "%"
                  color: root.colFg
                  font { family: root.fontFamily; pixelSize: root.fontSize - 1 }
                }
              }

              Rectangle {
                id: sinkTrack
                Layout.fillWidth: true
                height: 8
                radius: 4
                color: "#3c3836"

                Rectangle {
                  width: Math.min(1.0, (root.sink?.audio?.volume ?? 0)) * parent.width
                  height: parent.height
                  radius: 4
                  color: (root.sink?.audio?.muted ?? false) ? root.colMuted : root.colGreen
                }

                MouseArea {
                  anchors.fill: parent
                  function updateVol(mouseX) {
                    if (root.sink?.audio) {
                      let ratio = Math.max(0.0, Math.min(1.0, mouseX / sinkTrack.width))
                      root.sink.audio.volume = ratio
                    }
                  }
                  onPressed: (mouse) => updateVol(mouse.x)
                  onPositionChanged: (mouse) => { if (pressed) updateVol(mouse.x) }
                }
              }
            }

            // input slider
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 4

              RowLayout {
                Layout.fillWidth: true
                Text {
                  property bool isMuted: root.source?.audio?.muted ?? false
                  text: isMuted ? "  Mic (Muted)" : "  Mic"
                  color: isMuted ? root.colRed : root.colCyan
                  font { family: root.fontFamily; pixelSize: root.fontSize }
                  MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.source?.audio) root.source.audio.muted = !root.source.audio.muted
                  }
                }
                Item { Layout.fillWidth: true }
                Text {
                  text: Math.round((root.source?.audio?.volume ?? 0) * 100) + "%"
                  color: root.colFg
                  font { family: root.fontFamily; pixelSize: root.fontSize - 1 }
                }
              }

              Rectangle {
                id: sourceTrack
                Layout.fillWidth: true
                height: 8
                radius: 4
                color: "#3c3836"

                Rectangle {
                  width: Math.min(1.0, (root.source?.audio?.volume ?? 0)) * parent.width
                  height: parent.height
                  radius: 4
                  color: (root.source?.audio?.muted ?? false) ? root.colRed : root.colCyan
                }

                MouseArea {
                  anchors.fill: parent
                  function updateMic(mouseX) {
                    if (root.source?.audio) {
                      let ratio = Math.max(0.0, Math.min(1.0, mouseX / sourceTrack.width))
                      root.source.audio.volume = ratio
                    }
                  }
                  onPressed: (mouse) => updateMic(mouse.x)
                  onPositionChanged: (mouse) => { if (pressed) updateMic(mouse.x) }
                }
              }
            }

            Rectangle {
              Layout.fillWidth: true
              height: 1
              color: root.colMuted
            }

            // shutdown buttons
            RowLayout {
              Layout.fillWidth: true
              spacing: 8

              Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 6
                color: lockMouse.containsMouse ? "#3c3836" : "#282828"

                Text {
                  anchors.centerIn: parent
                  text: " Lock"
                  color: root.colYellow
                  font { family: root.fontFamily; pixelSize: root.fontSize }
                }

                MouseArea {
                  id: lockMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: {
                    screenScope.menuOpen = false
                    Quickshell.execDetached(["hyprlock"])
                  }
                }
              }

              Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 6
                color: rebootMouse.containsMouse ? "#3c3836" : "#282828"

                Text {
                  anchors.centerIn: parent
                  text: " Reboot"
                  color: root.colOrange
                  font { family: root.fontFamily; pixelSize: root.fontSize }
                }

                MouseArea {
                  id: rebootMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: Quickshell.execDetached(["systemctl", "reboot"])
                }
              }

              Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 6
                color: powerMouse.containsMouse ? "#3c3836" : "#282828"

                Text {
                  anchors.centerIn: parent
                  text: " Off"
                  color: root.colRed
                  font { family: root.fontFamily; pixelSize: root.fontSize }
                }

                MouseArea {
                  id: powerMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: Quickshell.execDetached(["systemctl", "poweroff"])
                }
              }
            }
          }
        }
      }
    }
  }
}
