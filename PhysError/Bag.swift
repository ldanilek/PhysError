//
//  Bag.swift
//  CollectionsFramework
//
//  Created by Lee Danilek on 10/4/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

extension Array {
    func appended(val: T)->Array<T> {
        var arr = self
        arr.append(val)
        return arr
    }
}

func ==<T: Equatable> (a: [T]?, b: [T]?) -> Bool {
    if let av = a {
        if let bv = b {
            return a! == b!
        }
    } else {
        if let bv = b {
            
        } else {
            return true
        }
    }
    return false
}
func ==<T: Equatable, S: Equatable> (a: [T: S]?, b: [T: S]?) -> Bool {
    if let av = a {
        if let bv = b {
            return a! == b!
        }
    } else {
        if let bv = b {
            
        } else {
            return true
        }
    }
    return false
}

class Archive: NSObject, NSCoding, NSCopying {
    let objcObject: AnyObject //should be a property list of Objective-C Objects
    let archiveKey = "Archive Objective-C Object"
    init(obj: AnyObject) {
        self.objcObject = obj
    }
    required init(coder aDecoder: NSCoder) {
        objcObject = aDecoder.decodeObjectForKey(self.archiveKey)!
    }
    func encodeWithCoder(aCoder: NSCoder) {
        aCoder.encodeObject(objcObject, forKey: self.archiveKey)
    }
    func copyWithZone(zone: NSZone) -> AnyObject {
        return Archive(obj: self.objcObject)
    }
}

protocol Storable {
    func encode() -> Archive
    init(archive: Archive)
}

//a bag contains objects. it is unordered. a bag keeps track of how many of each object it contains.
//important: A bag can contain a negative amount of each object
//a bag can be represented as the product of each object to the power of the object's occurance in the bag.
//for example, a bag containing two shirts and negative three socks can be represented by shirts^2 / socks^3

//internal representation of a bag will be a dictionary of [objects: occurances]
//bag is immutable by default. use mutable bag to allow changes.
class MutableBag<T: Hashable> {
    var data: [T: Int] = [:]
    init() {
        
    }
    init(_ values: [T: Int]) {
        data = values
    }
    
    func add(obj: T) {
        if let currentOccurances = data[obj] {
            data[obj]=currentOccurances+1
        } else {
            data[obj]=1
        }
    }
    func added(obj: T, multiplicity: Int) {
        if let currentOccurances = data[obj] {
            if currentOccurances == -multiplicity {
                data[obj]=nil
            } else {
                data[obj]=currentOccurances+multiplicity
            }
        } else {
            data[obj]=multiplicity
        }
    }
    func remove(obj: T) {
        if let currentOccurances = data[obj] {
            if currentOccurances==1 {
                data[obj]=nil
            } else {
                data[obj] = currentOccurances-1
            }
        } else {
            data[obj] = -1
        }
    }
}

func *=<T: Hashable> (inout b: MutableBag<T>, o: T) {
    b.add(o)
}
func /=<T: Hashable> (inout b: MutableBag<T>, o: T) {
    b.remove(o)
}

struct Bag<T: protocol<Hashable, Storable, Printable>> : Printable, Storable {
    let data: [T: Int]
    init(_ data: [T: Int]) {
        self.data = data
    }
    init() {
        self.data = [:]
    }
    let dataKey = "Bag data"
    init(archive: Archive) {
        var dictionary = Dictionary<T, Int>()
        for part in (archive.objcObject as NSArray) {
            var valStored = part[0] as Archive
            var occStored = part[1] as NSNumber
            dictionary[T(archive: valStored)] = Int(occStored)
        }
        self.data = dictionary
    }
    func encode() -> Archive {
        var arr = NSMutableArray()
        for (obj, occ) in self.data {
            var value = NSNumber(integer: occ)
            arr.addObject(NSArray(objects: obj.encode(), value))
        }
        return Archive(obj: arr)
    }
    
    func added(obj: T) -> Bag<T> {
        var changingData = data
        if let currentOccurances = data[obj] {
            changingData[obj]=currentOccurances+1
        } else {
            changingData[obj]=1
        }
        return Bag(changingData)
    }
    func added(object obj: T, multiplicity: Int) -> Bag<T> {
        var changingData = data
        if let currentOccurances = data[obj] {
            if currentOccurances == -multiplicity {
                changingData[obj]=nil
            } else {
                changingData[obj]=currentOccurances+multiplicity
            }
        } else {
            changingData[obj]=multiplicity
        }
        return Bag(changingData)
    }
    func removed(obj: T) -> Bag<T> {
        var changingData = data
        if let currentOccurances = data[obj] {
            if currentOccurances==1 {
                changingData[obj]=nil
            } else {
                changingData[obj] = currentOccurances-1
            }
        } else {
            changingData[obj] = -1
        }
        return Bag(changingData)
    }
    func mutableCopy() -> MutableBag<T> {
        return MutableBag(data)
    }
    func union(b: Bag<T>) -> Bag<T> {
        var changing = self
        for (obj, occurances) in b.data {
            changing = changing.added(object: obj, multiplicity: occurances)
        }
        return changing
    }
    func minus(b: Bag<T>) -> Bag<T> {
        var changing = self
        for (obj, occurances) in b.data {
            changing = changing.added(object: obj, multiplicity: -occurances)
        }
        return changing
    }
    func power(p: Double) -> Bag<T> {
        var changing = Bag<T>()
        for (obj, occurances) in self.data {
            changing = changing.added(object: obj, multiplicity: Int(round(Double(occurances)*p)))
        }
        return changing
    }
    var description: String {
        var numerator = ""
        var denominator = ""
            var elementsInDenominator = 0 //if >1, will need paretheses around denominator like s/(kg^2m)
        for (obj, occurances) in self.data {
            switch occurances {
            case 1:
                numerator += obj.description
            case let x where x>1:
                numerator += obj.description+makeExponent(x)
            case -1:
                elementsInDenominator++
                denominator += obj.description
            default: //occurances is a large negative number
                elementsInDenominator++
                denominator += obj.description+makeExponent(-occurances)
            }
        }
            var denominatorString = denominator
            if elementsInDenominator>1 {
                denominatorString = "("+denominator+")"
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
                    return numerator+"/\(denominatorString)"
                }
            }
    }
}

func makeExponent(x: Int) -> String {
    return "\(x)".stringByReplacingOccurrencesOfString("0", withString: "⁰", options: nil, range: nil).stringByReplacingOccurrencesOfString("1", withString: "¹", options: nil, range: nil).stringByReplacingOccurrencesOfString("2", withString: "²", options: nil, range: nil).stringByReplacingOccurrencesOfString("3", withString: "³", options: nil, range: nil).stringByReplacingOccurrencesOfString("4", withString: "⁴", options: nil, range: nil).stringByReplacingOccurrencesOfString("5", withString: "⁵", options: nil, range: nil).stringByReplacingOccurrencesOfString("6", withString: "⁶", options: nil, range: nil).stringByReplacingOccurrencesOfString("7", withString: "⁷", options: nil, range: nil).stringByReplacingOccurrencesOfString("8", withString: "⁸", options: nil, range: nil).stringByReplacingOccurrencesOfString("9", withString: "⁹", options: nil, range: nil)
}

func *=<T: Hashable> (inout b: Bag<T>, o: T) {
    b = b.added(o)
}
func /=<T: Hashable> (inout b: Bag<T>, o: T) {
    b = b.removed(o)
}
func *<T: Hashable> (b: Bag<T>, o: T) -> Bag<T> {
    return b.added(o)
}
func /<T: Hashable> (b: Bag<T>, o: T) -> Bag<T> {
    return b.removed(o)
}
func *<T: Hashable> (b: Bag<T>, o: Bag<T>) -> Bag<T> {
    return b.union(o)
}
func /<T: Hashable> (b: Bag<T>, o: Bag<T>) -> Bag<T> {
    return b.minus(o)
}
func **<T: Hashable> (b: Bag<T>, p: Double) -> Bag<T> {
    return b.power(p)
}

func ==<T: Hashable> (b: Bag<T>, o: Bag<T>) -> Bool {
    return b.data == o.data
}