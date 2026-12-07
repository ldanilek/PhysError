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
