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
    @NSManaged var valueData: Data?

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
            guard let data = valueData, !data.isEmpty else { return [] }
            if let decoded = try? Self.valuesDecoder.decode([PhysicalValue].self, from: data) {
                return decoded
            }
            if let legacy = Self.decodeLegacyValues(from: data) {
                return legacy
            }
            return []
        }
        set(newValue) {
            if let encoded = try? Self.valuesEncoder.encode(newValue) {
                self.valueData = encoded
            }
        }
    }

    // Decodes legacy Swift 1 NSKeyedArchiver blobs written by the original Archive/Storable stack.
    static func decodeLegacyValues(from data: Data) -> [PhysicalValue]? {
        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else {
            return nil
        }
        defer { unarchiver.finishDecoding() }
        unarchiver.requiresSecureCoding = false
        unarchiver.setClass(LegacyArchive.self, forClassName: "_TtC9PhysError7Archive")
        unarchiver.setClass(LegacyArchive.self, forClassName: "PhysError.Archive")
        guard let storedArray = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? [Any] else {
            return nil
        }
        var decoded: [PhysicalValue] = []
        decoded.reserveCapacity(storedArray.count)
        for item in storedArray {
            guard let archive = item as? LegacyArchive,
                  let physVal = decodeLegacyPhysicalValue(archive) else {
                return nil
            }
            decoded.append(physVal)
        }
        return decoded
    }

    private static func decodeLegacyPhysicalValue(_ archive: LegacyArchive) -> PhysicalValue? {
        guard let dict = archive.objcObject as? NSDictionary,
              let name = dict["name"] as? String else {
            return nil
        }
        let formula = dict["formula"] as? String

        var parsedValues: [M]? = nil
        if let rawValues = dict["values"] as? [Any] {
            var vals: [M] = []
            vals.reserveCapacity(rawValues.count)
            for item in rawValues {
                guard let mArchive = item as? LegacyArchive,
                      let m = decodeLegacyMeasurement(mArchive) else {
                    return nil
                }
                vals.append(m)
            }
            parsedValues = vals
        }

        var parsedFinalUnits: Conversion? = nil
        if let rawFinalUnits = dict["final units"] as? [Any] {
            var conv: Conversion = [:]
            for pair in rawFinalUnits {
                guard let pairArray = pair as? [Any],
                      pairArray.count == 2,
                      let typeArchive = pairArray[0] as? LegacyArchive,
                      let unitArchive = pairArray[1] as? LegacyArchive,
                      let unitType = decodeLegacyUnitType(typeArchive),
                      let unit = decodeLegacyUnit(unitArchive) else {
                    return nil
                }
                conv[unitType] = unit
            }
            parsedFinalUnits = conv
        }

        return PhysicalValue(name: name, formula: formula, values: parsedValues, finalUnits: parsedFinalUnits)
    }

    private static func decodeLegacyMeasurement(_ archive: LegacyArchive) -> M? {
        guard let dict = archive.objcObject as? NSDictionary,
              let v = (dict["v"] as? NSNumber)?.doubleValue,
              let e = (dict["e"] as? NSNumber)?.doubleValue,
              let uArchive = dict["u"] as? LegacyArchive,
              let units = decodeLegacyUnits(uArchive) else {
            return nil
        }
        return M(v: v, e: e).withUnits(units)
    }

    private static func decodeLegacyUnits(_ archive: LegacyArchive) -> Units? {
        guard let entries = archive.objcObject as? [Any] else { return nil }
        var bagData: [UnitType: Int] = [:]
        for entry in entries {
            guard let pair = entry as? [Any],
                  pair.count == 2,
                  let typeArchive = pair[0] as? LegacyArchive,
                  let unitType = decodeLegacyUnitType(typeArchive),
                  let occ = (pair[1] as? NSNumber)?.intValue else {
                return nil
            }
            if occ != 0 {
                bagData[unitType] = occ
            }
        }
        return Units(Bag(bagData))
    }

    private static func decodeLegacyUnitType(_ archive: LegacyArchive) -> UnitType? {
        guard let raw = (archive.objcObject as? NSNumber)?.intValue else { return nil }
        return UnitType(rawValue: raw)
    }

    private static func decodeLegacyUnit(_ archive: LegacyArchive) -> Unit? {
        guard let raw = (archive.objcObject as? NSNumber)?.intValue else { return nil }
        return Unit(rawValue: raw)
    }
}

@objc(PhysErrorLegacyArchive)
private final class LegacyArchive: NSObject, NSCoding {
    static let archiveKey = "Archive Objective-C Object"
    let objcObject: Any

    init(objcObject: Any) {
        self.objcObject = objcObject
    }

    required init?(coder: NSCoder) {
        guard let obj = coder.decodeObject(forKey: Self.archiveKey) else {
            return nil
        }
        self.objcObject = obj
    }

    func encode(with coder: NSCoder) {
        coder.encode(objcObject, forKey: Self.archiveKey)
    }
}
