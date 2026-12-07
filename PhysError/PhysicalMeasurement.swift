//
//  PhysicalMeasurement.swift
//  MultiMathFramework
//
//  Created by Lee Danilek on 10/4/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

func lorentz(_ v: FE) -> Formula {
    let insqrt = 1.m - v ** 2.m / cv ** 2.m
    let thesqrt = sqrt(insqrt)
    return 1.m / thesqrt
}

enum DifferentiationTarget: Equatable {
    case variable(Variable)
    case measurement(M)
}

// Mathematical functions given FE (formula elements) return formulae.
// Necessary to create a formula before evaluating so error propagation is accurate.
protocol FE: CustomStringConvertible {
    func computed(_ vars: [Variable: M]) -> M?
    func computedIgnoringError(_ vars: [Variable: M]) -> M?
    func computedIgnoringErrorAndUnits(_ vars: [Variable: M]) -> M?
    func values(_ vars: [Variable: M]) -> [M]
    func literalMeasurements() -> [M]
    func variables() -> [Variable]
}

// Physical measurement: represents value, uncertainty (error), and units.
// Units are represented by generic UnitTypes, so all measurements are stored in base SI units.
struct M: FE, Equatable, Similarity, CustomStringConvertible, Codable {
    let v: Double
    let e: Double
    let u: Units

    init(v: Double = 0, e: Double = 0, units: Units = unitless) {
        self.v = v
        self.e = e
        self.u = units
    }

    func computed(_ vars: [Variable: M] = [:]) -> M? {
        return self
    }

    func computedIgnoringError(_ vars: [Variable: M] = [:]) -> M? {
        return self
    }

    func computedIgnoringErrorAndUnits(_ vars: [Variable: M] = [:]) -> M? {
        return self
    }

    func values(_ vars: [Variable: M] = [:]) -> [M] {
        return [self]
    }

    func literalMeasurements() -> [M] {
        return [self]
    }

    var description: String {
        return self.convertTo().description
    }

    func variables() -> [Variable] {
        return []
    }
}

// Output from M for printing: converted from base units into display units and rounded
// so uncertainty has 1 or 2 significant figures and value is rounded to the same decimal place.
struct MOut: Similarity, Equatable, CustomStringConvertible {
    let v: Double
    let e: Double
    let u: SpecificUnits
    let integers: Bool

    init(_ vIn: Double, e eIn: Double, u: SpecificUnits, rounding: Bool = true) {
        self.u = u
        var v = vIn
        var e = eIn
        if e.isFinite && v.isFinite && e > 0 && rounding {
            var orderOfMagnitude: Int = 0
            while e >= 20.0 {
                e /= 10.0
                v /= 10.0
                orderOfMagnitude += 1
            }
            while e < 2.0 {
                e *= 10.0
                v *= 10.0
                orderOfMagnitude -= 1
            }
            e = round(e)
            v = round(v)
            let scale = pow(10.0, Double(orderOfMagnitude))
            e *= scale
            v *= scale

            integers = orderOfMagnitude >= 0
        } else {
            integers = false
        }

        self.v = v
        self.e = e
    }

    var description: String {
        var units = u.description
        if !units.isEmpty {
            units = " " + units
        }
        let maxSafeInt = Double(Int.max / 2)
        let minSafeInt = Double(Int.min / 2)
        if integers && v.isFinite && e.isFinite && v <= maxSafeInt && v >= minSafeInt && e <= maxSafeInt && e >= minSafeInt {
            return "\(Int(round(v)))±\(Int(round(e)))" + units
        }
        return "\(v)±\(e)" + units
    }
}

func ~~ (m: M, n: M) -> Bool {
    return m.v ~~ n.v && m.e ~~ n.e && m.u == n.u
}

func ~~ (m: MOut, n: MOut) -> Bool {
    return m.v ~~ n.v && m.e ~~ n.e && m.u == n.u
}

extension Double {
    var m: M {
        return M(self)
    }
}

extension Int {
    var m: M {
        return M(Double(self))
    }
}

// Variables are strings with extra functionality so they can be used as Formula Expressions.
struct Variable: FE, CustomStringConvertible, Hashable {
    let str: String

    func computed(_ vars: [Variable: M]) -> M? {
        return vars[self]
    }

    func computedIgnoringError(_ vars: [Variable: M]) -> M? {
        return computed(vars)
    }

    func computedIgnoringErrorAndUnits(_ vars: [Variable: M]) -> M? {
        return computed(vars)
    }

    func values(_ vars: [Variable: M]) -> [M] {
        return [computed(vars) ?? M()]
    }

    func literalMeasurements() -> [M] {
        return []
    }

    var description: String {
        return str
    }

    func variables() -> [Variable] {
        return [self]
    }
}

enum Operation {
    case Identity
    case Multiply, Divide, Add, Subtract, Power
    case Negate, Reciprocal, Ln, Exp, Sqrt
    case Cos, Sin, Tan
}

struct Formula: FE, CustomStringConvertible {
    let op: Operation
    let v1: FE
    let v2: FE?

    init(_ op: Operation, _ v1: FE, _ v2: FE? = nil) {
        self.op = op
        self.v1 = v1
        self.v2 = v2
    }

    var isZero: Bool {
        if op == .Identity, let m = v1 as? M, m.v == 0 && m.e == 0 {
            return true
        }
        return false
    }

    func values(_ vars: [Variable: M] = [:]) -> [M] {
        if let n = v2 {
            return combineValues(v1, n, inputVars: vars)
        } else {
            return v1.values(vars)
        }
    }

    func literalMeasurements() -> [M] {
        if let n = v2 {
            var list = v1.literalMeasurements()
            for item in n.literalMeasurements() {
                if !list.contains(item) {
                    list.append(item)
                }
            }
            return list
        } else {
            return v1.literalMeasurements()
        }
    }

    // Evaluates value ignoring error and units (used for partial derivatives).
    func computedIgnoringErrorAndUnits(_ vars: [Variable: M] = [:]) -> M? {
        guard let m = v1.computedIgnoringErrorAndUnits(vars) else {
            return nil
        }
        let n = v2?.computedIgnoringErrorAndUnits(vars)
        if (n == nil) != (v2 == nil) {
            return nil
        }
        switch op {
        case .Identity:
            return m
        case .Multiply:
            guard let n = n else { return nil }
            return M(v: m.v * n.v)
        case .Divide:
            guard let n = n else { return nil }
            return M(v: m.v / n.v)
        case .Add:
            guard let n = n else { return nil }
            return M(v: m.v + n.v)
        case .Subtract:
            guard let n = n else { return nil }
            return M(v: m.v - n.v)
        case .Negate:
            return M(v: -m.v)
        case .Power:
            guard let n = n else { return nil }
            return M(v: m.v ** n.v)
        case .Ln:
            return M(v: log(m.v))
        case .Reciprocal:
            return M(v: 1.0 / m.v)
        case .Cos:
            return M(v: cos(m.v))
        case .Sin:
            return M(v: sin(m.v))
        case .Tan:
            return M(v: tan(m.v))
        case .Exp:
            return M(v: exp(m.v))
        case .Sqrt:
            return M(v: sqrt(m.v))
        }
    }

    // Evaluates value and units, ignoring error propagation.
    func computedIgnoringError(_ vars: [Variable: M] = [:]) -> M? {
        guard let val = computedIgnoringErrorAndUnits(vars),
              let m = v1.computedIgnoringError(vars) else {
            return nil
        }
        let n = v2?.computedIgnoringError(vars)
        if (n == nil) != (v2 == nil) {
            return nil
        }
        switch op {
        case .Identity:
            return m
        case .Multiply:
            guard let n = n else { return nil }
            return val.withUnits(m.u * n.u)
        case .Divide:
            guard let n = n else { return nil }
            return val.withUnits(m.u / n.u)
        case .Add:
            guard let n = n, m.u == n.u else { return nil }
            return val.withUnits(m.u)
        case .Subtract:
            guard let n = n, m.u == n.u else { return nil }
            return val.withUnits(m.u)
        case .Negate:
            return val.withUnits(m.u)
        case .Power:
            guard let n = n, n.u == unitless else { return nil }
            guard let poweredUnits = m.u.checkedPower(n.v) else { return nil }
            return val.withUnits(poweredUnits)
        case .Ln:
            guard m.u == unitless else { return nil }
            return val
        case .Reciprocal:
            return val.withUnits(unitless / m.u)
        case .Cos, .Sin, .Tan, .Exp:
            guard m.u == unitless else { return nil }
            return val
        case .Sqrt:
            return val.withUnits(m.u ** 0.5)
        }
    }

    func computed(_ vars: [Variable: M] = [:]) -> M? {
        guard let val = computedIgnoringError(vars) else {
            return nil
        }
        var sumSquares: Double = 0.0

        for variable in self.variables() {
            guard let m = vars[variable] else { return nil }
            guard m.e != 0 else { continue }
            guard let partialAtVal = partial(wrt: .variable(variable), vars: vars).computedIgnoringErrorAndUnits(vars) else {
                return nil
            }
            sumSquares += partialAtVal.v * partialAtVal.v * m.e * m.e
        }

        for m in self.literalMeasurements() {
            guard m.e != 0 else { continue }
            guard let partialAtVal = partial(wrt: .measurement(m), vars: vars).computedIgnoringErrorAndUnits(vars) else {
                return nil
            }
            sumSquares += partialAtVal.v * partialAtVal.v * m.e * m.e
        }

        return M(v: val.v, e: sqrt(sumSquares), units: val.u)
    }

    func partial(wrt m: M, vars: [Variable: M]) -> Formula {
        return partial(wrt: .measurement(m), vars: vars)
    }

    func partial(wrt target: DifferentiationTarget, vars: [Variable: M]) -> Formula {
        let partialm = subPartial(v1, target, vars: vars)
        let partialn: Formula? = v2.map { subPartial($0, target, vars: vars) }
        let m = v1
        switch op {
        case .Identity:
            return partialm
        case .Add:
            guard let partialn = partialn else { return partialm }
            if partialm.isZero { return partialn }
            if partialn.isZero { return partialm }
            return partialm + partialn
        case .Subtract:
            guard let partialn = partialn else { return partialm }
            if partialn.isZero { return partialm }
            if partialm.isZero { return -partialn }
            return partialm - partialn
        case .Multiply:
            guard let n = v2, let partialn = partialn else { return Formula(.Identity, M(0)) }
            if partialm.isZero && partialn.isZero { return Formula(.Identity, M(0)) }
            if partialm.isZero { return partialn * m }
            if partialn.isZero { return partialm * n }
            return (partialm * n) + (partialn * m)
        case .Divide:
            guard let n = v2, let partialn = partialn else { return Formula(.Identity, M(0)) }
            if partialm.isZero && partialn.isZero { return Formula(.Identity, M(0)) }
            if partialn.isZero { return partialm / n }
            if partialm.isZero { return -(m * partialn) / (n * n) }
            return ((n * partialm) - (m * partialn)) / (n * n)
        case .Power:
            // d/dx(m^n) = m^n * n' * ln(m) + m^(n - 1) * n * m'
            guard let n = v2, let partialn = partialn else { return Formula(.Identity, M(0)) }
            if partialm.isZero && partialn.isZero { return Formula(.Identity, M(0)) }
            if partialn.isZero { return m ** (n - 1.0.m) * n * partialm }
            if partialm.isZero { return m ** n * partialn * log(m) }
            return m ** n * partialn * log(m) + m ** (n - 1.0.m) * n * partialm
        case .Ln:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm / m
        case .Reciprocal:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return -partialm / (m * m)
        case .Negate:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return -partialm
        case .Sin:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm * cos(m)
        case .Cos:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm * -sin(m)
        case .Tan:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm / cos(m) / cos(m)
        case .Exp:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm * exp(m)
        case .Sqrt:
            if partialm.isZero { return Formula(.Identity, M(0)) }
            return partialm / (2.m * sqrt(m))
        }
    }

    var description: String {
        let m = v1.description
        let n = v2?.description ?? ""
        switch op {
        case .Identity:
            return m
        case .Add:
            return "(\(m))+(\(n))"
        case .Subtract:
            return "(\(m))-(\(n))"
        case .Divide:
            return "(\(m))/(\(n))"
        case .Multiply:
            return "(\(m))*(\(n))"
        case .Power:
            return "(\(m))^(\(n))"
        case .Reciprocal:
            return "1/(\(m))"
        case .Ln:
            return "ln(\(m))"
        case .Negate:
            return "-(\(m))"
        case .Sin:
            return "sin(\(m))"
        case .Cos:
            return "cos(\(m))"
        case .Tan:
            return "tan(\(m))"
        case .Sqrt:
            return "sqrt(\(m))"
        case .Exp:
            return "exp(\(m))"
        }
    }

    func convertTo(_ units: Conversion = [:], vars: [Variable: M] = [:], rounding: Bool = true) -> MOut? {
        return self.computed(vars)?.convertTo(units, rounding: rounding)
    }

    func variables() -> [Variable] {
        return v2 == nil ? v1.variables() : combineVariables(v1, v2!)
    }
}

func combineVariables(_ m: FE, _ n: FE) -> [Variable] {
    var list = m.variables()
    for nPossible in n.variables() {
        if !list.contains(nPossible) {
            list.append(nPossible)
        }
    }
    return list
}

func subPartial(_ fe: FE, _ target: DifferentiationTarget, vars: [Variable: M]) -> Formula {
    if let f = fe as? Formula {
        return f.partial(wrt: target, vars: vars)
    }
    switch target {
    case .variable(let targetVar):
        if let v = fe as? Variable {
            return v == targetVar ? Formula(.Identity, M(1)) : Formula(.Identity, M(0))
        }
        return Formula(.Identity, M(0))
    case .measurement(let targetM):
        if let f = fe as? M {
            return f == targetM ? Formula(.Identity, M(1)) : Formula(.Identity, M(0))
        }
        return Formula(.Identity, M(0))
    }
}

func combineValues(_ m: FE, _ n: FE, inputVars: [Variable: M]) -> [M] {
    var vars: [M] = m.values(inputVars)
    for nvar in n.values(inputVars) {
        if !vars.contains(nvar) {
            vars.append(nvar)
        }
    }
    return vars
}

func + (m: FE, n: FE) -> Formula {
    return Formula(.Add, m, n)
}

func - (m: FE, n: FE) -> Formula {
    return Formula(.Subtract, m, n)
}

prefix func - (m: FE) -> Formula {
    return Formula(.Negate, m, nil)
}

func * (m: FE, n: FE) -> Formula {
    return Formula(.Multiply, m, n)
}

func / (m: FE, n: FE) -> Formula {
    return Formula(.Divide, m, n)
}

func ** (m: FE, n: FE) -> Formula {
    return Formula(.Power, m, n)
}

func log(_ m: FE) -> Formula {
    return Formula(.Ln, m)
}

func cos(_ m: FE) -> Formula {
    return Formula(.Cos, m)
}

func sin(_ m: FE) -> Formula {
    return Formula(.Sin, m)
}

func tan(_ m: FE) -> Formula {
    return Formula(.Tan, m)
}

func exp(_ m: FE) -> Formula {
    return Formula(.Exp, m)
}

func sqrt(_ m: FE) -> Formula {
    return Formula(.Sqrt, m)
}

infix operator ±: AdditionPrecedence

func ± (x: Double, y: Double) -> M {
    return M(v: x, e: y)
}

func ± (x: Int, y: Double) -> M {
    return M(v: Double(x), e: y)
}

func ± (x: Int, y: Int) -> M {
    return M(v: Double(x), e: Double(y))
}

typealias MList = [M]

// Calculates mean and RMS uncertainty
func mean(_ ms: MList) -> M {
    guard !ms.isEmpty else { return M() }
    var totalSum: Double = 0
    var squaredErrorSum: Double = 0
    var count: Double = 0
    for m in ms {
        totalSum += m.v
        squaredErrorSum += m.e * m.e
        count += 1
    }
    return M(v: totalSum / count, e: sqrt(squaredErrorSum / count), units: ms.last?.u ?? unitless)
}

func listCompute(_ operation: ([M]) -> FE, columns: MList...) -> MList {
    guard let lastCol = columns.last else { return [] }
    var output: [M] = []
    for index in 0..<lastCol.count {
        var inputs: [M] = []
        for column in columns {
            guard index < column.count else { continue }
            inputs.append(column[index])
        }
        if let result = operation(inputs).computed([:]) {
            output.append(result)
        }
    }
    return output
}

struct PhysicalValue: Equatable, Codable {
    let name: String
    let formula: String?
    let values: [M]?
    let finalUnits: Conversion?
}

protocol FormulaCalculator {
    func allFormulae(except formulae: [PhysicalValue]) -> [String: Formula]
    func valuesForVariable(_ variable: Variable) -> [M]?
    func accumulateUnits() -> Conversion
}

class Calculator: FormulaCalculator {
    let physicalValues: [PhysicalValue]

    init(_ vals: [PhysicalValue]) {
        physicalValues = vals
    }

    func accumulateUnits() -> Conversion {
        var conversion = Conversion()
        for val in physicalValues {
            if let uns = val.finalUnits {
                conversion += uns
            }
        }
        return conversion
    }

    func allFormulae(except exempted: [PhysicalValue]) -> [String: Formula] {
        var dictOfFormulaStrings = [(PhysicalValue, String, String)]()
        for val in physicalValues {
            if !exempted.contains(val) {
                if let form = val.formula {
                    dictOfFormulaStrings.append((val, val.name, form))
                }
            }
        }
        var formulae = [String: Formula]()
        for (val, varName, form) in dictOfFormulaStrings {
            formulae[varName] = form.formula(self.allFormulae(except: exempted.appended(val)))
        }
        return formulae
    }

    func valuesForVariable(_ variable: Variable) -> [M]? {
        for value in physicalValues {
            if value.name == variable.str {
                return value.values
            }
        }
        return nil
    }

    func calculate(atIndex index: Int) -> [M]? {
        guard physicalValues.indices.contains(index) else { return nil }
        return physicalValues[index].outputs(self)
    }

    func outputs(atIndex index: Int) -> [MOut]? {
        guard physicalValues.indices.contains(index) else { return nil }
        return self.calculate(atIndex: index)?.map { calculated in
            calculated.convertTo(self.physicalValues[index].finalUnits ?? self.accumulateUnits())
        }
    }
}

extension PhysicalValue {
    func outputs(_ calc: FormulaCalculator?) -> [M]? {
        if let knownValues = values {
            return knownValues
        } else if let formulaString = self.formula, !formulaString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let subs = calc?.allFormulae(except: [self]) ?? [:]
            let myFormula = formulaString.formula(subs)

            var valuesForEachVariable = [Variable: [M]]()
            var numberOfOutputs = 1
            for variable in myFormula.variables() {
                guard let vals = calc?.valuesForVariable(variable), !vals.isEmpty else {
                    return nil
                }
                valuesForEachVariable[variable] = vals
                numberOfOutputs = max(numberOfOutputs, vals.count)
            }

            var outputs = [M]()
            for outputIndex in 0..<numberOfOutputs {
                var indexedValuesForEachVariable = [Variable: M]()
                for (variable, vals) in valuesForEachVariable {
                    if vals.count <= outputIndex {
                        indexedValuesForEachVariable[variable] = vals.first
                    } else {
                        indexedValuesForEachVariable[variable] = vals[outputIndex]
                    }
                }
                guard let output = myFormula.computed(indexedValuesForEachVariable) else {
                    return nil
                }
                outputs.append(output)
            }
            return outputs
        }
        return nil
    }

    func average(_ calc: FormulaCalculator? = nil) -> M? {
        if let myValues = values, !myValues.isEmpty {
            return mean(myValues)
        } else if let myCalculatedValues = self.outputs(calc), !myCalculatedValues.isEmpty {
            return mean(myCalculatedValues)
        }
        return nil
    }

    func summary(calc: FormulaCalculator? = nil) -> String {
        let avg = self.average(calc)
        let toDisplay = avg?.convertTo(finalUnits ?? calc?.accumulateUnits())
        if let val = toDisplay {
            return "\(self.name): \(val)"
        }
        return self.name
    }
}
