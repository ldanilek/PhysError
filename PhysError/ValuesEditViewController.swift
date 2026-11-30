//
//  ValuesEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol ValuesEditorDelegate: AnyObject {
    func valuesChanged(_ values: [M], index: Int)
    func finalUnitsChanged(_ fUnits: [UnitType: Unit], index: Int)
    func valueNameChanged(_ newName: String, index: Int)
}

class ValuesEditViewController: UIViewController, UITextFieldDelegate, UIScrollViewDelegate, UnitsEditorDelegate {

    var valueIndex: Int?
    var values: [M]?
    var finalUnits: [UnitType: Unit]?
    var valuesName: String!
    var scrollView: UIScrollView!
    weak var delegate: ValuesEditorDelegate?
    var valueFields: [UITextField] = []
    var errorFields: [UITextField] = []
    var insertButtons: [UIButton] = []

    var loadComplete = false
    var initialContentOffsetY: CGFloat = 0
    private var keyboardObservers: [NSObjectProtocol] = []

    let proportionError: CGFloat = 0.3
    let fieldHeight: CGFloat = 40
    let insertButtonHeight: CGFloat = 20
    var layerHeight: CGFloat {
        return fieldHeight + insertButtonHeight
    }

    deinit {
        for observer in keyboardObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground

        let infoButton = UIButton(type: .infoLight)
        infoButton.addTarget(self, action: #selector(infoPressed(_:)), for: .touchUpInside)
        infoButton.accessibilityIdentifier = "valueInfoButton"
        let editValuesButton = UIBarButtonItem(customView: infoButton)
        self.navigationController?.setToolbarHidden(true, animated: true)

        self.navigationItem.rightBarButtonItem = editValuesButton

        scrollView = UIScrollView(frame: self.view.bounds)
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrollView.backgroundColor = .systemBackground
        self.view.addSubview(scrollView)
        scrollView.delegate = self

        let showObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self = self,
                  let keyboardFrame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            self.scrollView.frame = CGRect(
                x: 0,
                y: 0,
                width: self.view.bounds.size.width,
                height: max(0, self.view.bounds.size.height - keyboardFrame.size.height)
            )
        }
        let hideObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.scrollView.frame = self.view.bounds
        }
        keyboardObservers = [showObserver, hideObserver]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !loadComplete {
            createTextFields()
        }
        self.resetTitle()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !loadComplete {
            self.valueFields.first?.becomeFirstResponder()
            self.scrollView.flashScrollIndicators()
            initialContentOffsetY = scrollView.contentOffset.y
        }
        loadComplete = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.view.endEditing(true)
    }

    private var currentConversion: Conversion {
        return finalUnits ?? [:]
    }

    func changeV(_ val: Double, index: Int) {
        guard var changingValues = values,
              changingValues.indices.contains(index),
              let first = changingValues.first,
              let valueIndex = valueIndex else { return }
        let newUnits = first.convertTo(currentConversion).u
        changingValues[index] = M(v: (val * newUnits).v, e: changingValues[index].e, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(changingValues, index: valueIndex)
    }

    func changeE(_ e: Double, index: Int) {
        guard var changingValues = values,
              changingValues.indices.contains(index),
              let first = changingValues.first,
              let valueIndex = valueIndex else { return }
        let newUnits = first.convertTo(currentConversion).u
        changingValues[index] = M(v: changingValues[index].v, e: (e * newUnits).v, units: changingValues[index].u)
        values = changingValues
        self.delegate?.valuesChanged(changingValues, index: valueIndex)
    }

    @objc func valueFieldChanged(_ note: Notification) {
        guard let textField = note.object as? UITextField,
              let idx = self.valueFields.firstIndex(of: textField) else { return }
        let value = Double(textField.text?.trimmingCharacters(in: .whitespaces) ?? "") ?? 0
        self.changeV(value, index: idx)
    }

    @objc func errorFieldChanged(_ note: Notification) {
        guard let textField = note.object as? UITextField,
              let idx = self.errorFields.firstIndex(of: textField) else { return }
        let err = Double(textField.text?.trimmingCharacters(in: .whitespaces) ?? "") ?? 0
        self.changeE(err, index: idx)
    }

    @discardableResult
    func newValueTextFieldAtIndex(_ index: Int) -> UITextField {
        let errorSize = self.view.bounds.size.width * self.proportionError
        let valSize = self.view.bounds.size.width - errorSize

        let valueField = UITextField(frame: CGRect(x: 0, y: self.insertButtonHeight + self.layerHeight * CGFloat(index), width: valSize, height: self.fieldHeight))
        scrollView.addSubview(valueField)
        valueField.borderStyle = .bezel
        if let vals = self.values, vals.indices.contains(index) {
            valueField.text = "\(vals[index].convertTo(currentConversion, rounding: false).v)"
        }
        valueField.textColor = .label
        valueField.backgroundColor = .secondarySystemBackground
        valueField.keyboardType = .numbersAndPunctuation
        valueField.delegate = self
        valueField.autocorrectionType = .no
        valueField.accessibilityIdentifier = "valueField_\(index)"
        valueFields.insert(valueField, at: index)
        valueField.autoresizingMask = [.flexibleRightMargin, .flexibleWidth]

        NotificationCenter.default.addObserver(self, selector: #selector(valueFieldChanged(_:)), name: UITextField.textDidEndEditingNotification, object: valueField)
        return valueField
    }

    @discardableResult
    func newErrorTextFieldAtIndex(_ index: Int) -> UITextField {
        let errorSize = self.view.bounds.size.width * self.proportionError
        let valSize = self.view.bounds.size.width - errorSize

        let errorField = UITextField(frame: CGRect(x: valSize, y: self.insertButtonHeight + self.layerHeight * CGFloat(index), width: errorSize, height: self.fieldHeight))
        scrollView.addSubview(errorField)
        if let vals = self.values, vals.indices.contains(index) {
            errorField.text = "\(vals[index].convertTo(currentConversion, rounding: false).e)"
        }
        errorField.textColor = .label
        errorField.backgroundColor = .secondarySystemBackground
        errorField.borderStyle = .bezel
        errorField.keyboardType = .numbersAndPunctuation
        errorField.autocorrectionType = .no
        errorField.accessibilityIdentifier = "errorField_\(index)"
        errorFields.insert(errorField, at: index)
        errorField.clearButtonMode = .always
        errorField.delegate = self
        errorField.placeholder = "±"
        errorField.autoresizingMask = [.flexibleLeftMargin, .flexibleWidth]

        NotificationCenter.default.addObserver(self, selector: #selector(errorFieldChanged(_:)), name: UITextField.textDidEndEditingNotification, object: errorField)
        return errorField
    }

    @discardableResult
    func newInsertButtonAtIndex(_ index: Int) -> UIButton {
        let insertButton = UIButton(type: .custom)
        insertButton.frame = CGRect(x: 0, y: self.layerHeight * CGFloat(index), width: self.view.bounds.size.width, height: self.insertButtonHeight)
        insertButton.backgroundColor = .systemGray
        insertButton.setTitle("insert", for: .normal)
        insertButton.setTitleColor(.white, for: .normal)
        insertButton.setTitleColor(.black, for: .highlighted)
        insertButton.accessibilityIdentifier = "insertButton_\(index)"
        insertButtons.insert(insertButton, at: index)
        insertButton.addTarget(self, action: #selector(insertButton(_:)), for: .touchUpInside)
        scrollView.addSubview(insertButton)
        insertButton.autoresizingMask = .flexibleWidth
        return insertButton
    }

    func resetTitle() {
        let name = self.valuesName ?? "x"
        if let first = self.values?.first, first.u != unitless {
            self.title = "\(name) (\(first.convertTo(currentConversion).u))"
        } else {
            self.title = name
        }
    }

    func createTextFields() {
        valueFields = []
        errorFields = []
        insertButtons = []
        let valueList: [M] = self.values ?? []

        for index in valueList.indices {
            newInsertButtonAtIndex(index)
            newValueTextFieldAtIndex(index)
            newErrorTextFieldAtIndex(index)
        }
        let appendButton = newInsertButtonAtIndex(valueList.count)
        appendButton.setTitle("append", for: .normal)
        appendButton.accessibilityIdentifier = "appendButton"

        scrollViewContentChanged()
    }

    func scrollViewContentChanged() {
        guard let lastSubviewFrame = self.insertButtons.last?.frame else { return }
        scrollView.contentSize = CGSize(width: scrollView.bounds.size.width, height: lastSubviewFrame.size.height + lastSubviewFrame.origin.y)
    }

    @objc func infoPressed(_ sender: UIButton) {
        let alertController = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        let editTitleButton = UIAlertAction(title: "Edit Value Name", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let titlePrompt = UIAlertController(title: "Rename Value", message: nil, preferredStyle: .alert)
            var inputTextField: UITextField?
            titlePrompt.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
            titlePrompt.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                guard let self = self, let valueIndex = self.valueIndex else { return }
                let trimmed = inputTextField?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !trimmed.isEmpty else { return }
                self.valuesName = trimmed
                self.delegate?.valueNameChanged(trimmed, index: valueIndex)
                self.resetTitle()
            })
            titlePrompt.addTextField { textField in
                textField.placeholder = "Name"
                textField.text = self.valuesName
                inputTextField = textField
            }
            self.present(titlePrompt, animated: true, completion: nil)
        }
        let editUnitsButton = UIAlertAction(title: "Edit Units", style: .default) { [weak self] _ in
            self?.performSegue(withIdentifier: "Edit Units", sender: self)
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(editTitleButton)
        alertController.addAction(editUnitsButton)
        alertController.addAction(cancelAction)
        alertController.popoverPresentationController?.sourceView = sender
        present(alertController, animated: true, completion: nil)
    }

    @objc func insertButton(_ button: UIButton) {
        guard let insertionIndex = insertButtons.firstIndex(of: button),
              let lastVal = self.values?.last,
              let valueIndex = self.valueIndex else { return }
        let unitOfLast = lastVal.convertTo(currentConversion).u
        values?.insert(M(v: 0) * unitOfLast, at: insertionIndex)
        if let vals = values {
            delegate?.valuesChanged(vals, index: valueIndex)
        }

        let newValueField = newValueTextFieldAtIndex(insertionIndex)
        var frm = newValueField.frame
        frm.size.height = 0
        frm.origin.y -= self.insertButtonHeight
        newValueField.frame = frm

        let newErrorField = newErrorTextFieldAtIndex(insertionIndex)
        frm = newErrorField.frame
        frm.size.height = 0
        frm.origin.y -= self.insertButtonHeight
        newErrorField.frame = frm

        let newInsertButton = newInsertButtonAtIndex(insertionIndex)
        frm = newInsertButton.frame
        frm.size.height = 0
        newInsertButton.frame = frm

        newValueField.text = ""

        UIView.animate(withDuration: 0.4, animations: {
            var vFrm = newValueField.frame
            vFrm.size.height = self.fieldHeight
            vFrm.origin.y += self.insertButtonHeight
            newValueField.frame = vFrm

            var eFrm = newErrorField.frame
            eFrm.origin.y += self.insertButtonHeight
            eFrm.size.height = self.fieldHeight
            newErrorField.frame = eFrm

            var bFrm = newInsertButton.frame
            bFrm.size.height = self.insertButtonHeight
            newInsertButton.frame = bFrm

            for counter in (insertionIndex + 1)..<self.errorFields.count {
                let currentValueFrame = self.valueFields[counter].frame
                let currentErrorFrame = self.errorFields[counter].frame
                let currentInsertFrame = self.insertButtons[counter].frame
                self.valueFields[counter].frame = CGRect(x: currentValueFrame.origin.x, y: currentValueFrame.origin.y + self.layerHeight, width: currentValueFrame.size.width, height: currentValueFrame.size.height)
                self.errorFields[counter].frame = CGRect(x: currentErrorFrame.origin.x, y: currentErrorFrame.origin.y + self.layerHeight, width: currentErrorFrame.size.width, height: currentErrorFrame.size.height)
                self.insertButtons[counter].frame = CGRect(x: currentInsertFrame.origin.x, y: currentInsertFrame.origin.y + self.layerHeight, width: currentInsertFrame.size.width, height: currentInsertFrame.size.height)
            }
            let lastButtonIdx = self.errorFields.count
            if self.insertButtons.indices.contains(lastButtonIdx) {
                let currentInsertFrame = self.insertButtons[lastButtonIdx].frame
                self.insertButtons[lastButtonIdx].frame = CGRect(x: currentInsertFrame.origin.x, y: currentInsertFrame.origin.y + self.layerHeight, width: currentInsertFrame.size.width, height: currentInsertFrame.size.height)
            }
        }) { completed in
            if completed {
                self.scrollViewContentChanged()
                newValueField.becomeFirstResponder()
            }
        }
        self.scrollView.scrollRectToVisible(button.frame, animated: true)
    }

    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        guard let vals = values else { return true }
        if textField.isFirstResponder || vals.count <= 1 {
            return true
        }
        guard let indexToDelete = errorFields.firstIndex(of: textField),
              let valueIndex = self.valueIndex else { return true }

        // Remove from model and tracking arrays atomically to prevent index mismatch during animation
        values?.remove(at: indexToDelete)
        if let updated = values {
            delegate?.valuesChanged(updated, index: valueIndex)
        }

        let valueToRemove = self.valueFields.remove(at: indexToDelete)
        let errorToRemove = self.errorFields.remove(at: indexToDelete)
        let insertToRemove = self.insertButtons.remove(at: indexToDelete)

        NotificationCenter.default.removeObserver(self, name: UITextField.textDidEndEditingNotification, object: valueToRemove)
        NotificationCenter.default.removeObserver(self, name: UITextField.textDidEndEditingNotification, object: errorToRemove)

        if valueToRemove.isFirstResponder {
            let nextIdx = min(indexToDelete, self.valueFields.count - 1)
            if self.valueFields.indices.contains(nextIdx) {
                self.valueFields[nextIdx].becomeFirstResponder()
            }
        }

        errorToRemove.clearButtonMode = .never
        insertToRemove.setTitle("", for: .normal)

        UIView.animate(withDuration: 0.4, delay: 0, options: [], animations: {
            var valueFrame = valueToRemove.frame
            valueFrame.size.height = 0
            valueFrame.origin.y -= self.insertButtonHeight
            valueToRemove.frame = valueFrame

            var errorFrame = errorToRemove.frame
            errorFrame.origin.y -= self.insertButtonHeight
            errorFrame.size.height = 0
            errorToRemove.frame = errorFrame

            var insertFrame = insertToRemove.frame
            insertFrame.size.height = 0
            insertToRemove.frame = insertFrame

            for counter in indexToDelete..<self.errorFields.count {
                let currentValueFrame = self.valueFields[counter].frame
                let currentErrorFrame = self.errorFields[counter].frame
                let currentInsertFrame = self.insertButtons[counter].frame
                self.valueFields[counter].frame = CGRect(x: currentValueFrame.origin.x, y: currentValueFrame.origin.y - self.layerHeight, width: currentValueFrame.size.width, height: currentValueFrame.size.height)
                self.errorFields[counter].frame = CGRect(x: currentErrorFrame.origin.x, y: currentErrorFrame.origin.y - self.layerHeight, width: currentErrorFrame.size.width, height: currentErrorFrame.size.height)
                self.insertButtons[counter].frame = CGRect(x: currentInsertFrame.origin.x, y: currentInsertFrame.origin.y - self.layerHeight, width: currentInsertFrame.size.width, height: currentInsertFrame.size.height)
            }
            if let lastInsert = self.insertButtons.last {
                let currentInsertFrame = lastInsert.frame
                lastInsert.frame = CGRect(x: currentInsertFrame.origin.x, y: currentInsertFrame.origin.y - self.layerHeight, width: currentInsertFrame.size.width, height: currentInsertFrame.size.height)
            }
        }) { _ in
            valueToRemove.removeFromSuperview()
            errorToRemove.removeFromSuperview()
            insertToRemove.removeFromSuperview()
            self.scrollViewContentChanged()
        }

        if let lastFrame = self.insertButtons.last?.frame {
            var contentOffset = self.scrollView.contentOffset
            let contentHeight = lastFrame.size.height + lastFrame.origin.y
            let displayedContentHeight = contentHeight - contentOffset.y
            let distBetweenBottoms = self.scrollView.bounds.size.height - displayedContentHeight
            if contentOffset.y != self.initialContentOffsetY && distBetweenBottoms > 0 {
                contentOffset.y = max(self.initialContentOffsetY, contentOffset.y - distBetweenBottoms)
                self.scrollView.setContentOffset(contentOffset, animated: true)
            } else {
                self.scrollViewContentChanged()
            }
        }

        return false
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "Edit Units", let unitsEditor = segue.destination as? UnitsEditViewController {
            unitsEditor.conversion = currentConversion
            if let first = self.values?.first {
                unitsEditor.units = first.convertTo(currentConversion).u
            } else {
                unitsEditor.units = SpecificUnits()
            }
            unitsEditor.delegate = self
        }
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        self.scrollViewContentChanged()
    }

    func pickUnits(_ units: SpecificUnits, conversion: [UnitType: Unit]) {
        guard let vals = values, let first = vals.first, let valueIndex = valueIndex else { return }
        let currentUnits = first.convertTo(finalUnits).u
        finalUnits = conversion
        delegate?.finalUnitsChanged(conversion, index: valueIndex)

        var newValues = [M]()
        for m in vals {
            // Keep displayed numeric value unchanged when changing units
            newValues.append(m / currentUnits * units)
        }
        values = newValues
        delegate?.valuesChanged(newValues, index: valueIndex)

        self.resetTitle()
    }
}
