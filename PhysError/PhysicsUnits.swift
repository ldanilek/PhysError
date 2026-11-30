//
//  PhysicsUnits.swift
//  PhysError
//
//  Created by Lee Danilek on 10/19/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

typealias Conversion = [UnitType: Unit]

// Combines conversions such that any conflicts result in the base unit
func += (c: inout Conversion, o: Conversion) {
    for (unitType, unit) in o {
        if let alreadyUnit = c[unitType] {
            if alreadyUnit != unit {
                c[unitType] = unitType.defaultUnit
            }
        } else {
            c[unitType] = unit
        }
    }
}

enum UnitType: Int, CustomStringConvertible, Codable, Hashable, CaseIterable {
    case Distance = 0, Time, Mass, Angle, Current

    var defaultUnit: Unit {
        switch self {
        case .Distance:
            return .Meters
        case .Time:
            return .Seconds
        case .Mass:
            return .Kilograms
        case .Angle:
            return .Radians
        case .Current:
            return .Amperes
        }
    }

    var description: String {
        switch self {
        case .Distance: return "L"
        case .Time: return "T"
        case .Mass: return "M"
        case .Angle: return "rad"
        case .Current: return "I"
        }
    }
}

enum Unit: Int, CustomStringConvertible, Codable, Hashable, CaseIterable {
    case Meters = 0, Kilometers, Miles, Decimeters, Centimeters, Millimeters, Feet
    case Seconds = 20, Hours, Minutes
    case Kilograms = 40, Grams
    case Degrees = 60, Radians
    case Amperes = 80

    // Multiply conversion by the value to get answer in default units.
    var conversion: Double {
        switch self {
        case .Meters, .Seconds, .Kilograms, .Radians, .Amperes:
            return 1.0
        case .Decimeters:
            return 0.1
        case .Kilometers:
            return 1000.0
        case .Miles:
            return 1609.344
        case .Hours:
            return 3600.0
        case .Minutes:
            return 60.0
        case .Grams:
            return 0.001
        case .Degrees:
            return π / 180.0
        case .Centimeters:
            return 0.01
        case .Millimeters:
            return 0.001
        case .Feet:
            return 0.3048
        }
    }

    var type: UnitType {
        switch self {
        case .Miles, .Kilometers, .Meters, .Centimeters, .Millimeters, .Decimeters, .Feet:
            return .Distance
        case .Seconds, .Hours, .Minutes:
            return .Time
        case .Kilograms, .Grams:
            return .Mass
        case .Degrees, .Radians:
            return .Angle
        case .Amperes:
            return .Current
        }
    }

    var description: String {
        switch self {
        case .Meters:
            return "m"
        case .Seconds:
            return "s"
        case .Kilograms:
            return "kg"
        case .Radians:
            return "rad"
        case .Kilometers:
            return "km"
        case .Miles:
            return "mi"
        case .Hours:
            return "hr"
        case .Grams:
            return "g"
        case .Degrees:
            return "°"
        case .Centimeters:
            return "cm"
        case .Millimeters:
            return "mm"
        case .Amperes:
            return "A"
        case .Decimeters:
            return "dm"
        case .Feet:
            return "ft"
        case .Minutes:
            return "min"
        }
    }
}

// Units is a bag of UnitTypes so compatible units cancel out automatically.
struct Units: Equatable, Codable {
    let units: Bag<UnitType>

    init() {
        units = Bag()
    }

    func checkedPower(_ p: Double) -> Units? {
        guard let powered = units.checkedPower(p) else { return nil }
        return Units(powered)
    }

    init(_ units: Bag<UnitType>) {
        self.units = units
    }

    init(_ units: [UnitType: Int]) {
        self.units = Bag(units)
    }

    init(_ unit: UnitType) {
        self.units = Bag([unit: 1])
    }

    var printable: String {
        return "\(units.data)"
    }
}

let unitless = Units()

func * (u: Units, v: Units) -> Units {
    return Units(u.units * v.units)
}

func *= (u: inout Units, v: Units) {
    u = Units(u.units * v.units)
}

func / (u: Units, v: Units) -> Units {
    return Units(u.units / v.units)
}

func /= (u: inout Units, v: Units) {
    u = Units(u.units / v.units)
}

func *= (u: inout Units, o: UnitType) {
    u = Units(u.units * o)
}

func /= (u: inout Units, o: UnitType) {
    u = Units(u.units / o)
}

func * (u: Units, o: UnitType) -> Units {
    return Units(u.units * o)
}

func ** (u: Units, p: Double) -> Units {
    return Units(u.units ** p)
}

func / (u: Units, o: UnitType) -> Units {
    return Units(u.units / o)
}

func pow(_ u: UnitType, _ m: Int) -> Units {
    return Units(Bag().added(object: u, multiplicity: m))
}

func pow(_ u: Unit, _ m: Int) -> SpecificUnits {
    return SpecificUnits(Bag().added(object: u, multiplicity: m))
}

func *= (u: inout SpecificUnits, v: SpecificUnits) {
    u = SpecificUnits(u.units * v.units)
}

func * (u: SpecificUnits, o: Unit) -> SpecificUnits {
    return SpecificUnits(u.units * o)
}

func * (o: Unit, u: SpecificUnits) -> SpecificUnits {
    return SpecificUnits(u.units * o)
}

func * (o: SpecificUnits, u: SpecificUnits) -> SpecificUnits {
    return SpecificUnits(o.units * u.units)
}

func / (u: SpecificUnits, o: Unit) -> SpecificUnits {
    return SpecificUnits(u.units / o)
}

func / (o: Unit, u: SpecificUnits) -> SpecificUnits {
    return SpecificUnits(Bag([o: 1]) / u.units)
}

func / (o: SpecificUnits, u: SpecificUnits) -> SpecificUnits {
    return SpecificUnits(o.units / u.units)
}

func * (u: Unit, o: Unit) -> SpecificUnits {
    return SpecificUnits(Bag([u: 1]).added(o))
}

func / (u: Unit, o: Unit) -> SpecificUnits {
    return SpecificUnits(Bag([u: 1]).removed(o))
}

func ** (u: Unit, p: Int) -> SpecificUnits {
    return SpecificUnits(Bag([u: p]))
}

func ** (u: SpecificUnits, p: Double) -> SpecificUnits {
    return SpecificUnits(u.units ** p)
}

struct SpecificUnits: Equatable, CustomStringConvertible {
    let units: Bag<Unit>

    init() {
        units = Bag()
    }

    init(_ units: Bag<Unit>) {
        self.units = units
    }

    init(_ units: [Unit: Int]) {
        self.units = Bag(units)
    }

    init(_ unit: Unit) {
        self.units = Bag([unit: 1])
    }

    var description: String {
        return units.description
    }
}

// Fundamental unit shortcuts
let meters = Unit.Meters
let miles = Unit.Miles
let hours = Unit.Hours
let hour = Unit.Hours
let second = Unit.Seconds
let seconds = Unit.Seconds
let kilometers = Unit.Kilometers
let degrees = Unit.Degrees
let centimeters = Unit.Centimeters
let millimeters = Unit.Millimeters
let grams = Unit.Grams
let kilograms = Unit.Kilograms
let amps = Unit.Amperes

// Derived units
let newtons = kilograms * meters / second ** 2
let joules = newtons * meters
let watts = joules / second
let volts = watts / amps
let ohms = watts / amps ** 2
let hertz = second ** (-1)
let liter = Unit.Decimeters ** 3

let lengthStrings: [(name: String, unit: Unit)] = [
    ("meters", meters),
    ("kilometers", kilometers),
    ("miles", miles),
    ("decimeters", Unit.Decimeters),
    ("centimeters", centimeters),
    ("millimeters", Unit.Millimeters),
    ("feet", Unit.Feet)
]
let timeStrings: [(name: String, unit: Unit)] = [
    ("seconds", seconds),
    ("hours", hours),
    ("minutes", Unit.Minutes)
]
let massStrings: [(name: String, unit: Unit)] = [
    ("kilograms", kilograms),
    ("grams", grams)
]
let angleStrings: [(name: String, unit: Unit)] = [
    ("degrees", degrees),
    ("radians", Unit.Radians)
]
let currentStrings: [(name: String, unit: Unit)] = [
    ("amperes", amps)
]

let unitStrings: [(unitType: String, units: [(name: String, unit: Unit)])] = [
    ("length", lengthStrings),
    ("time", timeStrings),
    ("mass", massStrings),
    ("angle", angleStrings),
    ("current", currentStrings)
]

// Speed of light (exact by definition of the meter)
let cv = 299792458 * meters / second
// Planck's constant
let hP = 6.62606957e-34 * joules * seconds

extension M {
    init(_ v: Double, e: Double = 0, units: SpecificUnits = SpecificUnits()) {
        var accumulatedConversion: Double = 1
        var accumulatedUnits: Units = unitless
        for (unit, power) in units.units.data {
            accumulatedConversion *= pow(unit.conversion, Double(power))
            if unit.type != UnitType.Angle { // angle is unitless when converted to radians
                accumulatedUnits *= pow(unit.type, power)
            }
        }
        self.v = v * accumulatedConversion
        self.e = e * accumulatedConversion
        self.u = accumulatedUnits
    }

    func withUnits(_ u: Units) -> M {
        return M(v: self.v, e: self.e, units: u)
    }

    func convertTo(_ opconversion: Conversion? = [:], rounding: Bool = true) -> MOut {
        let conversion: Conversion = opconversion ?? [:]
        var accumulatedConversion: Double = 1
        var accumulatedUnits = SpecificUnits()
        for (unitType, power) in self.u.units.data {
            if let unit = conversion[unitType] {
                assert(unit.type == unitType, "Unit for substitution has to be of the same type as base unit")
                accumulatedConversion *= pow(unit.conversion, Double(power))
                accumulatedUnits *= pow(unit, power)
            } else {
                accumulatedUnits *= pow(unitType.defaultUnit, power)
            }
        }
        return MOut(self.v / accumulatedConversion, e: self.e / accumulatedConversion, u: accumulatedUnits, rounding: rounding)
    }
}

func * (m: M, u: Unit) -> M {
    return M(v: m.v * u.conversion, e: m.e * u.conversion, units: u.type == UnitType.Angle ? m.u : m.u * u.type)
}

func / (m: M, u: Unit) -> M {
    return M(v: m.v / u.conversion, e: m.e / u.conversion, units: u.type == UnitType.Angle ? m.u : m.u / u.type)
}

func * (d: Int, u: Unit) -> M {
    return M(v: Double(d)) * u
}

func * (d: Double, u: Unit) -> M {
    return M(v: d) * u
}

func * (d: Double, u: SpecificUnits) -> M {
    return M(v: d) * u
}

func * (d: Int, u: SpecificUnits) -> M {
    return M(v: Double(d)) * u
}

func * (m: M, u: SpecificUnits) -> M {
    var result = m
    for (unit, power) in u.units.data {
        let factor = pow(unit.conversion, Double(power))
        result = M(
            v: result.v * factor,
            e: result.e * factor,
            units: unit.type == UnitType.Angle ? result.u : result.u * pow(unit.type, power)
        )
    }
    return result
}

func / (m: M, u: SpecificUnits) -> M {
    var result = m
    for (unit, power) in u.units.data {
        let factor = pow(unit.conversion, Double(power))
        result = M(
            v: result.v / factor,
            e: result.e / factor,
            units: unit.type == UnitType.Angle ? result.u : result.u / pow(unit.type, power)
        )
    }
    return result
}

func applyUnits(_ ms: MList, _ u: SpecificUnits) -> MList {
    return ms.map { $0 * u }
}

func applyUnits(_ ms: MList, _ u: Unit) -> MList {
    return ms.map { $0 * u }
}
