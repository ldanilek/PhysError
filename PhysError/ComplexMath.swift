//
//  ComplexMath.swift
//  MultiMath
//
//  Created by Lee Danilek on 9/16/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

// General math file.

import Foundation

precedencegroup ExponentiationPrecedence {
    associativity: left
    higherThan: MultiplicationPrecedence
}

infix operator **: ExponentiationPrecedence
infix operator ~~: ComparisonPrecedence
infix operator !~~: ComparisonPrecedence
infix operator ≥: ComparisonPrecedence
infix operator ≤: ComparisonPrecedence
prefix operator √

// In math, the set of complex numbers is represented with a big C.
struct C: Equatable {
    // a + bi
    var a: Double = 0
    var b: Double = 0
}

extension C: Similarity {
    init(r: Double, theta: Double) {
        a = r * cos(theta)
        b = r * sin(theta)
    }

    init(_ x: Double) {
        a = x
    }
}

extension Double: Similarity {}

// Incorporate doubles in calculations
func / (c: C, r: Double) -> C {
    return C(a: c.a / r, b: c.b / r)
}

func / (r: Double, c: C) -> C {
    let denom = c.a * c.a + c.b * c.b
    return C(a: (c.a * r) / denom, b: -(r * c.b) / denom)
}

func / (c: C, i: Int) -> C {
    return C(a: c.a / Double(i), b: c.b / Double(i))
}

func * (c: C, r: Double) -> C {
    return C(a: c.a * r, b: c.b * r)
}

func * (r: Double, c: C) -> C {
    return C(a: c.a * r, b: c.b * r)
}

func + (r: Double, c: C) -> C {
    return C(a: c.a + r, b: c.b)
}

func + (c: C, r: Double) -> C {
    return C(a: c.a + r, b: c.b)
}

func - (r: Double, c: C) -> C {
    return C(a: r - c.a, b: -c.b)
}

func - (c: C, r: Double) -> C {
    return C(a: c.a - r, b: c.b)
}

// Constants
let i: C = C(a: 0, b: 1)
let zero: C = C(a: 0, b: 0)
let one: C = C(1)
let π: Double = Double.pi
let pi: Double = π
let Cpi = C(π)
let Cπ = C(π)
let e = C(Darwin.M_E)

func + (c: C, d: C) -> C {
    return C(a: c.a + d.a, b: c.b + d.b)
}

func - (c: C, d: C) -> C {
    return C(a: c.a - d.a, b: c.b - d.b)
}

prefix func - (c: C) -> C {
    return C(a: -c.a, b: -c.b)
}

func * (c: C, d: C) -> C {
    return C(a: c.a * d.a - c.b * d.b, b: c.a * d.b + c.b * d.a)
}

func / (c: C, d: C) -> C {
    let denom = d.a * d.a + d.b * d.b
    return C(a: (c.a * d.a + c.b * d.b) / denom, b: (d.a * c.b - c.a * d.b) / denom)
}

func cis(_ t: Double) -> C {
    return C(a: cos(t), b: sin(t))
}

func arg(_ c: C) -> Double {
    return atan2(c.b, c.a)
}

func abs(_ c: C) -> Double {
    return sqrt(c.a * c.a + c.b * c.b)
}

func log(_ c: C) -> C {
    return C(a: log(abs(c)), b: arg(c))
}

func log10(_ c: C) -> C {
    return log(c) / log(10.0)
}

func log(_ b: C, _ x: C) -> C {
    return log(x) / log(b)
}

func ln(_ c: C) -> C {
    return log(c)
}

// The natural log of a negative number is complex, so ln(Double) -> C
func ln(_ r: Double) -> C {
    return log(C(r))
}

func exp(_ c: C) -> C {
    return C(r: exp(c.a), theta: c.b)
}

func ** (c: C, d: C) -> C {
    if c == zero {
        return zero
    }
    return exp(d * log(c))
}

func ** (c: C, r: Double) -> C {
    return exp(r * log(c))
}

func ** (r: Double, c: C) -> C {
    return exp(c * ln(r))
}

func ** (r: Double, exp: Double) -> Double {
    return pow(r, exp)
}

func sqrt(_ c: C) -> C {
    return c ** 0.5
}

// Trig
func sin(_ c: C) -> C {
    let exponential = exp(c * i)
    return i / 2 * (1 / exponential - exponential)
}

func cos(_ c: C) -> C {
    let exponential = exp(c * i)
    return (exponential + 1 / exponential) / 2
}

func tan(_ c: C) -> C {
    return sin(c) / cos(c)
}

func asin(_ c: C) -> C {
    return -i * log(c * i + sqrt(1 - c * c))
}

func acos(_ x: C) -> C {
    let xSquared = x * x
    return π / 2 + i * log(x * i + sqrt(1 - xSquared))
}

func atan(_ x: C) -> C {
    let xi = x * i
    return i / 2 * (log(1 - xi) - log(xi + 1))
}

func sinh(_ x: C) -> C {
    return (exp(x) - exp(-x)) / 2
}

func cosh(_ x: C) -> C {
    return (exp(x) + exp(-x)) / 2
}

func tanh(_ x: C) -> C {
    return sinh(x) / cosh(x)
}

func asinh(_ x: C) -> C {
    return log(x + sqrt(x * x + 1))
}

func acosh(_ x: C) -> C {
    return log(x + sqrt(x - 1) * sqrt(x + 1))
}

func atanh(_ x: C) -> C {
    return (log(1 + x) - log(1 - x)) / 2
}

func += (c: inout C, d: C) {
    c = c + d
}

func -= (c: inout C, d: C) {
    c = c - d
}

func *= (c: inout C, d: C) {
    c = c * d
}

func /= (c: inout C, d: C) {
    c = c / d
}

func == (c: C, r: Double) -> Bool {
    return c.a == r && c.b == 0
}

func == (r: Double, c: C) -> Bool {
    return c.a == r && c.b == 0
}

func != (c: C, r: Double) -> Bool {
    return !(c == r)
}

func != (r: Double, c: C) -> Bool {
    return !(c == r)
}

func ~~ (r: Double, s: Double) -> Bool {
    guard r.isFinite && s.isFinite else { return false }
    if r == s { return true }
    if abs(r) < 0.0001 {
        return abs(s) < 0.0001
    }
    if abs(s) < 0.0001 {
        return abs(r) < 0.0001
    }
    return abs(s - r) / abs(r) < 0.01
}

func ~~ (c: C, d: C) -> Bool {
    return c.a ~~ d.a && c.b ~~ d.b
}

func ~~ (c: C, r: Double) -> Bool {
    return c.a ~~ r && c.b ~~ 0
}

func ~~ (r: Double, c: C) -> Bool {
    return c.a ~~ r && c.b ~~ 0
}

protocol Similarity {
    static func ~~ (x: Self, y: Self) -> Bool
}

func !~~ <T: Similarity>(x: T, y: T) -> Bool {
    return !(x ~~ y)
}

func ≤ <T: Comparable>(x: T, y: T) -> Bool {
    return x <= y
}

func ≥ <T: Comparable>(x: T, y: T) -> Bool {
    return x >= y
}

prefix func √ (x: Double) -> Double {
    return sqrt(x)
}

prefix func √ (c: C) -> C {
    return sqrt(c)
}
