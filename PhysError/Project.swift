//
//  Project.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import CoreData

class Project: NSManagedObject {

    @NSManaged var dateCreated: NSDate
    @NSManaged var dateEdited: NSDate
    @NSManaged var name: String
    @NSManaged var valueData: NSData
    
    var calculator: Calculator {
        return Calculator(self.values)
    }
    func setFormula(formula: String, atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: data[index].name, formula:formula, values: nil, finalUnits: nil)
        self.values = data
    }
    func setValues(values: [M], atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: data[index].name, formula:nil, values: values, finalUnits: data[index].finalUnits)
        self.values = data
    }
    func setFinalUnits(finalUnits: Conversion, atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: data[index].name, formula:nil, values: data[index].values, finalUnits:finalUnits)
        self.values = data
    }
    func setName(name: String, atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: name, formula: data[index].formula, values: data[index].values, finalUnits: data[index].finalUnits)
        self.values = data
    }
    func newFormula() {
        self.values = self.values.appended(PhysicalValue(name: "f", formula: "", values: nil, finalUnits: nil))
    }
    func newValues() {
        self.values = self.values.appended(PhysicalValue(name: "x", formula: nil, values: [M(v:0)], finalUnits: [:]))
    }
    func removeValueAtIndex(ind: Int) {
        var data: NSMutableArray = self.valuesData.mutableCopy() as NSMutableArray
        data.removeObjectAtIndex(ind)
        self.valuesData = data.copy() as NSArray
    }
    var valuesData: NSArray {
        get {
            return (NSKeyedUnarchiver.unarchiveObjectWithData(valueData)! as NSArray)
        }
        set(newValue) {
            self.valueData = NSKeyedArchiver.archivedDataWithRootObject(newValue)
        }
    }
    var values: [PhysicalValue] {
        get {
            var storedArray: NSArray = self.valuesData
            var newArray = [PhysicalValue]()
            for obj in storedArray {
                newArray.append(PhysicalValue(archive: obj as Archive))
            }
            return newArray
        }
        set(newValue) {
            var newArray = NSMutableArray()
            for physVal in newValue {
                newArray.addObject(physVal.encode())
            }
            self.valueData = NSKeyedArchiver.archivedDataWithRootObject(newArray)
        }
    }

}
