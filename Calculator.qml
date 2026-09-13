import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property bool building: false
  property bool evaluatorReady: false
  property bool copyWhenReady: false
  property string result: ""
  property string evaluatedExpression: ""
  property string buildError: ""

  readonly property string pluginDir: manifest && manifest.id
    ? Quickshell.env("HOME") + "/.config/omarchy/plugins/" + manifest.id
    : ""
  readonly property string cacheRoot: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/omarchy-exprtk-calculator"
  readonly property string evaluatorPath: cacheRoot + "/evaluator"
  readonly property color background: Color.menu.background
  readonly property color foreground: Color.menu.text
  readonly property color border: Color.menu.border
  readonly property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  readonly property color scrim: Color.menu.scrim
  readonly property int cornerRadius: Style.cornerRadius
  readonly property int contentMargin: Style.spacing.panelPadding
  readonly property int cardWidth: Math.min(Style.space(540), panel.width - Style.gapsOut * 2)
  readonly property int cardHeight: Style.space(150)

  function open(payloadJson) {
    opened = true
    result = ""
    evaluatedExpression = ""
    copyWhenReady = false
    buildError = ""
    expressionField.text = ""
    ensureEvaluator()
    Qt.callLater(function() { expressionField.forceActiveFocus() })
  }

  function close() {
    opened = false
    copyWhenReady = false
    evaluationDebounce.stop()
    if (evaluationProcess.running) evaluationProcess.running = false
  }

  function dismiss() {
    close()
    if (shell && typeof shell.hide === "function")
      shell.hide((manifest && manifest.id) || "nicolasdorier.exprtk-calculator")
  }

  function toggle() {
    if (opened) dismiss()
    else open("{}")
  }

  function ensureEvaluator() {
    if (building || !pluginDir) return
    building = true
    evaluatorReady = false
    buildProcess.command = [pluginDir + "/scripts/build-evaluator"]
    buildProcess.running = true
  }

  function scheduleEvaluation() {
    result = ""
    evaluatedExpression = ""
    copyWhenReady = false
    if (!expressionField.text || !evaluatorReady) return
    evaluationDebounce.restart()
  }

  function evaluateNow(copyAfterward) {
    if (!expressionField.text || !evaluatorReady) return
    evaluationDebounce.stop()
    copyWhenReady = copyAfterward
    if (evaluationProcess.running) evaluationProcess.running = false
    evaluatedExpression = expressionField.text
    evaluationProcess.command = [evaluatorPath, evaluatedExpression]
    evaluationProcess.running = true
  }

  function copyResult() {
    if (!result || evaluatedExpression !== expressionField.text) return
    Quickshell.execDetached(["bash", "-c", "printf %s \"$1\" | wl-copy --type text/plain", "calculator", result])
    dismiss()
  }

  Process {
    id: buildProcess
    stderr: StdioCollector { id: buildStderr; waitForEnd: true }
    onExited: function(exitCode) {
      root.building = false
      root.evaluatorReady = exitCode === 0
      root.buildError = exitCode === 0 ? "" : (buildStderr.text.trim() || "Could not build evaluator")
      if (root.evaluatorReady && expressionField.text) root.scheduleEvaluation()
    }
  }

  Timer {
    id: evaluationDebounce
    interval: 80
    repeat: false
    onTriggered: root.evaluateNow(false)
  }

  Process {
    id: evaluationProcess
    stdout: StdioCollector { id: evaluationStdout; waitForEnd: true }
    onExited: function(exitCode) {
      var output = exitCode === 0 ? evaluationStdout.text.trim() : ""
      if (root.evaluatedExpression !== expressionField.text) return
      root.result = output
      if (root.copyWhenReady && output) root.copyResult()
      root.copyWhenReady = false
    }
  }

  PanelWindow {
    id: panel
    visible: root.opened
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "nicolasdorier-exprtk-calculator"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      anchors.centerIn: parent
      radius: root.cornerRadius
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: expressionField.forceActiveFocus() }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: Style.spacing.md

        TextField {
          id: expressionField
          width: parent.width
          placeholderText: "Enter an expression"
          foreground: root.foreground
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.heading

          onTextChanged: root.scheduleEvaluation()

          Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
              root.dismiss()
              event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
              if (root.result && root.evaluatedExpression === text) root.copyResult()
              else root.evaluateNow(true)
              event.accepted = true
            }
          }
        }

        Text {
          width: parent.width
          height: Style.space(34)
          textFormat: Text.PlainText
          text: root.building ? "Building evaluator..." : (root.buildError || (root.result ? "= " + root.result : ""))
          color: root.foreground
          opacity: root.buildError ? 0.65 : 1
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.title
          elide: Text.ElideRight
          verticalAlignment: Text.AlignVCenter
        }
      }
    }
  }
}
