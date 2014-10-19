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
    func valueNameChanged(newName: String, index: Int)
}

class ValuesEditViewController : UIViewController, UITextFieldDelegate {
    
    var valueIndex: Int?
    var values: [M]?
    var valuesName: String!
    var scrollView: UIScrollView!
    var delegate: ValuesEditorDelegate?
    var valueFields: [UITextField]!
    var errorFields: [UITextField]!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let infoButton = UIButton.buttonWithType(UIButtonType.InfoLight) as UIButton
        infoButton.addTarget(self, action: "infoPressed:", forControlEvents: UIControlEvents.TouchUpInside)
        let editValuesButton = UIBarButtonItem(customView: infoButton);
        self.navigationController?.setToolbarHidden(true, animated: true)
        
        self.navigationItem.rightBarButtonItem = editValuesButton
        
        scrollView = UIScrollView(frame: self.view.bounds)
        self.view.addSubview(scrollView)
        
        NSNotificationCenter.defaultCenter().addObserverForName(UIKeyboardWillShowNotification, object: self.view.window, queue: NSOperationQueue.mainQueue()) { (note: NSNotification!) -> Void in
            var keyboardFrame = note.userInfo![UIKeyboardFrameEndUserInfoKey]!.CGRectValue()
            self.scrollView.frame = CGRect(x: 0, y: 0, width: self.view.bounds.size.width, height: self.view.bounds.size.height - keyboardFrame.size.height)
        }
    }
    
    let proportionError: CGFloat = 0.3
    let fieldHeight: CGFloat = 40
    
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        createTextFields()
        self.valueFields.first?.becomeFirstResponder()
        self.title = self.valuesName
    }
    
    override func viewDidAppear(animated: Bool) {
        super.viewDidAppear(animated)
        self.scrollView.flashScrollIndicators()
    }
    
    func changeV(val: Double, index: Int) {
        var changingValues = values!
        changingValues[index] = M(v: val, e: changingValues[index].e, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(values!, index: valueIndex!)
    }
    func changeE(e: Double, index: Int) {
        var changingValues = values!
        changingValues[index] = M(v: changingValues[index].v, e: e, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(values!, index: valueIndex!)
    }
    
    func createTextFields() {
        valueFields = []
        errorFields = []
        var valueList: [M] = self.values!
        var errorSize = self.view.bounds.size.width * self.proportionError
        var valSize = self.view.bounds.size.width-errorSize
        for (index, value) in enumerate(valueList) {
            var valueField = UITextField(frame: CGRect(x: 0, y: self.fieldHeight*CGFloat(index), width: valSize, height: self.fieldHeight))
            scrollView.addSubview(valueField)
            valueField.borderStyle = UITextBorderStyle.Bezel
            var m = self.values![index]
            valueField.text = "\(m.v)"
            valueField.keyboardType=UIKeyboardType.NumbersAndPunctuation
            valueField.delegate = self
            valueField.autocorrectionType=UITextAutocorrectionType.No
            valueFields.append(valueField)
            
            NSNotificationCenter.defaultCenter().addObserverForName(UITextFieldTextDidEndEditingNotification, object: valueField, queue: NSOperationQueue.mainQueue(), usingBlock: { (note: NSNotification!) -> Void in
                self.changeV(NSString(string: valueField.text).doubleValue, index: index)
            })
            
            var errorField = UITextField(frame: CGRect(x: valSize, y: self.fieldHeight*CGFloat(index), width: errorSize, height: self.fieldHeight))
            scrollView.addSubview(errorField)
            errorField.text = "\(m.e)"
            errorField.borderStyle = UITextBorderStyle.Bezel
            errorField.keyboardType = UIKeyboardType.NumbersAndPunctuation
            errorField.autocorrectionType=UITextAutocorrectionType.No
            errorFields.append(errorField)
            errorField.clearButtonMode = UITextFieldViewMode.Always
            errorField.delegate = self
            errorField.placeholder = "±"
            
            NSNotificationCenter.defaultCenter().addObserverForName(UITextFieldTextDidEndEditingNotification, object: errorField, queue: NSOperationQueue.mainQueue(), usingBlock: { (note: NSNotification!) -> Void in
                self.changeE(NSString(string: errorField.text).doubleValue, index: index)
            })
            
            scrollView.contentSize = CGSize(width: errorField.bounds.size.width+errorField.frame.origin.x, height: errorField.bounds.size.height+errorField.frame.origin.y)
        }
    }
    
    func infoPressed(sender: UIButton) {
        var alertController = UIAlertController(title: nil, message: nil, preferredStyle: UIAlertControllerStyle.ActionSheet)
        let defaultAction = UIAlertAction(title: "Cancel", style: .Cancel, handler: nil)
        func editTitleHandler(UIAlertAction!) {
            var titlePrompt = UIAlertController(title: "Rename Value", message: nil, preferredStyle: UIAlertControllerStyle.Alert)
            var inputTextField: UITextField?
            func setTitleHandler(prompt: UIAlertAction!) {
                self.delegate?.valueNameChanged(inputTextField!.text, index: valueIndex!)
                self.title = inputTextField!.text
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
        alertController.addAction(editTitleButton);
        alertController.addAction(defaultAction)
        alertController.popoverPresentationController?.sourceView=sender
        presentViewController(alertController, animated: true, completion: nil)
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
        return false
    }
    
}
