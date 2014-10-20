//
//  UnitsEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/19/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol UnitsEditorDelegate {
    func pickUnits(units: SpecificUnits, conversion: [UnitType: Unit])
}

class UnitsEditViewController: UITableViewController {
    
    var units: SpecificUnits = SpecificUnits()
    var conversion = [UnitType: Unit]()
    var steppers: [UIStepper: NSIndexPath] = [:]
    var stepperForIndex: [NSIndexPath: UIStepper] = [:]
    var delegate: UnitsEditorDelegate?
    
    override func tableView(tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return unitStrings[section].units.count
    }
    
    override func tableView(tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return unitStrings[section].unitType
    }
    
    override func numberOfSectionsInTableView(tableView: UITableView) -> Int {
        return unitStrings.count
    }
    
    override func viewWillDisappear(animated: Bool) {
        delegate?.pickUnits(units, conversion: conversion)
    }
    
    func configureCell(cell: UITableViewCell, atIndexPath indexPath: NSIndexPath) {
        var unitInfoAtIndexPath = unitStrings[indexPath.section].units[indexPath.row]
        cell.textLabel?.text = unitInfoAtIndexPath.name
        
        if let alreadyCreatedStepper = stepperForIndex[indexPath] {
            cell.accessoryView = alreadyCreatedStepper
        } else {
            var stepper = UIStepper()
            stepper.minimumValue = -100
            stepper.maximumValue = 100
            stepper.stepValue = 1
            var data: [Unit: Int] = units.units.data
            stepper.value = Double(data[unitInfoAtIndexPath.unit] ?? 0)
            stepper.addTarget(self, action: "stepperChanged:", forControlEvents: UIControlEvents.ValueChanged)
            steppers[stepper] = indexPath
            stepperForIndex[indexPath] = stepper
            cell.accessoryView = stepper
            stepper.enabled = shouldEnableStepper(atIndexPath: indexPath)
            UIView.animateWithDuration(0.2, animations: { () -> Void in
                stepper.alpha = stepper.enabled ? 1 : 0.1
            })
        }
        
    }
    
    override func tableView(tableView: UITableView, shouldHighlightRowAtIndexPath indexPath: NSIndexPath) -> Bool {
        return false
    }
    
    func shouldEnableStepper(atIndexPath indexPath: NSIndexPath) -> Bool {
        var unitForSelection = unitStrings[indexPath.section].units[indexPath.row].unit
        var unitForType = conversion[unitForSelection.type]
        return unitForType == nil || unitForType! == unitForSelection
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    
    override func viewDidAppear(animated: Bool) {
        super.viewDidAppear(animated)
        updateUnits()
    }
    
    func updateUnits() {
        units = SpecificUnits()
        for (stepper, indexPath) in steppers {
            if Int(stepper.value) != 0 {
                var unit = unitStrings[indexPath.section].units[indexPath.row].unit
                units *= unit ** Int(stepper.value)
                conversion[unit.type] = unit
            }
        }
        for (stepper, indexPath) in steppers {
            stepper.enabled = shouldEnableStepper(atIndexPath: indexPath)
            UIView.animateWithDuration(0.2, animations: { () -> Void in
                stepper.alpha = stepper.enabled ? 1 : 0.1
            })
        }
        self.title = units.description
    }
    
    func stepperChanged(stepper: UIStepper) {
        if Int(stepper.value) == 0 {
            var indexPath = steppers[stepper]!
            conversion[unitStrings[indexPath.section].units[indexPath.row].unit.type] = nil
        }
        updateUnits()
    }
    
    override func tableView(tableView: UITableView, cellForRowAtIndexPath indexPath: NSIndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: UITableViewCellStyle.Value1, reuseIdentifier: "H")
        self.configureCell(cell, atIndexPath: indexPath)
        return cell
    }
    
}