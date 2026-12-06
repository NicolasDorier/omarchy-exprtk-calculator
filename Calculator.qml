import Quickshell
import Quickshell.Io
import QtQuick
import qs.Commons
import qs.Commons as Commons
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
  readonly property color background: Commons.Color.menu.background
  readonly property color foreground: Commons.Color.menu.text
  readonly property color border: Commons.Color.menu.border
  readonly property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  readonly property int cornerRadius: Style.cornerRadius
  readonly property int contentMargin: Style.spacing.panelPadding

  function open(payloadJson) {
    opened = true
    panel.visible = true
    copyWhenReady = false
    ensureEvaluator()
    Qt.callLater(function() { expressionField.forceActiveFocus() })
  }

  function close() {
    opened = false
    panel.visible = false
    copyWhenReady = false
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
    if (building || evaluatorReady || !pluginDir) return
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
    expressionField.text = ""
    result = ""
    evaluatedExpression = ""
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

  FloatingWindow {
    id: panel
    objectName: "calculatorWindow"
    visible: false
    title: "ExprTk Calculator"
    implicitWidth: Style.space(540)
    implicitHeight: Style.space(150)
    minimumSize: Qt.size(Style.space(280), Style.space(150))
    color: root.background

    // A window-manager close starts a fresh calculation next time.
    // Shortcut and Escape hides preserve the current work.
    onVisibleChanged: {
      if (!visible && root.opened) {
        expressionField.text = ""
        root.result = ""
        root.evaluatedExpression = ""
        root.dismiss()
      }
    }

    BorderSurface {
      id: card
      anchors.fill: parent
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
          objectName: "expressionField"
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
