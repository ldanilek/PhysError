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
    
    func newValue() {
        self.values = self.values + PhysicalValue(name: "x", formula: nil, values: nil, value: nil)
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
