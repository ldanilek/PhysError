//
//  ValuesEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol ValuesEditorDelegate {
    func valuesChanged(values: [M], index: Int)
    func finalUnitsChanged(fUnits: [UnitType: Unit], index: Int)
    func valueNameChanged(newName: String, index: Int)
}

class ValuesEditViewController : UIViewController, UITextFieldDelegate, UIScrollViewDelegate, UnitsEditorDelegate {
    
    var valueIndex: Int?
    var values: [M]?
    var finalUnits: [UnitType: Unit]?
    var valuesName: String!
    var scrollView: UIScrollView!
    var delegate: ValuesEditorDelegate?
    var valueFields: [UITextField]!
    var errorFields: [UITextField]!
    var insertButtons: [UIButton]!
    
    var loadComplete = false
    
    var initialContentOffsetY: CGFloat!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let infoButton = UIButton.buttonWithType(UIButtonType.InfoLight) as UIButton
        infoButton.addTarget(self, action: "infoPressed:", forControlEvents: UIControlEvents.TouchUpInside)
        let editValuesButton = UIBarButtonItem(customView: infoButton);
        self.navigationController?.setToolbarHidden(true, animated: true)
        
        self.navigationItem.rightBarButtonItem = editValuesButton
        
        scrollView = UIScrollView(frame: self.view.bounds)
        scrollView.autoresizingMask = UIViewAutoresizing.FlexibleWidth | UIViewAutoresizing.FlexibleHeight
        self.view.addSubview(scrollView)
        scrollView.delegate = self
        
        NSNotificationCenter.defaultCenter().addObserverForName(UIKeyboardWillShowNotification, object: self.view.window, queue: NSOperationQueue.mainQueue()) { (note: NSNotification!) -> Void in
            var keyboardFrame = note.userInfo![UIKeyboardFrameEndUserInfoKey]!.CGRectValue()
            self.scrollView.frame = CGRect(x: 0, y: 0, width: self.view.bounds.size.width, height: self.view.bounds.size.height - keyboardFrame.size.height)
        }
    }
    
    let proportionError: CGFloat = 0.3
    let fieldHeight: CGFloat = 40
    let insertButtonHeight: CGFloat = 20
    var layerHeight: CGFloat {
        return fieldHeight + insertButtonHeight
    }
    
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        if !loadComplete {
            createTextFields()
        }
        self.resetTitle()
    }
    
    override func viewDidAppear(animated: Bool) {
        super.viewDidAppear(animated)
        if !loadComplete {
            self.valueFields.first?.becomeFirstResponder()
            self.scrollView.flashScrollIndicators()
            initialContentOffsetY = scrollView.contentOffset.y
        }
        loadComplete = true
    }
    
    func changeV(val: Double, index: Int) {
        var changingValues = values!
        var newUnits = self.values!.first!.convertTo(finalUnits!).u
        changingValues[index] = M(v: (val * newUnits).v, e: changingValues[index].e, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(values!, index: valueIndex!)
    }
    func changeE(e: Double, index: Int) {
        var changingValues = values!
        var newUnits = self.values!.first!.convertTo(finalUnits!).u
        changingValues[index] = M(v: changingValues[index].v, e: (e * newUnits).v, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(values!, index: valueIndex!)
    }
    
    func valueFieldChanged(note: NSNotification!) {
        var textField = note.object! as UITextField
        self.changeV(NSString(string: textField.text).doubleValue, index: find(self.valueFields, textField)!)
    }
    func errorFieldChanged(note: NSNotification!) {
        var textField = note.object! as UITextField
        self.changeE(NSString(string: textField.text).doubleValue, index: find(self.errorFields, textField)!)
    }
    
    func newValueTextFieldAtIndex(index: Int) -> UITextField {
        var errorSize = self.view.bounds.size.width * self.proportionError
        var valSize = self.view.bounds.size.width-errorSize
        
        var valueField = UITextField(frame: CGRect(x: 0, y: self.insertButtonHeight + self.layerHeight*CGFloat(index), width: valSize, height: self.fieldHeight))
        scrollView.addSubview(valueField)
        valueField.borderStyle = UITextBorderStyle.Bezel
        var m = self.values![index]
        valueField.text = "\(m.convertTo(finalUnits!, rounding: false).v)"
        valueField.keyboardType=UIKeyboardType.NumbersAndPunctuation
        valueField.delegate = self
        valueField.autocorrectionType=UITextAutocorrectionType.No
        valueFields.insert(valueField, atIndex: index)
        valueField.autoresizingMask = UIViewAutoresizing.FlexibleRightMargin | UIViewAutoresizing.FlexibleWidth
        
        NSNotificationCenter.defaultCenter().addObserver(self, selector: "valueFieldChanged:", name: UITextFieldTextDidEndEditingNotification, object: valueField)
        return valueField
    }
    
    func newErrorTextFieldAtIndex(index: Int) -> UITextField {
        var errorSize = self.view.bounds.size.width * self.proportionError
        var valSize = self.view.bounds.size.width-errorSize
        
        var errorField = UITextField(frame: CGRect(x: valSize, y: self.insertButtonHeight + self.layerHeight*CGFloat(index), width: errorSize, height: self.fieldHeight))
        scrollView.addSubview(errorField)
        var m = self.values![index]
        errorField.text = "\(m.convertTo(finalUnits!, rounding: false).e)"
        errorField.borderStyle = UITextBorderStyle.Bezel
        errorField.keyboardType = UIKeyboardType.NumbersAndPunctuation
        errorField.autocorrectionType=UITextAutocorrectionType.No
        errorFields.insert(errorField, atIndex: index)
        errorField.clearButtonMode = UITextFieldViewMode.Always
        errorField.delegate = self
        errorField.placeholder = "±"
        errorField.autoresizingMask = UIViewAutoresizing.FlexibleLeftMargin | UIViewAutoresizing.FlexibleWidth
        
        NSNotificationCenter.defaultCenter().addObserver(self, selector: "errorFieldChanged:", name: UITextFieldTextDidEndEditingNotification, object: errorField)
        return errorField
    }
    
    func newInsertButtonAtIndex(index: Int) -> UIButton {
        var insertButton = UIButton.buttonWithType(UIButtonType.Custom) as UIButton
        insertButton.frame = CGRectMake(0, self.layerHeight*CGFloat(index), self.view.bounds.size.width, self.insertButtonHeight)
        insertButton.backgroundColor = UIColor.grayColor()
        insertButton.setTitle("insert", forState: UIControlState.Normal)
        insertButton.setTitleColor(UIColor.whiteColor(), forState: UIControlState.Normal)
        insertButton.setTitleColor(UIColor.blackColor(), forState: UIControlState.Highlighted)
        insertButtons.insert(insertButton, atIndex: index)
        insertButton.addTarget(self, action: "insertButton:", forControlEvents: UIControlEvents.TouchUpInside)
        scrollView.addSubview(insertButton)
        insertButton.autoresizingMask = UIViewAutoresizing.FlexibleWidth
        return insertButton
    }
    
    func resetTitle() {
        var unitString = self.values!.first!.u == unitless ? "" : " (\(self.values!.first!.convertTo(finalUnits!).u))"
        self.title = self.valuesName + unitString
    }
    
    func createTextFields() {
        valueFields = []
        errorFields = []
        insertButtons = []
        var valueList: [M] = self.values!
        
        for (index, value) in enumerate(valueList) {
            newInsertButtonAtIndex(index)
            
            newValueTextFieldAtIndex(index)
            
            newErrorTextFieldAtIndex(index)
        }
        newInsertButtonAtIndex(valueList.count).setTitle("append", forState: UIControlState.Normal)
        
        scrollViewContentChanged()
    }
    func scrollViewContentChanged() {
        var lastSubviewFrame = self.insertButtons.last!.frame
        //don't want any scrolling in x direction
        scrollView.contentSize = CGSize(width: scrollView.bounds.size.width, height: lastSubviewFrame.size.height+lastSubviewFrame.origin.y)
    }
    
    func infoPressed(sender: UIButton) {
        var alertController = UIAlertController(title: nil, message: nil, preferredStyle: UIAlertControllerStyle.ActionSheet)
        let defaultAction = UIAlertAction(title: "Cancel", style: .Cancel, handler: nil)
        func editTitleHandler(UIAlertAction!) {
            var titlePrompt = UIAlertController(title: "Rename Value", message: nil, preferredStyle: UIAlertControllerStyle.Alert)
            var inputTextField: UITextField?
            func setTitleHandler(prompt: UIAlertAction!) {
                valuesName = inputTextField!.text
                self.delegate?.valueNameChanged(valuesName, index: valueIndex!)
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

        let editTitleButton = UIAlertAction(title: "Edit Value Name", style: UIAlertActionStyle.Default, handler: editTitleHandler)
        let editUnitsButton = UIAlertAction(title: "Edit Units", style: UIAlertActionStyle.Default) { (alert) -> Void in
            self.performSegueWithIdentifier("Edit Units", sender: self)
        }
        //TODO: Convert to Units Button
        alertController.addAction(editTitleButton);
        alertController.addAction(editUnitsButton)
        alertController.addAction(defaultAction)
        alertController.popoverPresentationController?.sourceView=sender
        presentViewController(alertController, animated: true, completion: nil)
    }
    
    func insertButton(button: UIButton) {
        var insertionIndex = find(insertButtons, button)!
        values?.insert(M(v: 0) * self.values!.last!.convertTo(finalUnits!).u, atIndex: insertionIndex)
        delegate?.valuesChanged(values!, index: valueIndex!)
        var newValueField = newValueTextFieldAtIndex(insertionIndex)
        var frm = newValueField.frame
        frm.size.height = 0
        frm.origin.y-=self.insertButtonHeight
        newValueField.frame = frm
        var newErrorField = newErrorTextFieldAtIndex(insertionIndex)
        frm = newErrorField.frame
        frm.size.height = 0
        frm.origin.y-=self.insertButtonHeight
        newErrorField.frame = frm
        var newInsertButton = newInsertButtonAtIndex(insertionIndex)
        frm = newInsertButton.frame
        frm.size.height = 0
        newInsertButton.frame = frm
        
        newValueField.text = ""
        
        UIView.animateWithDuration(0.4, animations: { () -> Void in
            frm = newValueField.frame
            frm.size.height = self.fieldHeight
            frm.origin.y+=self.insertButtonHeight
            newValueField.frame=frm
            frm = newErrorField.frame
            frm.origin.y+=self.insertButtonHeight
            frm.size.height = self.fieldHeight
            newErrorField.frame = frm
            frm = newInsertButton.frame
            frm.size.height = self.insertButtonHeight
            newInsertButton.frame = frm
            
            for counter in insertionIndex+1..<self.errorFields.count {
                var currentValueFrame = self.valueFields[counter].frame
                var currentErrorFrame = self.errorFields[counter].frame
                var currentInsertFrame = self.insertButtons[counter].frame
                self.valueFields[counter].frame = CGRectMake(currentValueFrame.origin.x, currentValueFrame.origin.y+self.layerHeight, currentValueFrame.size.width, currentValueFrame.size.height)
                self.errorFields[counter].frame = CGRectMake(currentErrorFrame.origin.x, currentErrorFrame.origin.y+self.layerHeight, currentErrorFrame.size.width, currentErrorFrame.size.height)
                self.insertButtons[counter].frame = CGRectMake(currentInsertFrame.origin.x, currentInsertFrame.origin.y+self.layerHeight, currentInsertFrame.size.width, currentInsertFrame.size.height)
            }
            var currentInsertFrame = self.insertButtons[self.errorFields.count].frame
            self.insertButtons[self.errorFields.count].frame = CGRectMake(currentInsertFrame.origin.x, currentInsertFrame.origin.y+self.layerHeight, currentInsertFrame.size.width, currentInsertFrame.size.height)
        }) { (completed) -> Void in
            if completed {
                self.scrollViewContentChanged()
                newValueField.becomeFirstResponder()
            }
        }
        self.scrollView.scrollRectToVisible(button.frame, animated: true)
    }
    
    func textFieldShouldClear(textField: UITextField) -> Bool {
        if textField.isFirstResponder() || values!.count<=1 {
            return true
        }
        //delete entire value
        //find index (the textfield must be an errorfield
        var indexToDelete = find(errorFields, textField)!
        values?.removeAtIndex(indexToDelete)
        delegate?.valuesChanged(values!, index: valueIndex!)
        
        var valueToRemove = self.valueFields[indexToDelete]
        var errorToRemove = self.errorFields[indexToDelete]
        var insertToRemove = self.insertButtons[indexToDelete]
        errorToRemove.clearButtonMode=UITextFieldViewMode.Never
        insertToRemove.setTitle("", forState: UIControlState.Normal)
        
        //animate deletion of row. Since this will only be done in this one circumstance, don't need a helper function
        UIView.animateWithDuration(0.4, delay: 0, options: nil, animations: { () -> Void in
            var valueFrame = valueToRemove.frame
            valueFrame.size.height = 0
            valueFrame.origin.y-=self.insertButtonHeight
            valueToRemove.frame = valueFrame
            var errorFrame = errorToRemove.frame
            errorFrame.origin.y-=self.insertButtonHeight
            errorFrame.size.height = 0
            errorToRemove.frame = errorFrame
            var insertFrame = insertToRemove.frame
            insertFrame.size.height = 0
            insertToRemove.frame = insertFrame
            
            for counter in indexToDelete+1..<self.errorFields.count {
                var currentValueFrame = self.valueFields[counter].frame
                var currentErrorFrame = self.errorFields[counter].frame
                var currentInsertFrame = self.insertButtons[counter].frame
                self.valueFields[counter].frame = CGRectMake(currentValueFrame.origin.x, currentValueFrame.origin.y-self.layerHeight, currentValueFrame.size.width, currentValueFrame.size.height)
                self.errorFields[counter].frame = CGRectMake(currentErrorFrame.origin.x, currentErrorFrame.origin.y-self.layerHeight, currentErrorFrame.size.width, currentErrorFrame.size.height)
                self.insertButtons[counter].frame = CGRectMake(currentInsertFrame.origin.x, currentInsertFrame.origin.y-self.layerHeight, currentInsertFrame.size.width, currentInsertFrame.size.height)
            }
            var currentInsertFrame = self.insertButtons[self.errorFields.count].frame
            self.insertButtons[self.errorFields.count].frame = CGRectMake(currentInsertFrame.origin.x, currentInsertFrame.origin.y-self.layerHeight, currentInsertFrame.size.width, currentInsertFrame.size.height)
            }) { (completed: Bool) -> Void in
                if completed {
                    NSNotificationCenter.defaultCenter().removeObserver(self, name: UITextFieldTextDidEndEditingNotification, object: valueToRemove)
                    NSNotificationCenter.defaultCenter().removeObserver(self, name: UITextFieldTextDidEndEditingNotification, object: errorToRemove)
                    if valueToRemove.isFirstResponder() {
                        if self.valueFields.count-1 == indexToDelete {
                            self.valueFields[indexToDelete-1].becomeFirstResponder()
                        } else {
                            self.valueFields[indexToDelete+1].becomeFirstResponder()
                        }
                    }
                    self.valueFields.removeAtIndex(indexToDelete)
                    self.errorFields.removeAtIndex(indexToDelete)
                    self.insertButtons.removeAtIndex(indexToDelete)
                    
                    valueToRemove.removeFromSuperview()
                    errorToRemove.removeFromSuperview()
                    insertToRemove.removeFromSuperview()
                }
        }
        
        var contentOffset = self.scrollView.contentOffset
        var contentHeight = self.insertButtons.last!.frame.size.height + self.insertButtons.last!.frame.origin.y
        var displayedContentHeight = contentHeight - contentOffset.y
        var distBetweenBottoms = self.scrollView.bounds.size.height-displayedContentHeight //if requires change, this is positive (there is whitespace showing)
        if contentOffset.y != self.initialContentOffsetY &&  distBetweenBottoms>0  {
            contentOffset.y = max(self.initialContentOffsetY, contentOffset.y-distBetweenBottoms)
            self.scrollView.setContentOffset(contentOffset, animated: true)
        } else {
            self.scrollViewContentChanged()
        }
        
        return false
    }
    
    override func prepareForSegue(segue: UIStoryboardSegue, sender: AnyObject?) {
        if segue.identifier == "Edit Units" {
            var unitsEditor = segue.destinationViewController as UnitsEditViewController
            unitsEditor.conversion = self.finalUnits!
            unitsEditor.units = self.values!.first!.convertTo(self.finalUnits!).u
            unitsEditor.delegate = self
        }
    }
    
    func scrollViewDidEndScrollingAnimation(scrollView: UIScrollView) {
        self.scrollViewContentChanged()
    }
    
    func pickUnits(units: SpecificUnits, conversion: [UnitType : Unit]) {
        var currentUnits = self.values!.first!.convertTo(finalUnits).u
        finalUnits = conversion
        delegate?.finalUnitsChanged(finalUnits!, index: valueIndex!)
        var newValues = [M]()
        for m in values! {
            //I want the displayed value of m to not change.
            //so if M is 10 kilometers and I want it to be 10 miles. m has v of 10000 and it should change to value of 16,093.44
            //therefore I can't just strip the units, I have to divide by the current specific units
            newValues.append(m / currentUnits * units)
        }
        values = newValues
        delegate?.valuesChanged(values!, index: valueIndex!)
        
        self.resetTitle()
    }
    
}
