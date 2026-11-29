import QtQuick
import Caelestia.Config

// The drawers layer is flipped horizontally when the bar is on the right, so panel
// placement, slide animations, blob shapes and input all mirror for free. Put this
// on a panel's content to flip it back, so text and layouts read normally.
Scale {
    required property Item target

    origin.x: target.width / 2
    xScale: GlobalConfig.bar.position === "right" ? -1 : 1
}
