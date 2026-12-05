import QtQuick
import Quickshell
import QtTest
import "Plugin" as Plugin

ShellRoot {
  Plugin.Calculator {
    id: calculator
    shell: host
  }

  QtObject {
    id: host
    property int hides: 0
    function hide(id) {
      hides++
      calculator.close()
    }
  }

  TestCase {
    id: assertions
    when: false
  }

  Timer {
    interval: 1
    running: true
    onTriggered: {
      try {
        var field = assertions.findChild(calculator, "expressionField")
        var window = assertions.findChild(calculator, "calculatorWindow")
        assertions.verify(field !== null && window !== null)
        calculator.open("{}")
        field.text = "6 * 7"
        calculator.result = "42"
        calculator.evaluatedExpression = field.text
        calculator.close()
        assertions.compare(window.visible, false)
        calculator.open("{}")
        assertions.compare(window.visible, true)
        assertions.compare(field.text, "6 * 7")
        assertions.compare(calculator.result, "42")
        assertions.compare(calculator.evaluatedExpression, "6 * 7")

        // A window-manager close must synchronize the host's toggle state.
        window.visible = false
        assertions.compare(host.hides, 1)
        assertions.compare(calculator.opened, false)
        assertions.compare(field.text, "")
        assertions.compare(calculator.result, "")
        assertions.compare(calculator.evaluatedExpression, "")
        calculator.open("{}")
        assertions.compare(window.visible, true)
        assertions.compare(field.text, "")
        field.text = "1 + 2"
        calculator.dismiss()
        assertions.compare(host.hides, 2)
        assertions.compare(window.visible, false)
        calculator.open("{}")
        assertions.compare(field.text, "1 + 2")
        calculator.close()
        console.log("Calculator lifecycle tests passed")
      } catch (error) {
        console.error("Calculator lifecycle test failed:", error)
      }
      Qt.quit()
    }
  }
}
