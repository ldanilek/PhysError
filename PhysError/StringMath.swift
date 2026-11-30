//
//  StringMath.swift
//  MultiMathFramework
//
//  Created by Lee Danilek on 10/12/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation

// Multiplication should go before parentheses and unary operations, which get changed into substitutions,
// if they are not preceded by an operator.
let formulaSubPrefix = "@#&"
// After a substitution is checked for preceding multiplication, change it to this substitution.
let finalSubPrefix = "@&"
let negativeSub = "—"

let unaryFuncs: [String: (FE) -> Formula] = [
    "sqrt": sqrt,
    "exp": exp,
    "ln": log,
    "sin": sin,
    "cos": cos,
    "tan": tan
]

func id(_ m: FE) -> Formula {
    return Formula(.Identity, m)
}

// An operator indicates that what follows is an expression, so what follows shouldn't start with *
// and if it starts with - that means negation.
let operators = ["*", "+", "^", "-", "/", "("]

extension String {
    subscript(r: Range<Int>) -> String {
        let start = index(startIndex, offsetBy: r.lowerBound)
        let end = index(startIndex, offsetBy: r.upperBound)
        return String(self[start..<end])
    }

    func computed(_ vars: [Variable: M] = [:]) -> M? {
        return self.formula().computed(vars)
    }

    func formula(_ initialSubs: [String: Formula] = [:]) -> Formula {
        var subs = initialSubs
        let trimmed = self.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed != self {
            return trimmed.formula(subs)
        }

        if let form = subs[self] {
            return form
        }
        if let form = subs[self.replacingOccurrences(of: finalSubPrefix, with: formulaSubPrefix)] {
            return form
        }

        // Find outermost matching parenthesis indices
        var nestedParens = 0
        var startingIndex = -1
        var endingIndex = -1
        for (idx, character) in self.enumerated() {
            if character == "(" {
                if nestedParens == 0 {
                    startingIndex = idx + 1
                }
                nestedParens += 1
            } else if character == ")" {
                nestedParens -= 1
                if nestedParens == 0 && startingIndex >= 0 {
                    endingIndex = idx
                    break
                }
            }
        }

        if startingIndex > 0 && endingIndex >= startingIndex {
            let inBetween = self[startingIndex..<endingIndex]
            let beforeParen = self[0..<(startingIndex - 1)]
            let beforeParenTrimmed = beforeParen.trimmingCharacters(in: .whitespacesAndNewlines)
            var unaryStr: String?
            var unaryFunc: (FE) -> Formula = id
            for (possibleUnary, function) in unaryFuncs {
                if beforeParenTrimmed.hasSuffix(possibleUnary) && possibleUnary.count > (unaryStr?.count ?? 0) {
                    unaryStr = possibleUnary
                    unaryFunc = function
                }
            }
            var subIdx = subs.count
            var subString = formulaSubPrefix + String(subIdx)
            while subs[subString] != nil {
                subIdx += 1
                subString = formulaSubPrefix + String(subIdx)
            }
            subs[subString] = unaryFunc(inBetween.formula(subs))
            let trailingSpaces = beforeParen.count - beforeParenTrimmed.count
            let unaryOffset = (unaryStr != nil) ? (unaryStr!.count + trailingSpaces) : 0
            let replaceStart = index(startIndex, offsetBy: startingIndex - 1 - unaryOffset)
            let replaceEnd = index(startIndex, offsetBy: endingIndex + 1)
            let replaced = self.replacingCharacters(in: replaceStart..<replaceEnd, with: subString)
            return replaced.formula(subs)
        }

        // Replace unary leading '-' with negativeSub
        if self.hasPrefix("-") {
            let rest = String(self.dropFirst())
            return (negativeSub + rest).formula(subs)
        }
        if let unaryMinusRange = self.firstUnaryMinusAfterOperator() {
            let opChar = self[unaryMinusRange.lowerBound]
            return self.replacingCharacters(in: unaryMinusRange, with: String(opChar) + negativeSub).formula(subs)
        }

        // Handle implicit multiplication before substitutions
        if let range = self.range(of: formulaSubPrefix) {
            if range.lowerBound == startIndex {
                return self.replacingCharacters(in: range, with: finalSubPrefix).formula(subs)
            }
            let beforeRange = String(self[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let endsInOperator = beforeRange.isEmpty || operators.contains { beforeRange.hasSuffix($0) } || beforeRange.hasSuffix(negativeSub)
            if endsInOperator {
                return self.replacingCharacters(in: range, with: finalSubPrefix).formula(subs)
            } else {
                return self.replacingCharacters(in: range, with: "*" + finalSubPrefix).formula(subs)
            }
        }

        // Lowest precedence: + and - (left-associative -> split at rightmost operator, skipping scientific notation e+/e-)
        if let splitIdx = rightmostBinaryOperator(in: ["+", "-"]) {
            let opChar = self[splitIdx]
            let lhs = String(self[..<splitIdx])
            let rhs = String(self[index(after: splitIdx)...])
            if opChar == "+" {
                return Formula(.Add, lhs.formula(subs), rhs.formula(subs))
            } else {
                return Formula(.Subtract, lhs.formula(subs), rhs.formula(subs))
            }
        }

        // Next precedence: * and / (left-associative -> split at rightmost operator)
        if let splitIdx = rightmostBinaryOperator(in: ["*", "/"]) {
            let opChar = self[splitIdx]
            let lhs = String(self[..<splitIdx])
            let rhs = String(self[index(after: splitIdx)...])
            if opChar == "*" {
                return Formula(.Multiply, lhs.formula(subs), rhs.formula(subs))
            } else {
                return Formula(.Divide, lhs.formula(subs), rhs.formula(subs))
            }
        }

        // Highest binary precedence: ^ (right-associative -> split at leftmost operator)
        if let range = self.range(of: "^") {
            let lhs = String(self[..<range.lowerBound])
            let rhs = String(self[range.upperBound...])
            return Formula(.Power, lhs.formula(subs), rhs.formula(subs))
        }

        // Unary negation
        if self.hasPrefix(negativeSub) && self.count > negativeSub.count {
            let rest = String(self.dropFirst(negativeSub.count))
            return Formula(.Negate, rest.formula(subs))
        }

        if let valueMustBe = self.toDouble() {
            return Formula(.Identity, M(v: valueMustBe))
        }

        return Formula(.Identity, Variable(str: self))
    }

    private func firstUnaryMinusAfterOperator() -> Range<String.Index>? {
        let opChars: Set<Character> = ["+", "-", "*", "/", "^"]
        var idx = startIndex
        while idx < endIndex {
            if opChars.contains(self[idx]) {
                var nextIdx = index(after: idx)
                while nextIdx < endIndex && self[nextIdx].isWhitespace {
                    nextIdx = index(after: nextIdx)
                }
                if nextIdx < endIndex && self[nextIdx] == "-" {
                    return idx..<index(after: nextIdx)
                }
            }
            idx = index(after: idx)
        }
        return nil
    }

    private func isScientificNotationSign(at idx: String.Index) -> Bool {
        guard idx > startIndex else { return false }
        let prevIdx = index(before: idx)
        let prevChar = self[prevIdx]
        guard prevChar == "e" || prevChar == "E" else { return false }

        let delimiters: Set<Character> = ["+", "-", "*", "/", "^", "(", ")"]
        var tokenStart = prevIdx
        while tokenStart > startIndex {
            let before = index(before: tokenStart)
            let c = self[before]
            if delimiters.contains(c) || c.isWhitespace {
                break
            }
            tokenStart = before
        }

        var mantissa = String(self[tokenStart..<prevIdx])
        if mantissa.hasPrefix(negativeSub) {
            mantissa = String(mantissa.dropFirst(negativeSub.count))
        }
        guard !mantissa.isEmpty else { return false }
        var hasDigit = false
        var dotCount = 0
        for c in mantissa {
            if c.isASCII && c.isNumber {
                hasDigit = true
            } else if c == "." {
                dotCount += 1
                if dotCount > 1 { return false }
            } else {
                return false
            }
        }
        return hasDigit
    }

    private func rightmostBinaryOperator(in targets: Set<Character>) -> String.Index? {
        var idx = endIndex
        while idx > startIndex {
            idx = index(before: idx)
            let ch = self[idx]
            if targets.contains(ch) && idx > startIndex {
                // Skip scientific notation exponent sign (e.g. 1e-3, 2.5E+4)
                if (ch == "+" || ch == "-") && isScientificNotationSign(at: idx) {
                    continue
                }
                return idx
            }
        }
        return nil
    }

    func toDouble() -> Double? {
        return Double(self)
    }
}
