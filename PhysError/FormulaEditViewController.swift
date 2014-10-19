//
//  FormulaEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol FormulaEditorDelegate {
    func formulaChanged(formula: String, index: Int)
    func valueNameChanged(newName: String, index: Int)
}

class FormulaEditViewController : UIViewController {
    var formulaIndex: Int?
    var formulaName: String!
    var formula: String?
    var scrollView: UIScrollView!
    var delegate: ValuesEditorDelegate?
}
