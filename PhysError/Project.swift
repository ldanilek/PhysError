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

    @NSManaged var dateCreated: Date
    @NSManaged var dateEdited: Date
    @NSManaged var name: String
    @NSManaged var valueData: Data

    var calculator: Calculator {
        return Calculator(self.values)
    }

    func setFormula(_ formula: String, atIndex index: Int) {
        var data = self.values
        guard data.indices.contains(index) else { return }
        data[index] = PhysicalValue(name: data[index].name, formula: formula, values: nil, finalUnits: data[index].finalUnits)
        self.values = data
    }

    func setValues(_ values: [M], atIndex index: Int) {
        var data = self.values
        guard data.indices.contains(index) else { return }
        data[index] = PhysicalValue(name: data[index].name, formula: nil, values: values, finalUnits: data[index].finalUnits)
        self.values = data
    }

    func setFinalUnits(_ finalUnits: Conversion, atIndex index: Int) {
        var data = self.values
        guard data.indices.contains(index) else { return }
        data[index] = PhysicalValue(name: data[index].name, formula: data[index].formula, values: data[index].values, finalUnits: finalUnits)
        self.values = data
    }

    func setName(_ name: String, atIndex index: Int) {
        var data = self.values
        guard data.indices.contains(index) else { return }
        data[index] = PhysicalValue(name: name, formula: data[index].formula, values: data[index].values, finalUnits: data[index].finalUnits)
        self.values = data
    }

    func newFormula() {
        self.values = self.values.appended(PhysicalValue(name: "f", formula: "", values: nil, finalUnits: nil))
    }

    func newValues() {
        self.values = self.values.appended(PhysicalValue(name: "x", formula: nil, values: [M(v: 0)], finalUnits: [:]))
    }

    func removeValueAtIndex(_ ind: Int) {
        var data = self.values
        guard data.indices.contains(ind) else { return }
        data.remove(at: ind)
        self.values = data
    }

    private static let valuesEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.nonConformingFloatEncodingStrategy = .convertToString(
            positiveInfinity: "Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        return encoder
    }()

    private static let valuesDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        return decoder
    }()

    var values: [PhysicalValue] {
        get {
            guard !valueData.isEmpty else { return [] }
            if let decoded = try? Self.valuesDecoder.decode([PhysicalValue].self, from: valueData) {
                return decoded
            }
            return []
        }
        set(newValue) {
            if let encoded = try? Self.valuesEncoder.encode(newValue) {
                self.valueData = encoded
            }
        }
    }
}
