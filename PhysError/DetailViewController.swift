//
//  DetailViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import UIKit
import CoreData

class DetailViewController: UITableViewController, ValuesEditorDelegate, FormulaEditorDelegate {

    var project: Project? {
        didSet {
            self.configureView()
        }
    }

    var managedObjectContext: NSManagedObjectContext?

    func configureView() {
        if let detail = self.project {
            self.title = detail.name
            if self.isViewLoaded {
                self.tableView.reloadData()
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.tableView.backgroundColor = .systemBackground
        self.tableView.accessibilityIdentifier = "valuesTableView"
        self.configureView()
        self.clearsSelectionOnViewWillAppear = true

        let infoButton = UIButton(type: .infoLight)
        infoButton.addTarget(self, action: #selector(infoPressed(_:)), for: .touchUpInside)
        infoButton.accessibilityIdentifier = "projectInfoButton"
        let editProjectButton = UIBarButtonItem(customView: infoButton)

        self.toolbarItems = [
            editProjectButton,
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            self.editButtonItem
        ]

        self.navigationController?.setToolbarHidden(false, animated: false)

        let addButton = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(insertNewObject(_:)))
        addButton.accessibilityIdentifier = "addValueButton"
        self.navigationItem.rightBarButtonItem = addButton
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setToolbarHidden(false, animated: true)
        self.tableView.reloadData()
    }

    func configureCell(_ cell: UITableViewCell, atIndexPath indexPath: IndexPath) {
        guard let project = self.project else { return }
        let values = project.values
        guard values.indices.contains(indexPath.row) else { return }
        let physicalValue = values[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = physicalValue.summary(calc: project.calculator)
        cell.contentConfiguration = config
    }

    // MARK: - Table View

    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.project?.values.count ?? 0
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ValueCell", for: indexPath)
        self.configureCell(cell, atIndexPath: indexPath)
        return cell
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return true
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            self.project?.removeValueAtIndex(indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .fade)
            self.projectChanged()
        }
    }

    // Call immediately after a row has been appended to the model.
    func appendRow() {
        guard let count = self.project?.values.count, count > 0 else { return }
        tableView.insertRows(at: [IndexPath(row: count - 1, section: 0)], with: .fade)
        self.projectChanged()
    }

    func projectChanged() {
        project?.dateEdited = Date()
        guard let moc = self.managedObjectContext else { return }
        do {
            try moc.save()
        } catch {
            let nserror = error as NSError
            NSLog("Unresolved error \(nserror), \(nserror.userInfo)")
        }
    }

    @objc func insertNewObject(_ sender: UIBarButtonItem) {
        guard project != nil else { return }
        let alertController = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        let newValue = UIAlertAction(title: "Measured Value(s)", style: .default) { [weak self] _ in
            self?.project?.newValues()
            self?.appendRow()
        }
        let newFormula = UIAlertAction(title: "Formula", style: .default) { [weak self] _ in
            self?.project?.newFormula()
            self?.appendRow()
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(newValue)
        alertController.addAction(newFormula)
        alertController.addAction(cancelAction)
        alertController.popoverPresentationController?.barButtonItem = sender
        present(alertController, animated: true, completion: nil)
    }

    @objc func infoPressed(_ sender: UIButton) {
        guard let project = self.project else { return }
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale.autoupdatingCurrent
        dateFormatter.timeStyle = .none
        dateFormatter.dateStyle = .medium
        dateFormatter.doesRelativeDateFormatting = true

        let alertController = UIAlertController(
            title: "\(project.name) created \(dateFormatter.string(from: project.dateCreated))",
            message: nil,
            preferredStyle: .actionSheet
        )
        let editTitleButton = UIAlertAction(title: "Edit Project Name", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let titlePrompt = UIAlertController(title: "Rename Project", message: nil, preferredStyle: .alert)
            var inputTextField: UITextField?
            titlePrompt.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
            titlePrompt.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                let trimmed = inputTextField?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !trimmed.isEmpty else { return }
                self?.project?.name = trimmed
                self?.title = trimmed
                self?.projectChanged()
            })
            titlePrompt.addTextField { textField in
                textField.placeholder = "Name"
                textField.text = self.project?.name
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

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let values = project?.values, values.indices.contains(indexPath.row) else { return }
        if values[indexPath.row].formula == nil {
            performSegue(withIdentifier: "Edit Values", sender: indexPath)
        } else {
            performSegue(withIdentifier: "Edit Formula", sender: indexPath)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let indexPath = sender as? IndexPath,
              let values = project?.values,
              values.indices.contains(indexPath.row) else { return }
        let index = indexPath.row
        let item = values[index]

        if segue.identifier == "Edit Values", let dest = segue.destination as? ValuesEditViewController {
            dest.values = item.values
            dest.valueIndex = index
            dest.finalUnits = item.finalUnits ?? [:]
            dest.delegate = self
            dest.valuesName = item.name
        } else if segue.identifier == "Edit Formula", let dest = segue.destination as? FormulaEditViewController {
            dest.formula = item.formula
            dest.formulaIndex = index
            dest.delegate = self
            dest.formulaName = item.name
        }
    }

    func formulaChanged(_ formula: String, index: Int) {
        self.project?.setFormula(formula, atIndex: index)
        self.projectChanged()
    }

    func valuesChanged(_ values: [M], index: Int) {
        self.project?.setValues(values, atIndex: index)
        self.projectChanged()
    }

    func finalUnitsChanged(_ fUnits: [UnitType: Unit], index: Int) {
        self.project?.setFinalUnits(fUnits, atIndex: index)
        self.projectChanged()
    }

    func valueNameChanged(_ newName: String, index: Int) {
        self.project?.setName(newName, atIndex: index)
        self.projectChanged()
    }

    var calculator: Calculator? {
        return self.project?.calculator
    }
}
