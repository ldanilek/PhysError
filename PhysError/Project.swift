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
    
    func setFormula(formula: String, atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: data[index].name, formula:formula, values: nil)
        self.values = data
    }
    func setValues(values: [M], atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: data[index].name, formula:nil, values: values)
        self.values = data
    }
    func setName(name: String, atIndex index: Int) {
        var data = self.values
        data[index] = PhysicalValue(name: name, formula: data[index].formula, values: data[index].values)
        self.values = data
    }
    func newFormula() {
        self.values = self.values.appended(PhysicalValue(name: "f", formula: "", values: nil))
    }
    func newValues() {
        self.values = self.values.appended(PhysicalValue(name: "x", formula: nil, values: [M(v:0), M(v: 4), M(v: 10), M(v: 23), M(v: 0.2), M(v: 3, e: 4), M(v: 3), M(v:0), M(v: 4), M(v: 10), M(v: 23), M(v: 0.2), M(v: 3, e: 4), M(v: 3)]))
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
    var values: Array<PhysicalValue> {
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
