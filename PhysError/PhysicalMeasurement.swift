//
//  PhysicalMeasurement.swift
//  MultiMathFramework
//
//  Created by Lee Danilek on 10/4/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

func lorentz(v: FE) -> Formula {
    var insqrt = 1.m - v**2.m/cv**2.m
    var thesqrt = sqrt(insqrt)
    return 1.m / thesqrt
}

//mathematical functions given FE (formula elements) return formulae
//necessary to create a formula for a calculation before evaluating to make sure all error propogation is accurate.
protocol FE : Printable {
    func computed(vars: [Variable: M]) -> M?
    func computedIgnoringError(vars: [Variable: M]) -> M?
    func computedIgnoringErrorAndUnits(vars: [Variable: M]) -> M?
    func values(vars: [Variable: M]) -> [M]
    func variables() -> [Variable]
}

//physical measurement. represents value, error, and units
//units are represented by generic UnitTypes, so for instance all measurements are automatically converted to the default unit for each type.
struct M : FE, Equatable, Similarity, Printable, Storable {
    let v: Double
    let e: Double
    let u: Units
    
    init(archive: Archive) {
        var nsdict = (archive.objcObject as NSDictionary)
        self.v = Double(nsdict["v"] as NSNumber)
        self.e = Double(nsdict["e"] as NSNumber)
        self.u = Units(archive: (nsdict["u"]! as Archive))
    }
    
    func encode() -> Archive {
        var nsdict = NSMutableDictionary()
        nsdict["v"] = NSNumber(double: self.v)
        nsdict["e"] = NSNumber(double: self.e)
        nsdict["u"] = self.u.encode()
        return Archive(obj: nsdict)
    }
    
    //no need to convert, units are all OK.
    //must be different to tell inits apart when last parameters are left out
    //it actually doesn't matter whether you use the v or not, if units are not given it is unitless no matter which init you use.
    init(v: Double = 0, e: Double = 0, units: Units = unitless) {
        self.v = v
        self.e = e
        self.u = units
    }
    
    func computed(vars: [Variable : M]) -> M? {
        return self
    }
    func computedIgnoringError(vars: [Variable : M]) -> M? {
        return self
    }
    func computedIgnoringErrorAndUnits(vars: [Variable : M]) -> M? {
        return self
    }
    func values(vars: [Variable : M]) -> [M] {
        return [self]
    }
    
    var description: String {
        return self.convertTo().description
    }
    func variables() -> [Variable] {
        return []
    }
}

//output from M for printing. converted from base units into real units.
//also rounded to the correct amount (so the uncertainty has 1 or 2 sig figs and value is rounded to the same decimal place)
//rounding happens on init.
struct MOut : Similarity, Equatable, Printable {
    let v: Double
    let e: Double
    let u: SpecificUnits
    let integers: Bool
    
    init(var _ v: Double, var e: Double, u: SpecificUnits, rounding: Bool = true) {
        self.u = u
        if e>0 && rounding {
            var orderOfMagnitude: Int = 0
            while e ≥ 20.0 {
                e /= 10.0
                v /= 10.0
                orderOfMagnitude++
            }
            while e ≤ 2.0 {
                e *= 10.0
                v *= 10.0
                orderOfMagnitude--
            }
            e = round(e)
            v = round(v)
            e *= pow(10, Double(orderOfMagnitude))
            v *= pow(10, Double(orderOfMagnitude))
            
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
                units = " "+units
            }
        if integers && (v <= Double(Int.max) && v >= Double(Int.min)) && (e <= Double(Int.max) && e >= Double(Int.min)) {
            return "\(Int(v))±\(Int(e))"+units
            }
        return "\(v)±\(e)"+units
    }
}

func ~~ (m: M, n: M) -> Bool {
    return m.v~~n.v && m.e~~n.e && m.u==n.u
}
func == (m: M, n: M) -> Bool {
    return m.v==n.v && m.e==n.e && m.u==n.u
}
func ~~ (m: MOut, n: MOut) -> Bool {
    return m.v~~n.v && m.e~~n.e && m.u==n.u
}
func == (m: MOut, n: MOut) -> Bool {
    return m.v==n.v && m.e==n.e && m.u==n.u
}

//I want calculations to work well with doubles, but I don't want to override basic operations with just doubles. therefore double can't be part of protocol FE.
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

//variables are basically strings with extra functionality so they can be used as Formula Expressions
struct Variable : FE, Printable, Hashable {
    let str: String
    
    var hashValue: Int {
        return str.hashValue
    }
    
    func computed(vars: [Variable : M]) -> M? {
        if let val = vars[self] {
            return val
        }
        return nil
    }
    
    func computedIgnoringError(vars: [Variable : M]) -> M? {
        return computed(vars)
    }
    
    func computedIgnoringErrorAndUnits(vars: [Variable : M]) -> M? {
        return computed(vars)
    }
    
    func values(vars: [Variable : M]) -> [M] {
        return [computed(vars) ?? M()]
    }
    
    var description: String {
        return str
    }
    func variables() -> [Variable] {
        return [self]
    }
}

func == (v1: Variable, v2: Variable) -> Bool {
    return v1.str==v2.str
}

enum Operation {
    case Identity
    case Multiply, Divide, Add, Subtract, Power
    case Negate, Reciprocal, Ln, Exp, Sqrt
    case Cos, Sin, Tan
}

//prints in default units if none provided.
struct Formula : FE, Printable {
    let op: Operation
    let v1: FE
    let v2: FE?
    
    init(_ op: Operation, _ v1: FE, _ v2: FE? = nil) {
        self.op=op
        self.v1=v1
        self.v2=v2
    }
    
    func values(_ vars: [Variable : M]=[:]) -> [M] {
        if let n = v2 {
            return combineVariables(v1, n, vars)
        } else {
            return v1.values(vars)
        }
    }
    
    //If error is not needed, like when calculating the partial derivative, use this function instead
    func computedIgnoringErrorAndUnits(_ vars: [Variable: M]=[:]) -> M? {
        var val = M()
        var m: M! = v1.computedIgnoringErrorAndUnits(vars)
        var n: M! = v2?.computedIgnoringErrorAndUnits(vars)
        if m==nil || ((n==nil) != (v2==nil)) {
            return nil
        }
        //since the error of val will be ignored, since it's wrong, don't bother calculating it here.
        switch op {
        case .Identity:
            val = m
        case .Multiply:
            val = M(v:m.v*n.v)
        case .Divide:
            val = M(v:m.v/n.v)
        case .Add:
            val = M(v: m.v+n.v)
        case .Subtract:
            val = M(v: m.v-n.v)
        case .Negate:
            val = M(v: -m.v)
        case .Power:
            val = M(v: m.v**n.v)
        case .Ln:
            val = M(v: log(m.v))
        case .Reciprocal:
            val = M(v: 1/m.v)
        case .Cos:
            val = M(v: cos(m.v))
        case .Sin:
            val = M(v: sin(m.v))
        case .Tan:
            val = M(v: tan(m.v))
        case .Exp:
            val = M(v: exp(m.v))
        case .Sqrt:
            val = M(v: sqrt(m.v))
        }
        return val
    }
    
    //If error is not needed, like when calculating the partial derivative, use this function instead
    func computedIgnoringError(_ vars: [Variable: M]=[:]) -> M? {
        var val: M! = computedIgnoringErrorAndUnits(vars)
        var m: M! = v1.computedIgnoringError(vars)
        var n: M! = v2?.computedIgnoringError(vars)
        if val==nil || m==nil || ((n==nil) != (v2==nil)) {
            return nil
        }
        //since the error of val will be ignored, since it's wrong, don't bother calculating it here.
        switch op {
        case .Identity:
            return m
        case .Multiply:
            //propogate error: sqrt((partial h / partial m * m.e)^2 + (partial h / partial n * n.e)^2), partial h/partial m = n and partial h/partial n = m
            return val.withUnits(m.u*n.u)
        case .Divide:
            //partial h/partial m = 1/n; partial h / partial n = m/n^2
            return val.withUnits(m.u/n.u)
        case .Add:
            //assert(m.u == n.u, "Cannot add values with different units")
            if m.u != n.u {
                return nil
            }
            //the hard part will be calculating the error.
            //h = m + n
            //by propogation of error, sqrt((partial h / partial m * m uncertainty)^2 + (partial h / partial n * n uncertainty)^2) = sqrt(m uncertainty ^2 + n uncertainty^2)
            return val.withUnits(m.u)
        case .Subtract:
            if m.u != n.u {
                return nil
            }
            //assert(m.u == n.u, "Cannot subtract values with different units")
            return val.withUnits(m.u)
        case .Negate:
            return val.withUnits(m.u)
        case .Power:
            //partial h / partial m = n * m^(n-1)
            //partial h / partial n = ln(m) * m^n
            if n.u != unitless {
                return nil
            }
            //assert(n.u == unitless, "Cannot raise to a power with units (I think)")
            return val.withUnits(m.u**n.v)
        case .Ln:
            if n.u != unitless {
                return nil
            }
            //assert(m.u == unitless, "Cannot take the natural log of units")
            return val
        case .Reciprocal:
            return val.withUnits(unitless / m.u)
        case .Cos:
            if m.u != unitless {
                return nil
            }
            //assert(m.u == unitless, "Cannot do cosine of units")
            return val
        case .Sin:
            if m.u != unitless {
                return nil
            }
            //assert(m.u == unitless, "Cannot do sine of units")
            return val
        case .Tan:
            if m.u != unitless {
                return nil
            }
            //assert(m.u == unitless, "Cannot do tangent of units")
            return val
        case .Exp:
            if m.u != unitless {
                return nil
            }
            //assert(m.u==unitless, "exp(units) doesn't make sense!")
            return val
        case .Sqrt:
            return val.withUnits(m.u ** 0.5)
        }
    }
    
    
    func computed(_ vars: [Variable: M]=[:]) -> M? {
        //go through, getting the right value and units. then go back and recalculate error
        var val: M! = computedIgnoringError(vars)
        if val == nil {
            return nil
        }
        //now calculate error with sqrt of sum of squares of (partial * error)
        var sumSquares: Double = 0.0
        for m in self.values(vars) {
            var partialAtVal: M! = partial(wrt:m, vars: vars).computedIgnoringErrorAndUnits(vars) //error of this will be ignored. units too, which is good because for some reason the units get messed up.
            if partialAtVal == nil {
                return nil
            }
            sumSquares += partialAtVal.v*partialAtVal.v * m.e*m.e
        }
        return M(v: val.v, e: sqrt(sumSquares), units: val.u)
    }
    
    //error of partial doesn't matter, only the values of each variable are used
    //partial with respect to m, which is a value in allVars
    func partial(#wrt: M, vars: [Variable: M]) -> Formula {
        var partialm = subPartial(v1, wrt, vars)
        var partialn: Formula! = nil
        var m = v1
        var n: FE! = v2
        if let anN = v2 {
            partialn = subPartial(anN, wrt, vars)
        }
        switch op {
        case .Identity:
            return partialm
        case .Add:
            return partialm + partialn
        case .Subtract:
            return partialm - partialn
        case .Multiply:
            return (partialm * n) + (partialn * m)
        case .Divide:
            return ((n * partialm) - (m * partialn)) / (n * n)
        case .Power:
            //from http://mathforum.org/library/drmath/view/53679.html
            //d/dx( f(x)^g(x) ) = f(x)^g(x) * d/dx( g(x) ) * ln( f(x) ) + f(x)^( g(x)-1 ) * g(x) * d/dx( f(x) )
            //simplify using my variables
            //d/dx( f(x)^g(x) ) = n^m * partialn * ln( m ) + m^( n-1 ) * n * partialm
            //ok. this works, but can cause overflow for some units.
            return n**m * partialn * log(m) + m**(n-1.0.m) * n * partialm
        case .Ln:
            return partialm / m
        case .Reciprocal:
            //like division where m is 1, partialm is 0, n is m, and partialn is partialm
            return -partialm / (m*m)
        case .Negate:
            return -partialm
        case .Sin:
            return partialm * cos(m)
        case .Cos:
            return partialm * -sin(m)
        case .Tan:
            return partialm / cos(m) / cos(m)
        case .Exp:
            return partialm * exp(m)
        case .Sqrt:
            return partialm / (2.m * sqrt(m))
        }
    }
    
    var description: String {
        var m = v1.description
        var n: String! = v2?.description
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
    func convertTo(units: Conversion = [:], vars: [Variable: M] = [:], rounding: Bool = true) -> MOut {
        return self.computed(vars)!.convertTo(units, rounding: rounding)
    }
    func variables() -> [Variable] {
        return v2==nil ? v1.variables() : combineVariables(v1, v2!)
    }
}

func combineVariables(m: FE, n: FE) -> [Variable] {
    var list = m.variables()
    for nPossible in n.variables() {
        if !contains(list, nPossible) {
            list.append(nPossible)
        }
    }
    return list
}

func subPartial(fe: FE, m: M, vars: [Variable: M]) -> Formula {
    if let f = (fe as? Formula) {
        return f.partial(wrt:m, vars: vars)
    }
    if let v = (fe as? Variable) {
        if let val = vars[v] {
            return val == m ? Formula(.Identity, M(1)) : Formula(.Identity, M(0))
        }
        return Formula(.Identity, M(0))
    }
    //fe must be an M.
    var f = fe as M
    if f == m {
        return Formula(.Identity, M(1))
    }
    return Formula(.Identity, M(0))
}

func combineVariables(m: FE, n: FE, inputVars: [Variable : M]) -> [M] {
    var vars: [M] = m.values(inputVars)
    for nvar in n.values(inputVars) {
        if !contains(vars, nvar) {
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
func log(m: FE) -> Formula {
    return Formula(.Ln, m)
}
func cos(m: FE) -> Formula {
    return Formula(.Cos, m)
}
func sin(m: FE) -> Formula {
    return Formula(.Sin, m)
}
func tan(m: FE) -> Formula {
    return Formula(.Tan, m)
}
func exp(m: FE) -> Formula {
    return Formula(.Exp, m)
}
func sqrt(m: FE) -> Formula {
    return Formula(.Sqrt, m)
}

//create an M on the fly
infix operator ± {associativity left precedence 140}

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

//calculates RMSE
func mean(ms: MList) -> M {
    //list must not be empty
    var totalSum: Double = 0
    var squaredErrorSum: Double = 0
    var count: Double = 0
    for m in ms {
        totalSum += m.v
        squaredErrorSum += m.e*m.e
        count++
    }
    return M(v: totalSum/count, e: sqrt(squaredErrorSum/count), units: ms.last?.u ?? unitless)
}

//I want to be able to make a new list by combining lists. for example, if I have a list of voltages and currents, I want to be able to make a list of resistances by doing V/I
//operation must take the same size list as the count of columns
func listCompute(operation: [M]->FE, columns: MList...) -> MList {
    var output: [M] = []
    for index in 0..<columns.last!.count {
        var inputs: [M] = []
        for column in columns {
            inputs.append(column[index])
        }
        output.append(operation(inputs).computed([:])!)
    }
    return output
}

struct PhysicalValue: Equatable {
    let name: String
    let formula: String?
    let values: [M]?
    let finalUnits: Conversion?
}

func == (a: PhysicalValue, b: PhysicalValue) -> Bool {
    return a.name==b.name && a.formula==b.formula && a.values==b.values && a.finalUnits==b.finalUnits
}
func != (a: PhysicalValue, b: PhysicalValue) -> Bool {
    return !(a==b)
}

extension PhysicalValue : Storable {
    init(archive: Archive) {
        var dict: NSDictionary = archive.objcObject as NSDictionary
        self.name = String(dict["name"]! as NSString)
        self.formula = dict["formula"]==nil ? nil: String(dict["formula"] as NSString)
        var opdictValues: NSArray? = dict["values"] as? NSArray
        if let dictValues = opdictValues {
            var vals = [M]()
            for val in dictValues {
                var m = M(archive: (val as Archive))
                vals.append(m)
            }
            self.values = vals
        }
        var opFinalUnits: NSArray? = dict["final units"] as? NSArray
        if let finalUnitArray = opFinalUnits {
            var uns = [UnitType: Unit]()
            for unitValue in finalUnitArray {
                var key = UnitType(archive: (unitValue as NSArray)[0] as Archive)
                var val = Unit(archive: (unitValue as NSArray)[1] as Archive)
                uns[key] = val
            }
            self.finalUnits = uns
        }
    }
    
    func encode() -> Archive {
        var nsdict = NSMutableDictionary()
        nsdict["name"]=NSString(string: name)
        if let form = formula {
            nsdict["formula"] = NSString(string: form)
        }
        if let vals = values {
            var nsarray = NSMutableArray()
            for val in vals {
                nsarray.addObject(val.encode())
            }
            nsdict["values"] = nsarray
        }
        if let myunits = finalUnits {
            var nsarray = NSMutableArray()
            for (untype, un) in myunits {
                nsarray.addObject(NSArray(objects: untype.encode(), un.encode()))
            }
            nsdict["final units"] = nsarray
        }
        return Archive(obj: nsdict)
    }
}

protocol FormulaCalculator {
    func allFormulae(except formulae: [PhysicalValue]) -> [String: Formula]
    func valuesForVariable(variable: Variable) -> [M]?
    func accumulateUnits() -> Conversion
}

//TODO: Test calculations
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
    
    func allFormulae(except exempted: [PhysicalValue]) -> [String : Formula] {
        var dictOfFormulaStrings = [(PhysicalValue, String, String)]()
        for val in physicalValues {
            if !contains(exempted, val) {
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
    
    func valuesForVariable(variable: Variable) -> [M]? {
        for value in physicalValues {
            if value.name == variable.str {
                return value.values
            }
        }
        return nil
    }
    
    func calculate(atIndex index: Int) -> [M]? {
        return physicalValues[index].outputs(self)
    }
    func outputs(atIndex index: Int) -> [MOut]? {
        return self.calculate(atIndex: index)?.map({ (calculated: M) -> MOut in
            return calculated.convertTo(self.physicalValues[index].finalUnits ?? self.accumulateUnits())
        })
    }
}

//automatic evaluation of physicalvalue
extension PhysicalValue: Equatable {
    
    func outputs(calc: FormulaCalculator?) -> [M]? {
        if let knownValues = values {
            return knownValues
        } else if let myFormula = self.formula?.formula(calc!.allFormulae(except: [self])) {
            
            //get values for all variables
            var valuesForEachVariable = [Variable: [M]]()
            var numberOfOutputs = 1
            for variable in myFormula.variables() {
                var values = calc?.valuesForVariable(variable)
                if values == nil {
                    println("variable \(variable.str) has no known value")
                    return nil
                }
                valuesForEachVariable[variable] = values
                numberOfOutputs = max(numberOfOutputs, values!.count)
            }
            
            var outputs = [M]()
            for outputIndex in 0..<numberOfOutputs {
                var indexedValuesForEachVariable = [Variable: M]()
                for (variable, vals) in valuesForEachVariable {
                    if vals.count<=outputIndex {
                        indexedValuesForEachVariable[variable] = vals.first
                    } else {
                        indexedValuesForEachVariable[variable] = vals[outputIndex]
                    }
                }
                var output = myFormula.computed(indexedValuesForEachVariable)
                if output == nil {
                    return nil
                }
                outputs.append(output!)
            }
            return outputs
        }
        return nil
    }
    
    func average(_ calc: FormulaCalculator? = nil) -> M? {
        if let myValues = values {
            return mean(myValues)
        } else if let myCalculatedValues = self.outputs(calc) {
            return mean(myCalculatedValues)
        }
            return nil
    }
    
    func summary(calc: FormulaCalculator? = nil) -> String {
        var avg = self.average(calc)
            var toDisplay = avg?.convertTo(finalUnits ?? calc?.accumulateUnits())
            if let val = toDisplay {
                return "\(self.name): \(val)"
            }
            return self.name
    }
}


