//
//  PhysErrorTests.swift
//  PhysErrorTests
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import UIKit
import CoreData
import XCTest
@testable import PhysError

private typealias Unit = PhysError.Unit

class PhysErrorTests: XCTestCase {

    // MARK: - ComplexMath & Constants

    func testPiConstantIsAccurate() {
        XCTAssertEqual(π, Double.pi, accuracy: 1e-15)
        XCTAssertEqual(pi, Double.pi, accuracy: 1e-15)
        XCTAssertEqual(Unit.Degrees.conversion, Double.pi / 180.0, accuracy: 1e-15)
    }

    func testComplexOperations() {
        let a = C(a: 3, b: 4)
        XCTAssertEqual(abs(a), 5.0, accuracy: 1e-12)
        XCTAssertTrue((a + C(a: 1, b: -2)) == C(a: 4, b: 2))
        XCTAssertTrue((i * i) == C(-1))
        XCTAssertTrue(exp(i * π) ~~ C(-1))
    }

    // MARK: - Bag

    func testBagCancellationAndZeroMultiplicity() {
        var bag = Bag<Unit>()
        bag = bag.added(object: .Meters, multiplicity: 0)
        XCTAssertTrue(bag.data.isEmpty)

        bag /= .Meters
        XCTAssertEqual(bag.data[.Meters], -1)
        bag *= .Meters
        XCTAssertNil(bag.data[.Meters])
        XCTAssertTrue(bag.data.isEmpty)
        XCTAssertEqual(bag.description, "")
    }

    func testBagDescription() {
        let speed = Bag<Unit>([.Meters: 1, .Seconds: -1])
        XCTAssertEqual(speed.description, "m/s")

        let accel = Bag<Unit>([.Meters: 1, .Seconds: -2])
        XCTAssertEqual(accel.description, "m/s²")

        let freq = Bag<Unit>([.Seconds: -1])
        XCTAssertEqual(freq.description, "1/s")
    }

    // MARK: - PhysicsUnits

    func testMillimetersConversionFactor() {
        XCTAssertEqual(Unit.Millimeters.conversion, 0.001, accuracy: 1e-12)
        let length = (1000 ± 5) * millimeters
        XCTAssertEqual(length.v, 1.0, accuracy: 1e-12)
        XCTAssertEqual(length.e, 0.005, accuracy: 1e-12)
    }

    func testDerivedUnitsAndConversions() {
        let distance = (1 ± 0.1) * kilometers
        XCTAssertEqual(distance.v, 1000.0, accuracy: 1e-9)
        let out = distance.convertTo([.Distance: .Meters], rounding: false)
        XCTAssertEqual(out.v, 1000.0, accuracy: 1e-9)
        XCTAssertEqual(out.u.description, "m")

        let angle = (180 ± 0) * degrees
        XCTAssertEqual(angle.v, Double.pi, accuracy: 1e-12)
        XCTAssertEqual(angle.u, unitless)
    }

    func testOscilloscope() {
        let testVar = (5 ± 0.2) * volts
        XCTAssertFalse(testVar.description.isEmpty)
        let square = testVar ** 2.m
        guard let result = square.computed() else {
            XCTFail("Expected non-nil result for voltage squared")
            return
        }
        XCTAssertEqual(result.v, 25.0, accuracy: 1e-9)
        XCTAssertEqual(result.e, 2.0, accuracy: 1e-9)
    }

    // MARK: - Error Propagation & Formula Bugs

    func testNaturalLogDoesNotCrashAndChecksUnits() {
        let x = Variable(str: "x")
        let lnFormula = log(x)

        let unitlessResult = lnFormula.computed([x: M(v: Darwin.M_E, e: 0.1)])
        XCTAssertNotNil(unitlessResult)
        XCTAssertEqual(unitlessResult!.v, 1.0, accuracy: 1e-12)
        XCTAssertEqual(unitlessResult!.e, 0.1 / Darwin.M_E, accuracy: 1e-12)

        // Taking ln of a value with units should return nil, not crash
        let withUnitsResult = lnFormula.computed([x: (2 ± 0.1) * meters])
        XCTAssertNil(withUnitsResult)
    }

    func testPowerPartialDerivativeWithVariableExponent() {
        // f(x, y) = x^y at x = 2 ± 0.1, y = 3 ± 0.2
        // df/dx = y * x^(y-1) = 3 * 4 = 12
        // df/dy = x^y * ln(x) = 8 * ln(2)
        let x = Variable(str: "x")
        let y = Variable(str: "y")
        let f = x ** y
        let result = f.computed([x: 2 ± 0.1, y: 3 ± 0.2])
        XCTAssertNotNil(result)
        XCTAssertEqual(result!.v, 8.0, accuracy: 1e-12)
        let expectedError = sqrt(pow(12.0 * 0.1, 2) + pow(8.0 * log(2.0) * 0.2, 2))
        XCTAssertEqual(result!.e, expectedError, accuracy: 1e-9)
    }

    func testPowerWithNegativeBaseAndConstantExponent() {
        // (-3 ± 0.1)^2 = 9 ± 0.6 (must not evaluate ln(-3) -> NaN)
        let x = Variable(str: "x")
        let f = x ** 2.m
        let result = f.computed([x: -3 ± 0.1])
        XCTAssertNotNil(result)
        XCTAssertEqual(result!.v, 9.0, accuracy: 1e-12)
        XCTAssertEqual(result!.e, 0.6, accuracy: 1e-12)
    }

    func testIndependentVariablesWithIdenticalValues() {
        let x = Variable(str: "x")
        let y = Variable(str: "y")
        let m = 5 ± 0.1

        // Independent variables: x + y -> error = sqrt(0.1^2 + 0.1^2)
        let sumXY = (x + y).computed([x: m, y: m])
        XCTAssertNotNil(sumXY)
        XCTAssertEqual(sumXY!.v, 10.0, accuracy: 1e-12)
        XCTAssertEqual(sumXY!.e, sqrt(0.02), accuracy: 1e-12)

        // Same variable twice: x + x -> correlated, error = 2 * 0.1 = 0.2
        let sumXX = (x + x).computed([x: m])
        XCTAssertNotNil(sumXX)
        XCTAssertEqual(sumXX!.v, 10.0, accuracy: 1e-12)
        XCTAssertEqual(sumXX!.e, 0.2, accuracy: 1e-12)
    }

    func testMOutHandlesInfiniteAndZeroErrorsWithoutHanging() {
        let infOut = MOut(1.0, e: .infinity, u: SpecificUnits(), rounding: true)
        XCTAssertTrue(infOut.e.isInfinite)

        let nanOut = MOut(.nan, e: .nan, u: SpecificUnits(), rounding: true)
        XCTAssertTrue(nanOut.v.isNaN)

        let rounded = MOut(12.345, e: 0.23, u: SpecificUnits(), rounding: true)
        XCTAssertEqual(rounded.v, 12.3, accuracy: 1e-9)
        XCTAssertEqual(rounded.e, 0.2, accuracy: 1e-9)
    }

    func testMeanEmptyList() {
        let emptyMean = mean([])
        XCTAssertEqual(emptyMean.v, 0)
        XCTAssertEqual(emptyMean.e, 0)
    }

    // MARK: - StringMath Parsing

    func testStringMathAssociativityAndPrecedence() {
        XCTAssertEqual("10-3-2".computed()?.v ?? .nan, 5.0, accuracy: 1e-12)
        XCTAssertEqual("10-3+2".computed()?.v ?? .nan, 9.0, accuracy: 1e-12)
        XCTAssertEqual("12/3/2".computed()?.v ?? .nan, 2.0, accuracy: 1e-12)
        XCTAssertEqual("2+3*4".computed()?.v ?? .nan, 14.0, accuracy: 1e-12)
        XCTAssertEqual("2*3^2".computed()?.v ?? .nan, 18.0, accuracy: 1e-12)
        XCTAssertEqual("2^3^2".computed()?.v ?? .nan, 512.0, accuracy: 1e-12)
    }

    func testStringMathWhitespaceAndScientificNotation() {
        let x = Variable(str: "x")
        let result = " 2 * x + 1 ".computed([x: 3 ± 0.1])
        XCTAssertNotNil(result)
        XCTAssertEqual(result!.v, 7.0, accuracy: 1e-12)
        XCTAssertEqual(result!.e, 0.2, accuracy: 1e-12)

        let sci = "1e-3 + 2.5e-3".computed()
        XCTAssertNotNil(sci)
        XCTAssertEqual(sci!.v, 0.0035, accuracy: 1e-12)
    }

    func testStringMathUnaryFunctionsAndImplicitMultiplication() {
        XCTAssertEqual("sqrt(16)".computed()?.v ?? .nan, 4.0, accuracy: 1e-12)
        XCTAssertEqual("ln(exp(2))".computed()?.v ?? .nan, 2.0, accuracy: 1e-12)
        XCTAssertEqual("2(3+4)".computed()?.v ?? .nan, 14.0, accuracy: 1e-12)
        XCTAssertEqual("2*-3".computed()?.v ?? .nan, -6.0, accuracy: 1e-12)
    }

    func testStringMathMalformedInputDoesNotCrash() {
        XCTAssertNil("".computed())
        XCTAssertNil("(".computed())
        XCTAssertNil(")(".computed())
        XCTAssertNil("()".computed())
    }

    // MARK: - Calculator & Codable

    func testCalculatorEvaluatesFormulaAndCodableRoundTrip() throws {
        let v = PhysicalValue(name: "d", formula: nil, values: [(10 ± 0.5) * meters, (20 ± 0.5) * meters], finalUnits: [.Distance: .Meters])
        let t = PhysicalValue(name: "t", formula: nil, values: [(2 ± 0.1) * seconds, (4 ± 0.1) * seconds], finalUnits: [.Time: .Seconds])
        let speed = PhysicalValue(name: "v", formula: "d / t", values: nil, finalUnits: nil)

        let calc = Calculator([v, t, speed])
        let results = calc.calculate(atIndex: 2)
        XCTAssertEqual(results?.count, 2)
        XCTAssertEqual(results?[0].v ?? .nan, 5.0, accuracy: 1e-9)
        XCTAssertEqual(results?[1].v ?? .nan, 5.0, accuracy: 1e-9)

        let encoded = try JSONEncoder().encode([v, t, speed])
        let decoded = try JSONDecoder().decode([PhysicalValue].self, from: encoded)
        XCTAssertEqual(decoded, [v, t, speed])
    }

    // MARK: - Review Regression Tests

    func testLargePowerOnUnitfulMeasurementDoesNotCrash() {
        let x = Variable(str: "x")
        let result = "x^1e+19".computed([x: (2 ± 0.1) * meters])
        XCTAssertNil(result)
        XCTAssertNil(Bag<Unit>([.Meters: 1]).checkedPower(1e19))
        XCTAssertTrue(Bag<Unit>([.Meters: 1]).power(1e19).data.isEmpty)
    }

    func testSpacedVariableNamesAndTrailingEIdentifiers() {
        let trialMass = Variable(str: "Trial Mass")
        let spaced = "2 * Trial Mass + 1".computed([trialMass: 3 ± 0.1])
        XCTAssertNotNil(spaced)
        XCTAssertEqual(spaced!.v, 7.0, accuracy: 1e-12)
        XCTAssertEqual(spaced!.e, 0.2, accuracy: 1e-12)

        let co2e = Variable(str: "CO2e")
        let diff = "CO2e-1".computed([co2e: 5 ± 0.2])
        XCTAssertNotNil(diff)
        XCTAssertEqual(diff!.v, 4.0, accuracy: 1e-12)
        XCTAssertEqual(diff!.e, 0.2, accuracy: 1e-12)

        let negSci = "-1e-3 + 2e-3".computed()
        XCTAssertNotNil(negSci)
        XCTAssertEqual(negSci!.v, 0.001, accuracy: 1e-12)
    }

    func testProjectValuesHandlesNonFiniteFloatsWithoutDroppingEdits() {
        let container = NSPersistentContainer(name: "PhysError")
        let desc = NSPersistentStoreDescription()
        desc.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [desc]
        let exp = expectation(description: "store loaded")
        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 5)

        let ctx = container.viewContext
        let entity = NSEntityDescription.entity(forEntityName: "Project", in: ctx)!
        let project = Project(entity: entity, insertInto: ctx)
        project.name = "Test"
        project.dateCreated = Date()
        project.dateEdited = Date()

        let nonFinite = PhysicalValue(name: "x", formula: nil, values: [M(v: .infinity, e: .nan), M(v: 42, e: 0.5)], finalUnits: [:])
        project.values = [nonFinite]
        XCTAssertEqual(project.values.count, 1)
        XCTAssertEqual(project.values[0].values?.count, 2)
        XCTAssertTrue(project.values[0].values?[0].v.isInfinite ?? false)
        XCTAssertEqual(project.values[0].values?[1].v ?? .nan, 42.0, accuracy: 1e-12)
    }

    func testLegacySwift1NSKeyedArchiverProjectLoadsAndReSavesAcrossReopen() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let storeURL = tempDir.appendingPathComponent("PhysError.sqlite")

        func loadContainer() throws -> NSPersistentContainer {
            let container = NSPersistentContainer(name: "PhysError")
            let desc = NSPersistentStoreDescription(url: storeURL)
            container.persistentStoreDescriptions = [desc]
            var loadError: Error?
            let exp = expectation(description: "sqlite store loaded")
            container.loadPersistentStores { _, error in
                loadError = error
                exp.fulfill()
            }
            wait(for: [exp], timeout: 5)
            if let loadError = loadError { throw loadError }
            return container
        }

        // 1. Build a faithful Swift 1 NSKeyedArchiver blob with mangled class name `_TtC9PhysError7Archive`.
        let unitTypeDistance = Swift1Archive(NSNumber(value: UnitType.Distance.rawValue))
        let unitCentimeters = Swift1Archive(NSNumber(value: Unit.Centimeters.rawValue))
        let unitBagEntries = NSArray(object: NSArray(objects: unitTypeDistance, NSNumber(value: 1)))
        let unitsArchive = Swift1Archive(unitBagEntries)

        let measurementDict = NSMutableDictionary()
        measurementDict["v"] = NSNumber(value: 10.0)
        measurementDict["e"] = NSNumber(value: 0.5)
        measurementDict["u"] = unitsArchive
        let measurementArchive = Swift1Archive(measurementDict)

        let measuredDict = NSMutableDictionary()
        measuredDict["name"] = NSString(string: "x")
        measuredDict["values"] = NSArray(object: measurementArchive)
        measuredDict["final units"] = NSArray(object: NSArray(objects: unitTypeDistance, unitCentimeters))
        let measuredArchive = Swift1Archive(measuredDict)

        let formulaDict = NSMutableDictionary()
        formulaDict["name"] = NSString(string: "f")
        formulaDict["formula"] = NSString(string: "2*x")
        let formulaArchive = Swift1Archive(formulaDict)

        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.setClassName("_TtC9PhysError7Archive", for: Swift1Archive.self)
        archiver.encode(NSArray(objects: measuredArchive, formulaArchive), forKey: NSKeyedArchiveRootObjectKey)
        archiver.finishEncoding()
        let legacyData = archiver.encodedData

        // 2. Seed SQLite store with the legacy archived blob, then tear down the container.
        do {
            let container = try loadContainer()
            let ctx = container.viewContext
            let entity = NSEntityDescription.entity(forEntityName: "Project", in: ctx)!
            let project = Project(entity: entity, insertInto: ctx)
            project.name = "Legacy Optics Lab"
            project.dateCreated = Date(timeIntervalSince1970: 1_413_500_000)
            project.dateEdited = Date(timeIntervalSince1970: 1_413_500_000)
            project.valueData = legacyData
            try ctx.save()
        }

        // 3. Reopen SQLite store in a fresh container (simulating app upgrade) and verify legacy lab loads.
        do {
            let container = try loadContainer()
            let request = NSFetchRequest<Project>(entityName: "Project")
            let projects = try container.viewContext.fetch(request)
            XCTAssertEqual(projects.count, 1)
            let loaded = projects[0]
            XCTAssertEqual(loaded.name, "Legacy Optics Lab")

            let vals = loaded.values
            XCTAssertEqual(vals.count, 2)
            XCTAssertEqual(vals[0].name, "x")
            XCTAssertEqual(vals[0].values?.count, 1)
            XCTAssertEqual(vals[0].values?[0].v ?? .nan, 10.0, accuracy: 1e-12)
            XCTAssertEqual(vals[0].values?[0].e ?? .nan, 0.5, accuracy: 1e-12)
            XCTAssertEqual(vals[0].values?[0].u, Units(.Distance))
            XCTAssertEqual(vals[0].finalUnits?[.Distance], .Centimeters)

            XCTAssertEqual(vals[1].name, "f")
            XCTAssertEqual(vals[1].formula, "2*x")
            let computed = try XCTUnwrap(loaded.calculator.calculate(atIndex: 1))
            XCTAssertEqual(computed.count, 1)
            XCTAssertEqual(computed[0].v, 20.0, accuracy: 1e-12)
            XCTAssertEqual(computed[0].e, 1.0, accuracy: 1e-12)
            XCTAssertEqual(computed[0].u, Units(.Distance))

            // Mutate and save so the project transitions to JSON persistence.
            loaded.setFormula("3*x", atIndex: 1)
            try container.viewContext.save()
        }

        // 4. Reopen a third time and confirm the mutated value persists cleanly as JSON.
        do {
            let container = try loadContainer()
            let request = NSFetchRequest<Project>(entityName: "Project")
            let projects = try container.viewContext.fetch(request)
            XCTAssertEqual(projects.count, 1)
            XCTAssertEqual(projects[0].values[1].formula, "3*x")
            let computed = try XCTUnwrap(projects[0].calculator.calculate(atIndex: 1))
            XCTAssertEqual(computed.first?.v ?? .nan, 30.0, accuracy: 1e-12)
        }
    }
}

@objc(PhysErrorTestSwift1Archive)
private final class Swift1Archive: NSObject, NSCoding {
    static let archiveKey = "Archive Objective-C Object"
    let objcObject: Any

    init(_ objcObject: Any) {
        self.objcObject = objcObject
    }

    required init?(coder: NSCoder) {
        guard let obj = coder.decodeObject(forKey: Self.archiveKey) else { return nil }
        self.objcObject = obj
    }

    func encode(with coder: NSCoder) {
        coder.encode(objcObject, forKey: Self.archiveKey)
    }
}
