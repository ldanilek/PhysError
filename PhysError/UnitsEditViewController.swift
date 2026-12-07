//
//  UnitsEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/19/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol UnitsEditorDelegate: AnyObject {
    func pickUnits(_ units: SpecificUnits, conversion: [UnitType: Unit])
}

class UnitsEditViewController: UITableViewController {

    var units: SpecificUnits = SpecificUnits()
    var conversion: [UnitType: Unit] = [:]
    private var unitPowers: [Unit: Int] = [:]
    private var steppers: [UIStepper: IndexPath] = [:]
    private var stepperForIndex: [IndexPath: UIStepper] = [:]
    weak var delegate: UnitsEditorDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        self.tableView.backgroundColor = .systemBackground
        self.tableView.accessibilityIdentifier = "unitsTableView"
        self.unitPowers = units.units.data
        for (unit, power) in unitPowers where power != 0 {
            conversion[unit.type] = unit
        }
        self.title = units.description
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateUnits()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        delegate?.pickUnits(units, conversion: conversion)
    }

    override func numberOfSections(in tableView: UITableView) -> Int {
        return unitStrings.count
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return unitStrings[section].units.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return unitStrings[section].unitType
    }

    override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        return false
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "UnitCell", for: indexPath)
        self.configureCell(cell, atIndexPath: indexPath)
        return cell
    }

    func configureCell(_ cell: UITableViewCell, atIndexPath indexPath: IndexPath) {
        let unitInfo = unitStrings[indexPath.section].units[indexPath.row]
        let power = unitPowers[unitInfo.unit] ?? 0

        var config = cell.defaultContentConfiguration()
        config.text = power == 0 ? unitInfo.name : "\(unitInfo.name) (\(power))"
        cell.contentConfiguration = config

        let stepper: UIStepper
        if let existingStepper = stepperForIndex[indexPath] {
            stepper = existingStepper
        } else {
            stepper = UIStepper()
            stepper.minimumValue = -100
            stepper.maximumValue = 100
            stepper.stepValue = 1
            stepper.addTarget(self, action: #selector(stepperChanged(_:)), for: .valueChanged)
            stepper.accessibilityIdentifier = "unitStepper_\(unitInfo.name)"
            steppers[stepper] = indexPath
            stepperForIndex[indexPath] = stepper
        }

        stepper.value = Double(power)
        stepper.isEnabled = shouldEnableStepper(atIndexPath: indexPath)
        stepper.alpha = stepper.isEnabled ? 1.0 : 0.25
        cell.accessoryView = stepper
    }

    func shouldEnableStepper(atIndexPath indexPath: IndexPath) -> Bool {
        let unitForSelection = unitStrings[indexPath.section].units[indexPath.row].unit
        let unitForType = conversion[unitForSelection.type]
        return unitForType == nil || unitForType == unitForSelection
    }

    func updateUnits() {
        units = SpecificUnits(unitPowers)
        for (stepper, indexPath) in steppers {
            stepper.isEnabled = shouldEnableStepper(atIndexPath: indexPath)
            UIView.animate(withDuration: 0.2) {
                stepper.alpha = stepper.isEnabled ? 1.0 : 0.25
            }
            if let cell = tableView.cellForRow(at: indexPath) {
                let unitInfo = unitStrings[indexPath.section].units[indexPath.row]
                let power = unitPowers[unitInfo.unit] ?? 0
                var config = cell.defaultContentConfiguration()
                config.text = power == 0 ? unitInfo.name : "\(unitInfo.name) (\(power))"
                cell.contentConfiguration = config
            }
        }
        self.title = units.description
    }

    @objc func stepperChanged(_ stepper: UIStepper) {
        guard let indexPath = steppers[stepper] else { return }
        let unit = unitStrings[indexPath.section].units[indexPath.row].unit
        let newPower = Int(stepper.value)
        if newPower == 0 {
            unitPowers[unit] = nil
            conversion[unit.type] = nil
        } else {
            unitPowers[unit] = newPower
            conversion[unit.type] = unit
        }
        updateUnits()
    }
}
