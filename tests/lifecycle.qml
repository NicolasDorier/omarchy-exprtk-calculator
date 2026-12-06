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

        // Enter copies a ready result, clears the calculation and hides.
        calculator.evaluatorReady = true
        field.text = "6 * 7"
        calculator.result = "42"
        calculator.evaluatedExpression = field.text
        field.forceActiveFocus()
        assertions.wait(10)
        assertions.keyClick(Qt.Key_Return)
        assertions.compare(window.visible, false)
        assertions.compare(host.hides, 3)
        calculator.open("{}")
        assertions.compare(field.text, "")
        assertions.compare(calculator.result, "")
        assertions.compare(calculator.evaluatedExpression, "")
        assertions.wait(100)

        // Enter before live evaluation finishes must also copy and hide.
        field.text = "8 * 8"
        field.forceActiveFocus()
        assertions.wait(10)
        assertions.keyClick(Qt.Key_Enter)
        assertions.tryCompare(window, "visible", false)
        assertions.compare(field.text, "")
        assertions.compare(calculator.result, "")
        assertions.compare(calculator.evaluatedExpression, "")
        assertions.compare(host.hides, 4)
        assertions.wait(100)

        // Invalid input must not copy or hide.
        calculator.open("{}")
        field.text = "invalid"
        field.forceActiveFocus()
        assertions.wait(10)
        assertions.keyClick(Qt.Key_Return)
        assertions.tryCompare(calculator, "copyWhenReady", false)
        assertions.compare(window.visible, true)
        assertions.compare(calculator.result, "")
        assertions.compare(host.hides, 4)
        calculator.close()
        console.log("Calculator lifecycle tests passed")
      } catch (error) {
        console.error("Calculator lifecycle test failed:", error)
      }
      Qt.quit()
    }
  }
}
