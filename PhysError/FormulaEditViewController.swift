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
    var calculator: Calculator? {get}
}

class FormulaEditViewController : UIViewController, UIScrollViewDelegate, UITextFieldDelegate {
    var formulaIndex: Int?
    var formulaName: String!
    var formula: String?
    var scrollView: UIScrollView!
    var delegate: FormulaEditorDelegate?
    var formulaTextField: UITextField?
    var outputLabels: [UILabel]?
    
    let formulaHeight: CGFloat = 40
    let calculatedValueHeight: CGFloat = 30
    let proportionError: CGFloat = 0.3
    
    var baselineY: CGFloat {
        return self.navigationController!.navigationBar.bounds.size.height + UIApplication.sharedApplication().statusBarFrame.size.height
    }
    var keyboardHeight: CGFloat = 0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        NSNotificationCenter.defaultCenter().addObserverForName(UIKeyboardWillShowNotification, object: self.view.window, queue: NSOperationQueue.mainQueue()) { (note: NSNotification!) -> Void in
            var keyboardFrame = note.userInfo![UIKeyboardFrameEndUserInfoKey]!.CGRectValue()
            self.keyboardHeight = keyboardFrame.size.height
            self.setScrollViewFrame()
        }
        
        NSNotificationCenter.defaultCenter().addObserverForName(UIKeyboardWillChangeFrameNotification, object: self.view.window, queue: NSOperationQueue.mainQueue()) { (note: NSNotification!) -> Void in
            var keyboardFrame = note.userInfo![UIKeyboardFrameEndUserInfoKey]!.CGRectValue()
            self.keyboardHeight = keyboardFrame.size.height
            self.setScrollViewFrame()
        }
        
        NSNotificationCenter.defaultCenter().addObserverForName(UIKeyboardWillHideNotification, object: self.view.window, queue: NSOperationQueue.mainQueue()) { (note: NSNotification!) -> Void in
            self.keyboardHeight = 0
            self.setScrollViewFrame()
        }
    }
    
    func setScrollViewFrame() {
        self.scrollView.frame = CGRect(x: 5, y: self.formulaHeight, width: self.view.bounds.size.width-5, height: self.view.bounds.size.height - self.keyboardHeight-self.formulaHeight/* - self.baselineY*/)
    }
    
    func resetOutputLabels() {
        if let prevOutputs = outputLabels {
            for prevOutput in prevOutputs {
                UIView.animateWithDuration(0.5, animations: { () -> Void in
                    prevOutput.alpha = 0
                    }, completion: { (completed) -> Void in
                        if completed {
                            prevOutput.removeFromSuperview()
                        }
                })
            }
        }
        outputLabels = []
        
        var opOutputs = self.delegate?.calculator?.outputs(atIndex: formulaIndex!)
        if let outputs = opOutputs {
            
            for (labelIndex, output) in enumerate(outputs) {
                var label = UILabel(frame: CGRectMake(0, 5.0+self.calculatedValueHeight*CGFloat(labelIndex), self.scrollView.bounds.size.width*(1.0-self.proportionError), self.calculatedValueHeight))
                label.text = "\(output)"
                label.alpha = 0
                UIView.animateWithDuration(0.5, animations: { () -> Void in
                    label.alpha = 1
                })
                self.scrollView.addSubview(label)
                self.scrollView.contentSize = CGSizeMake(self.scrollView.bounds.size.width, label.frame.origin.y+label.frame.size.height+5)
                outputLabels?.append(label)
            }
        }
        
    }
    
    override func viewWillAppear(animated: Bool) {
        let infoButton = UIButton.buttonWithType(UIButtonType.InfoLight) as UIButton
        infoButton.addTarget(self, action: "infoPressed:", forControlEvents: UIControlEvents.TouchUpInside)
        let editValuesButton = UIBarButtonItem(customView: infoButton);
        self.navigationController?.setToolbarHidden(true, animated: true)
        
        self.navigationItem.rightBarButtonItem = editValuesButton
        
        scrollView = UIScrollView(frame: self.view.bounds)
        self.view.addSubview(scrollView)
        self.setScrollViewFrame()
        scrollView.delegate = self
        
        formulaTextField = UITextField(frame: CGRectMake(0, self.baselineY, self.view.bounds.size.width, self.formulaHeight))
        formulaTextField?.text = formula
        formulaTextField?.borderStyle=UITextBorderStyle.Bezel
        formulaTextField?.autocorrectionType=UITextAutocorrectionType.No
        formulaTextField?.clearButtonMode=UITextFieldViewMode.Always
        formulaTextField?.autocapitalizationType=UITextAutocapitalizationType.None
        formulaTextField?.returnKeyType=UIReturnKeyType.Done
        formulaTextField?.delegate=self
        formulaTextField?.backgroundColor=UIColor.whiteColor()
        NSNotificationCenter.defaultCenter().addObserver(self, selector: "formulaChanged", name: UITextFieldTextDidChangeNotification, object: formulaTextField)
        self.view.addSubview(formulaTextField!)
        
        self.resetOutputLabels()
        
        self.resetTitle()
    }
    
    func textFieldShouldReturn(textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    func formulaChanged() {
        self.formula = self.formulaTextField!.text
        self.delegate?.formulaChanged(formula!, index: self.formulaIndex!)
        self.resetOutputLabels()
    }
    
    override func viewWillDisappear(animated: Bool) {
        super.viewWillDisappear(animated)
        NSNotificationCenter.defaultCenter().removeObserver(self)
    }
    
    override func viewDidAppear(animated: Bool) {
        super.viewDidAppear(animated)
        self.setScrollViewFrame()
    }
    
    func resetTitle() {
        self.title = self.formulaName
    }
    
    func infoPressed(sender: UIButton) {
        var alertController = UIAlertController(title: nil, message: nil, preferredStyle: UIAlertControllerStyle.ActionSheet)
        let defaultAction = UIAlertAction(title: "Cancel", style: .Cancel, handler: nil)
        func editTitleHandler(UIAlertAction!) {
            var titlePrompt = UIAlertController(title: "Rename Formula", message: nil, preferredStyle: UIAlertControllerStyle.Alert)
            var inputTextField: UITextField?
            func setTitleHandler(prompt: UIAlertAction!) {
                formulaName = inputTextField!.text
                self.delegate?.valueNameChanged(formulaName, index: formulaIndex!)
                self.resetTitle()
            }
            titlePrompt.addAction(UIAlertAction(title: "Cancel", style: UIAlertActionStyle.Default, handler: nil))
            titlePrompt.addAction(UIAlertAction(title: "OK", style: UIAlertActionStyle.Default, handler: setTitleHandler))
            titlePrompt.addTextFieldWithConfigurationHandler({(textField: UITextField!) in
                textField.placeholder = "Name"
                inputTextField = textField
            })
            presentViewController(titlePrompt, animated: false, completion: nil)
        }
        
        let editTitleButton = UIAlertAction(title: "Edit Formula Name", style: UIAlertActionStyle.Default, handler: editTitleHandler)
        alertController.addAction(editTitleButton);
        alertController.addAction(defaultAction)
        alertController.popoverPresentationController?.sourceView=sender
        presentViewController(alertController, animated: true, completion: nil)
    }
}
