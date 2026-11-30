//
//  Bag.swift
//  CollectionsFramework
//
//  Created by Lee Danilek on 10/4/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

extension Array {
    func appended(_ val: Element) -> [Element] {
        var arr = self
        arr.append(val)
        return arr
    }
}

// A bag contains objects. It is unordered and keeps track of how many of each object it contains.
// A bag can contain a negative amount of each object, represented as a product of each object
// to the power of its multiplicity (e.g. shirts^2 / socks^3).
class MutableBag<T: Hashable> {
    var data: [T: Int] = [:]

    init() {}

    init(_ values: [T: Int]) {
        data = values.filter { $0.value != 0 }
    }

    func add(_ obj: T) {
        added(obj, multiplicity: 1)
    }

    func added(_ obj: T, multiplicity: Int) {
        guard multiplicity != 0 else { return }
        if let currentOccurrences = data[obj] {
            let updated = currentOccurrences + multiplicity
            data[obj] = updated == 0 ? nil : updated
        } else {
            data[obj] = multiplicity
        }
    }

    func remove(_ obj: T) {
        added(obj, multiplicity: -1)
    }
}

func *= <T: Hashable>(b: inout MutableBag<T>, o: T) {
    b.add(o)
}

func /= <T: Hashable>(b: inout MutableBag<T>, o: T) {
    b.remove(o)
}

struct Bag<T: Hashable & CustomStringConvertible>: CustomStringConvertible, Equatable {
    let data: [T: Int]

    init(_ data: [T: Int]) {
        self.data = data.filter { $0.value != 0 }
    }

    init() {
        self.data = [:]
    }

    func added(_ obj: T) -> Bag<T> {
        return added(object: obj, multiplicity: 1)
    }

    func added(object obj: T, multiplicity: Int) -> Bag<T> {
        guard multiplicity != 0 else { return self }
        var changingData = data
        if let currentOccurrences = data[obj] {
            let updated = currentOccurrences + multiplicity
            changingData[obj] = updated == 0 ? nil : updated
        } else {
            changingData[obj] = multiplicity
        }
        return Bag(changingData)
    }

    func removed(_ obj: T) -> Bag<T> {
        return added(object: obj, multiplicity: -1)
    }

    func mutableCopy() -> MutableBag<T> {
        return MutableBag(data)
    }

    func union(_ b: Bag<T>) -> Bag<T> {
        var changing = self
        for (obj, occurrences) in b.data {
            changing = changing.added(object: obj, multiplicity: occurrences)
        }
        return changing
    }

    func minus(_ b: Bag<T>) -> Bag<T> {
        var changing = self
        for (obj, occurrences) in b.data {
            changing = changing.added(object: obj, multiplicity: -occurrences)
        }
        return changing
    }

    func checkedPower(_ p: Double) -> Bag<T>? {
        guard p.isFinite else { return nil }
        var changing = Bag<T>()
        for (obj, occurrences) in self.data {
            let scaled = (Double(occurrences) * p).rounded()
            guard scaled.isFinite, let newMultiplicity = Int(exactly: scaled) else {
                return nil
            }
            if newMultiplicity != 0 {
                changing = changing.added(object: obj, multiplicity: newMultiplicity)
            }
        }
        return changing
    }

    func power(_ p: Double) -> Bag<T> {
        return checkedPower(p) ?? Bag<T>()
    }

    var description: String {
        var numerator = ""
        var denominator = ""
        var elementsInDenominator = 0 // if >1, needs parentheses around denominator like s/(kg²m)
        let sortedEntries = self.data.sorted { $0.key.description < $1.key.description }
        for (obj, occurrences) in sortedEntries {
            switch occurrences {
            case 0:
                continue
            case 1:
                numerator += obj.description
            case let x where x > 1:
                numerator += obj.description + makeExponent(x)
            case -1:
                elementsInDenominator += 1
                denominator += obj.description
            default:
                elementsInDenominator += 1
                denominator += obj.description + makeExponent(-occurrences)
            }
        }
        var denominatorString = denominator
        if elementsInDenominator > 1 {
            denominatorString = "(" + denominator + ")"
        }
        if numerator.isEmpty {
            if denominator.isEmpty {
                return ""
            } else {
                return "1/\(denominatorString)"
            }
        } else {
            if denominator.isEmpty {
                return numerator
            } else {
                return numerator + "/\(denominatorString)"
            }
        }
    }
}

extension Bag: Codable where T: Codable {}

func makeExponent(_ x: Int) -> String {
    let superscripts: [Character: Character] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
        "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "-": "⁻"
    ]
    return String("\(x)".map { superscripts[$0] ?? $0 })
}

func *= <T: Hashable & CustomStringConvertible>(b: inout Bag<T>, o: T) {
    b = b.added(o)
}

func /= <T: Hashable & CustomStringConvertible>(b: inout Bag<T>, o: T) {
    b = b.removed(o)
}

func * <T: Hashable & CustomStringConvertible>(b: Bag<T>, o: T) -> Bag<T> {
    return b.added(o)
}

func / <T: Hashable & CustomStringConvertible>(b: Bag<T>, o: T) -> Bag<T> {
    return b.removed(o)
}

func * <T: Hashable & CustomStringConvertible>(b: Bag<T>, o: Bag<T>) -> Bag<T> {
    return b.union(o)
}

func / <T: Hashable & CustomStringConvertible>(b: Bag<T>, o: Bag<T>) -> Bag<T> {
    return b.minus(o)
}

func ** <T: Hashable & CustomStringConvertible>(b: Bag<T>, p: Double) -> Bag<T> {
    return b.power(p)
}
