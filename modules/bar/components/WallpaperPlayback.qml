import QtQuick
import Caelestia.Config
import qs.components
import qs.services

// Play/pause for video wallpapers; the bar only shows it while one is active
Item {
    id: root

    implicitWidth: icon.implicitHeight + Tokens.padding.small
    implicitHeight: icon.implicitHeight

    StateLayer {
        // Cursed workaround to make the height larger than the parent
        anchors.fill: undefined
        anchors.centerIn: parent
        implicitWidth: implicitHeight
        implicitHeight: icon.implicitHeight + Tokens.padding.small
        radius: Tokens.rounding.full
        onClicked: LiveWallpaper.togglePlaying()
    }

    MaterialIcon {
        id: icon

        anchors.centerIn: parent

        animate: true
        text: LiveWallpaper.playing ? "pause_circle" : "play_circle"
        color: Colours.palette.m3secondary
        fontStyle: Tokens.font.icon.builders.small.weight(Font.Bold).build()
    }
}
