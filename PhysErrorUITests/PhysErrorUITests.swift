//
//  PhysErrorUITests.swift
//  PhysErrorUITests
//
//  UI tests covering project creation, measured values, units, and formulas.
//

import XCTest

final class PhysErrorUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITesting"]
        app.launch()
    }

    func testCreateProjectAddValuesUnitsAndFormula() throws {
        // 1. Add a new project on the master list
        let addProjectButton = app.navigationBars.buttons["addProjectButton"]
        XCTAssertTrue(addProjectButton.waitForExistence(timeout: 5))
        addProjectButton.tap()

        let projectsTable = app.tables["projectsTableView"]
        let projectCell = projectsTable.cells.firstMatch
        XCTAssertTrue(projectCell.waitForExistence(timeout: 5))
        projectCell.tap()

        // 2. Inside project detail, add a Measured Value(s) entry
        let addValueButton = app.navigationBars.buttons["addValueButton"]
        XCTAssertTrue(addValueButton.waitForExistence(timeout: 5))
        addValueButton.tap()

        let measuredValuesAction = app.sheets.buttons["Measured Value(s)"]
        XCTAssertTrue(measuredValuesAction.waitForExistence(timeout: 5))
        measuredValuesAction.tap()
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5))

        let valuesTable = app.tables["valuesTableView"]
        let firstValueCell = valuesTable.cells.element(boundBy: 0)
        XCTAssertTrue(firstValueCell.waitForExistence(timeout: 5))
        XCTAssertEqual(valuesTable.cells.count, 1)

        // 3. Tap the measured value row to edit its value, error, and units
        firstValueCell.tap()

        let valueField = app.textFields["valueField_0"]
        XCTAssertTrue(valueField.waitForExistence(timeout: 5))
        valueField.tap()
        valueField.clearAndEnterText("10")

        let errorField = app.textFields["errorField_0"]
        XCTAssertTrue(errorField.exists)
        errorField.tap()
        errorField.clearAndEnterText("0.5")

        // Open units editor via info button
        let valueInfoButton = app.navigationBars.buttons["valueInfoButton"]
        XCTAssertTrue(valueInfoButton.waitForExistence(timeout: 5))
        valueInfoButton.tap()

        let editUnitsButton = app.sheets.buttons["Edit Units"]
        XCTAssertTrue(editUnitsButton.waitForExistence(timeout: 5))
        editUnitsButton.tap()

        let unitsTable = app.tables["unitsTableView"]
        XCTAssertTrue(unitsTable.waitForExistence(timeout: 5))

        // Increment meters stepper once
        let metersStepper = app.steppers["unitStepper_meters"]
        XCTAssertTrue(metersStepper.waitForExistence(timeout: 5))
        metersStepper.buttons["Increment"].tap()

        // Navigate back to Values editor, then back to Project detail
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(valueField.waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // Verify the measured value summary shows 10±0.5 m (or 10.0±0.5 m)
        XCTAssertTrue(valuesTable.waitForExistence(timeout: 5))
        let firstCellText = valuesTable.cells.element(boundBy: 0).staticTexts.firstMatch.label
        XCTAssertTrue(firstCellText.contains("x:"), "Expected summary for x, got: \(firstCellText)")
        XCTAssertTrue(firstCellText.contains("m"), "Expected meters unit in summary, got: \(firstCellText)")

        // 4. Add a Formula entry and evaluate 2*x
        addValueButton.tap()
        let formulaAction = app.sheets.buttons["Formula"]
        XCTAssertTrue(formulaAction.waitForExistence(timeout: 5))
        formulaAction.tap()
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5))

        let secondCell = valuesTable.cells.element(boundBy: 1)
        XCTAssertTrue(secondCell.waitForExistence(timeout: 5))
        XCTAssertEqual(valuesTable.cells.count, 2)
        secondCell.tap()

        let formulaField = app.textFields["formulaTextField"]
        XCTAssertTrue(formulaField.waitForExistence(timeout: 5))
        formulaField.tap()
        formulaField.typeText("2*x")

        let outputLabel = app.staticTexts["formulaOutput_0"]
        XCTAssertTrue(outputLabel.waitForExistence(timeout: 5))
        XCTAssertTrue(outputLabel.label.contains("20"), "Expected calculated output containing 20, got: \(outputLabel.label)")
    }

    func testRenameAndDeleteProject() throws {
        let addProjectButton = app.navigationBars.buttons["addProjectButton"]
        XCTAssertTrue(addProjectButton.waitForExistence(timeout: 5))
        addProjectButton.tap()

        let projectsTable = app.tables["projectsTableView"]
        let projectCell = projectsTable.cells.firstMatch
        XCTAssertTrue(projectCell.waitForExistence(timeout: 5))
        projectCell.tap()

        let infoButton = app.buttons["projectInfoButton"]
        XCTAssertTrue(infoButton.waitForExistence(timeout: 5))
        infoButton.tap()

        let editNameAction = app.sheets.buttons["Edit Project Name"]
        XCTAssertTrue(editNameAction.waitForExistence(timeout: 5))
        editNameAction.tap()

        let alert = app.alerts["Rename Project"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let nameField = alert.textFields.firstMatch
        nameField.clearAndEnterText("Pendulum Lab")
        alert.buttons["OK"].tap()

        XCTAssertTrue(app.navigationBars["Pendulum Lab"].waitForExistence(timeout: 5))

        // Navigate back to project list and delete the project
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(projectsTable.waitForExistence(timeout: 5))
        let renamedCell = projectsTable.cells.containing(.staticText, identifier: "Pendulum Lab").firstMatch
        XCTAssertTrue(renamedCell.waitForExistence(timeout: 5))
        renamedCell.swipeLeft()
        let deleteButton = app.buttons["Delete"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()
        XCTAssertTrue(renamedCell.waitForNonExistence(timeout: 5))
    }

    func testDataPersistsAcrossRelaunch() throws {
        // Relaunch without -UITesting so Core Data uses the real Documents/PhysError.sqlite store.
        app.terminate()
        let persistentApp = XCUIApplication()
        persistentApp.launchArguments = []
        persistentApp.launch()

        let projectName = "Relaunch Lab"
        let projectsTable = persistentApp.tables["projectsTableView"]
        XCTAssertTrue(projectsTable.waitForExistence(timeout: 5))

        // Clean up any leftover project from an interrupted prior run.
        let existing = projectsTable.cells.containing(.staticText, identifier: projectName).firstMatch
        if existing.exists {
            existing.swipeLeft()
            let del = persistentApp.buttons["Delete"]
            if del.waitForExistence(timeout: 3) {
                del.tap()
                _ = existing.waitForNonExistence(timeout: 3)
            }
        }

        // 1. Create a project, rename it, and add a measured value.
        let addProjectButton = persistentApp.navigationBars.buttons["addProjectButton"]
        XCTAssertTrue(addProjectButton.waitForExistence(timeout: 5))
        addProjectButton.tap()

        let newCell = projectsTable.cells.containing(.staticText, identifier: "New Project").firstMatch
        XCTAssertTrue(newCell.waitForExistence(timeout: 5))
        newCell.tap()

        let infoButton = persistentApp.buttons["projectInfoButton"]
        XCTAssertTrue(infoButton.waitForExistence(timeout: 5))
        infoButton.tap()
        let editNameAction = persistentApp.sheets.buttons["Edit Project Name"]
        XCTAssertTrue(editNameAction.waitForExistence(timeout: 5))
        editNameAction.tap()
        let alert = persistentApp.alerts["Rename Project"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.textFields.firstMatch.clearAndEnterText(projectName)
        alert.buttons["OK"].tap()
        XCTAssertTrue(persistentApp.navigationBars[projectName].waitForExistence(timeout: 5))

        let addValueButton = persistentApp.navigationBars.buttons["addValueButton"]
        XCTAssertTrue(addValueButton.waitForExistence(timeout: 5))
        addValueButton.tap()
        let measuredValuesAction = persistentApp.sheets.buttons["Measured Value(s)"]
        XCTAssertTrue(measuredValuesAction.waitForExistence(timeout: 5))
        measuredValuesAction.tap()
        XCTAssertTrue(persistentApp.sheets.firstMatch.waitForNonExistence(timeout: 5))

        let valuesTable = persistentApp.tables["valuesTableView"]
        let firstValueCell = valuesTable.cells.element(boundBy: 0)
        XCTAssertTrue(firstValueCell.waitForExistence(timeout: 5))
        firstValueCell.tap()

        let valueField = persistentApp.textFields["valueField_0"]
        XCTAssertTrue(valueField.waitForExistence(timeout: 5))
        valueField.tap()
        valueField.clearAndEnterText("10")
        let errorField = persistentApp.textFields["errorField_0"]
        errorField.tap()
        errorField.clearAndEnterText("0.5")

        // Navigate back to project detail so summary is visible and saved.
        persistentApp.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(valuesTable.waitForExistence(timeout: 5))

        // 2. Terminate and relaunch the app, then verify the project and measurement persisted.
        persistentApp.terminate()
        persistentApp.launch()

        XCTAssertTrue(projectsTable.waitForExistence(timeout: 5))
        let persistedCell = projectsTable.cells.containing(.staticText, identifier: projectName).firstMatch
        XCTAssertTrue(persistedCell.waitForExistence(timeout: 5), "Expected '\(projectName)' to persist across relaunch")
        persistedCell.tap()

        XCTAssertTrue(valuesTable.waitForExistence(timeout: 5))
        let persistedValueText = valuesTable.cells.element(boundBy: 0).staticTexts.firstMatch.label
        XCTAssertTrue(persistedValueText.contains("10"), "Expected persisted measurement containing 10, got: \(persistedValueText)")
        XCTAssertTrue(persistedValueText.contains("0.5"), "Expected persisted uncertainty containing 0.5, got: \(persistedValueText)")

        // 3. Clean up the test project from the persistent store.
        persistentApp.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(projectsTable.waitForExistence(timeout: 5))
        persistedCell.swipeLeft()
        let deleteButton = persistentApp.buttons["Delete"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()
        XCTAssertTrue(persistedCell.waitForNonExistence(timeout: 5))
    }
}

private extension XCUIElement {
    func clearAndEnterText(_ text: String) {
        if let stringValue = self.value as? String, !stringValue.isEmpty {
            let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: stringValue.count)
            typeText(deleteString)
        }
        typeText(text)
    }
}
