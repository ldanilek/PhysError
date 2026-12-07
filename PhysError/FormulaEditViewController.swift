//
//  FormulaEditViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import Foundation
import UIKit

protocol FormulaEditorDelegate: AnyObject {
    func formulaChanged(_ formula: String, index: Int)
    func valueNameChanged(_ newName: String, index: Int)
    var calculator: Calculator? { get }
}

class FormulaEditViewController: UIViewController, UIScrollViewDelegate, UITextFieldDelegate {
    var formulaIndex: Int?
    var formulaName: String!
    var formula: String?
    var scrollView: UIScrollView!
    weak var delegate: FormulaEditorDelegate?
    var formulaTextField: UITextField?
    var outputLabels: [UILabel] = []

    let formulaHeight: CGFloat = 40
    let calculatedValueHeight: CGFloat = 30
    let proportionError: CGFloat = 0.3

    var keyboardHeight: CGFloat = 0
    private var keyboardObservers: [NSObjectProtocol] = []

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
        infoButton.accessibilityIdentifier = "formulaInfoButton"
        let editValuesButton = UIBarButtonItem(customView: infoButton)
        self.navigationItem.rightBarButtonItem = editValuesButton

        scrollView = UIScrollView(frame: self.view.bounds)
        scrollView.backgroundColor = .systemBackground
        scrollView.delegate = self
        self.view.addSubview(scrollView)

        let textField = UITextField(frame: CGRect(x: 0, y: 0, width: self.view.bounds.size.width, height: self.formulaHeight))
        textField.text = formula
        textField.placeholder = "Enter formula (e.g. 2*x + 1)"
        textField.borderStyle = .bezel
        textField.autocorrectionType = .no
        textField.clearButtonMode = .always
        textField.autocapitalizationType = .none
        textField.returnKeyType = .done
        textField.delegate = self
        textField.textColor = .label
        textField.backgroundColor = .secondarySystemBackground
        textField.accessibilityIdentifier = "formulaTextField"
        NotificationCenter.default.addObserver(self, selector: #selector(formulaChanged), name: UITextField.textDidChangeNotification, object: textField)
        self.view.addSubview(textField)
        self.formulaTextField = textField

        let showObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self = self,
                  let keyboardFrame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            self.keyboardHeight = keyboardFrame.size.height
            self.layoutSubviewsFrames()
        }

        let changeObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillChangeFrameNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self = self,
                  let keyboardFrame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            self.keyboardHeight = keyboardFrame.size.height
            self.layoutSubviewsFrames()
        }

        let hideObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.keyboardHeight = 0
            self.layoutSubviewsFrames()
        }

        keyboardObservers = [showObserver, changeObserver, hideObserver]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setToolbarHidden(true, animated: true)
        self.resetTitle()
        self.resetOutputLabels()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        self.layoutSubviewsFrames()
    }

    func layoutSubviewsFrames() {
        guard let scrollView = self.scrollView else { return }
        let topY = self.view.safeAreaInsets.top
        self.formulaTextField?.frame = CGRect(x: 0, y: topY, width: self.view.bounds.size.width, height: self.formulaHeight)
        let scrollY = topY + self.formulaHeight
        let scrollHeight = max(0, self.view.bounds.size.height - scrollY - self.keyboardHeight)
        scrollView.frame = CGRect(x: 5, y: scrollY, width: max(0, self.view.bounds.size.width - 10), height: scrollHeight)
    }

    func resetOutputLabels() {
        guard let scrollView = self.scrollView else { return }
        for prevOutput in outputLabels {
            UIView.animate(withDuration: 0.25, animations: {
                prevOutput.alpha = 0
            }, completion: { _ in
                prevOutput.removeFromSuperview()
            })
        }
        outputLabels = []

        guard let index = formulaIndex,
              let outputs = self.delegate?.calculator?.outputs(atIndex: index) else { return }

        for (labelIndex, output) in outputs.enumerated() {
            let label = UILabel(frame: CGRect(
                x: 0,
                y: 5.0 + self.calculatedValueHeight * CGFloat(labelIndex),
                width: max(200, scrollView.bounds.size.width),
                height: self.calculatedValueHeight
            ))
            label.text = "\(output)"
            label.textColor = .label
            label.accessibilityIdentifier = "formulaOutput_\(labelIndex)"
            label.alpha = 0
            UIView.animate(withDuration: 0.25) {
                label.alpha = 1
            }
            scrollView.addSubview(label)
            scrollView.contentSize = CGSize(width: scrollView.bounds.size.width, height: label.frame.maxY + 5)
            outputLabels.append(label)
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    @objc func formulaChanged() {
        guard let text = self.formulaTextField?.text, let index = self.formulaIndex else { return }
        self.formula = text
        self.delegate?.formulaChanged(text, index: index)
        self.resetOutputLabels()
    }

    func resetTitle() {
        self.title = self.formulaName
    }

    @objc func infoPressed(_ sender: UIButton) {
        let alertController = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        let editTitleButton = UIAlertAction(title: "Edit Formula Name", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let titlePrompt = UIAlertController(title: "Rename Formula", message: nil, preferredStyle: .alert)
            var inputTextField: UITextField?
            titlePrompt.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
            titlePrompt.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                guard let self = self, let formulaIndex = self.formulaIndex else { return }
                let trimmed = inputTextField?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !trimmed.isEmpty else { return }
                self.formulaName = trimmed
                self.delegate?.valueNameChanged(trimmed, index: formulaIndex)
                self.resetTitle()
            })
            titlePrompt.addTextField { textField in
                textField.placeholder = "Name"
                textField.text = self.formulaName
                inputTextField = textField
            }
            self.present(titlePrompt, animated: true, completion: nil)
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(editTitleButton)
        alertController.addAction(cancelAction)
        alertController.popoverPresentationController?.sourceView = sender
        present(alertController, animated: true, completion: nil)
    }
}
