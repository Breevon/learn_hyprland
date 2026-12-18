import Quickshell // for PanelWindow
import QtQuick // for Text
import Quickshell.Io

PanelWindow {

  id: bar
  anchors {
    top: true
    left: true
    right: true
  }

  implicitHeight: 40
  color: red

  Text {

    id: clock
    anchors.centerIn: parent

    Process {
      command: ["date"]
      running:true

      stdout:StdioCollector{
        onStreamFinished: clock.text = this.text
      }
    }
  }
}