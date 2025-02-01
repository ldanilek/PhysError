//
//  PhysicsUnits.swift
//  PhysError
//
//  Created by Lee Danilek on 10/19/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

//import CollectionsFramework
//linking with the collections framework is not working, so I'll reference the files from that project directly.
//Important: don't change any files linked from CollectionsFramework! Change them from that project, if needed, but not from MultiMathFramework.

typealias Conversion = [UnitType: Unit]

//combines them together such that any conflicts result in the base unit
func += (inout c: Conversion, o: Conversion) {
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

enum UnitType: Int, Printable {
    case Distance=0, Time, Mass, Angle, Current
    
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
        return ""
    }
}

extension UnitType: Storable {
    init(archive: Archive) {
        var raw = Int(archive.objcObject as NSNumber)
        self = UnitType(rawValue: raw)!
    }
    func encode() -> Archive {
        return Archive(obj: NSNumber(integer: self.rawValue))
    }
}

enum Unit : Int, Printable {
    case Meters = 0, Kilometers, Miles, Decimeters, Centimeters, Millimeters, Feet
    case Seconds = 20, Hours, Minutes
    case Kilograms = 40, Grams
    case Degrees = 60, Radians
    case Amperes = 80
    //tried to include temperature units, but the offset was too confusing.
    
    //convert to the default unit.
    //multiply conversion by the value to get answer in default units.
    var conversion: Double {
        var factor: Double = 0 // factor * default unit = given unit, so multiplying by factor converts given unit into default unit
            switch self {
            case .Meters, .Seconds, .Kilograms, .Radians, .Amperes:
                factor = 1.0
            case .Decimeters:
                factor = 0.1
            case .Kilometers:
                factor = 1000.0
            case .Miles:
                factor = 1609.344
            case .Hours:
                factor = 3600.0
            case .Minutes:
                factor = 60.0
            case .Grams:
                factor = 0.001
            case .Degrees:
                factor = π/180
            case .Centimeters:
                factor = 0.01
            case .Millimeters:
                factor = 0.01
            case .Feet:
                factor = 0.3048
            }
            return factor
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
        case Radians:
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

extension Unit: Storable {
    init(archive: Archive) {
        var raw = Int(archive.objcObject as NSNumber)
        self = Unit(rawValue: raw)!
    }
    func encode() -> Archive {
        return Archive(obj: NSNumber(integer: self.rawValue))
    }
}

//units is actually a bag of UnitTypes.
//important: immutable
//better using UnitTypes instead of straight units because won't end up with something like mi/km as units, instead everything possible will cancel out.
struct Units : Equatable, Storable {
    let units: Bag<UnitType>
    init() {
        units = Bag()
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
    init(archive: Archive) {
        self.units = Bag<UnitType>(archive: archive)
    }
    func encode() -> Archive {
        return self.units.encode()
    }
}
let unitless = Units()
func * (u: Units, v: Units) -> Units {
    return Units(u.units*v.units)
}
func *= (inout u: Units, v: Units) {
    u = Units(u.units*v.units)
}
func / (u: Units, v: Units) -> Units {
    return Units(u.units/v.units)
}
func /= (inout u: Units, v: Units) {
    u = Units(u.units/v.units)
}
func *= (inout u: Units, o: UnitType) {
    u = Units(u.units * o)
}
func /= (inout u: Units, o: UnitType) {
    u = Units(u.units / o)
}
func * (u: Units, o: UnitType) -> Units {
    return Units(u.units*o)
}
func ** (u: Units, p: Double) -> Units {
    //to raise units to a power p, multiply the multiplicity of each unit by p
    return Units(u.units**p)
}
func / (u: Units, o: UnitType) -> Units {
    return Units(u.units/o)
}
func pow(u: UnitType, m: Int) -> Units {
    return Units(Bag().added(object: u, multiplicity: m))
}

func pow(u: Unit, m: Int) -> SpecificUnits {
    return SpecificUnits(Bag().added(object: u, multiplicity: m))
}
func *= (inout u: SpecificUnits, v: SpecificUnits) {
    u = SpecificUnits(u.units*v.units)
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
func / (o: Unit, u:SpecificUnits) -> SpecificUnits {
    return SpecificUnits(Bag([o: 1]) / u.units)
}
func / (o: SpecificUnits, u: SpecificUnits) -> SpecificUnits {
    return SpecificUnits(o.units / u.units)
}
func * (u: Unit, o: Unit) -> SpecificUnits {
    return SpecificUnits(Bag([u: 1, o: 1]))
}
func / (u: Unit, o: Unit) -> SpecificUnits {
    return SpecificUnits(Bag([u: 1, o: -1]))
}
func ** (u: Unit, p: Int) -> SpecificUnits {
    return SpecificUnits(Bag([u: p]))
}
func ** (u: SpecificUnits, p: Double) -> SpecificUnits {
    return SpecificUnits(u.units ** p)
}

func == (u: Units, v: Units) -> Bool {
    return u.units == v.units
}

struct SpecificUnits : Equatable, Printable {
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
//to make the syntax look nicer
//Wikipedia: In the SI system, there are seven fundamental units: kilogram, meter, candela, second, ampere, kelvin, and mole.
//fundamental units (just shortcuts)
let meters = Unit.Meters
let miles = Unit.Miles
let hours = Unit.Hours
let hour = Unit.Hours
let second = Unit.Seconds
let seconds = Unit.Seconds
let kilometers = Unit.Kilometers
let degrees = Unit.Degrees
let centimeters = Unit.Centimeters
let grams = Unit.Grams
let kilograms = Unit.Kilograms
let amps = Unit.Amperes

//derived units
let newtons = kilograms*meters/second**2
let joules = newtons * meters
let watts = joules/second
let volts = watts / amps
let ohms = watts / amps**2
let hertz = second**(-1)
let liter = Unit.Decimeters**3

let lengthStrings: [(name: String, unit: Unit)] = [("meters", meters), ("kilometers", kilometers), ("miles", miles), ("centimeters", centimeters), ("millimeters", Unit.Millimeters)]
let timeStrings: [(name: String, unit: Unit)] = [("seconds", seconds), ("hours", hours), ("minutes", Unit.Minutes)]
let massStrings: [(name: String, unit: Unit)] = [("kilograms", kilograms), ("grams", grams)]
let angleStrings: [(name: String, unit: Unit)] = [("degrees", degrees), ("radians", Unit.Radians)]
let currentStrings: [(name: String, unit: Unit)] = [("amperes", amps)]

let unitStrings: [(unitType: String, units: [(name: String, unit: Unit)])] = [("length", lengthStrings), ("time", timeStrings), ("mass", massStrings), ("angle", angleStrings), ("current", currentStrings)]

//speed of light is c velocity. Don't want to use c, because that will cause all sorts of conflicts
let cv = 299792458 * meters/second //this value has no error, because meters are defined to make this exactly true
//planck's constant is important. use reduced here instead? the wikipedia page mentions uncertainty but I don't understand the notation
let hP = 6.62606957e-34 * joules*seconds

func == (u: SpecificUnits, v: SpecificUnits) -> Bool {
    return u.units==v.units
}

extension M {
    init(_ v: Double, e: Double = 0, units:SpecificUnits = SpecificUnits()) {
        var accumulatedConversion: Double = 1
        var accumulatedUnits: Units = unitless
        for (unit, power) in units.units.data {
            accumulatedConversion *= pow(unit.conversion, Double(power))
            if unit.type != UnitType.Angle { //angle is actually unitless, when converted to radians.
                accumulatedUnits *= pow(unit.type, power)
            }
        }
        self.v = v*accumulatedConversion
        self.e = e*accumulatedConversion
        self.u = accumulatedUnits
    }
    
    func withUnits(u: Units) -> M {
        return M(v: self.v, e:self.e, units: u)
    }
    
    func convertTo(_ opconversion: Conversion? = [:], rounding: Bool = true) -> MOut {
        var conversion: Conversion = opconversion ?? [:]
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
        return MOut(self.v/accumulatedConversion, e: self.e/accumulatedConversion, u: accumulatedUnits, rounding: rounding)
    }
}


//imagine I have a number 4±2, and then I tell the computer that's actually in feet.
//I have to make the units [length] and convert the numbers into meters.
func * (m: M, u: Unit) -> M {
    return M(v: m.v*u.conversion, e: m.e*u.conversion, units: u.type==UnitType.Angle ? m.u : m.u * u.type)
}
func / (m: M, u: Unit) -> M {
    return M(v: m.v/u.conversion, e: m.e/u.conversion, units: u.type==UnitType.Angle ? m.u : m.u / u.type)
}
func * (d: Int, u: Unit) -> M {
    return M(v: Double(d))*u
}
func * (d: Double, u: Unit) -> M {
    return M(v: d)*u
}
func * (d: Double, u: SpecificUnits) -> M {
    return M(v: d)*u
}
func * (d: Int, u: SpecificUnits) -> M {
    return M(v: Double(d))*u
}
func * (var m: M, u: SpecificUnits) -> M {
    for (unit, power) in u.units.data {
        m = M(v: m.v*pow(unit.conversion, Double(power)), e: m.e*pow(unit.conversion, Double(power)), units: unit.type==UnitType.Angle ? m.u : m.u * pow(unit.type, power))
    }
    return m
}
func / (var m: M, u: SpecificUnits) -> M {
    for (unit, power) in u.units.data {
        m = M(v: m.v/pow(unit.conversion, Double(power)), e: m.e/pow(unit.conversion, Double(power)), units: unit.type==UnitType.Angle ? m.u : m.u / pow(unit.type, power))
    }
    return m
}


func applyUnits(ms: MList, u: SpecificUnits) -> MList {
    var output: MList = []
    for input in ms {
        output.append(input*u)
    }
    return output
}
func applyUnits(ms: MList, u: Unit) -> MList {
    var output: MList = []
    for input in ms {
        output.append(input*u)
    }
    return output
}


