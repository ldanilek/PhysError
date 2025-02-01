//
//  DetailViewController.swift
//  PhysError
//
//  Created by Lee Danilek on 10/17/14.
//  Copyright (c) 2014 ShipShape. All rights reserved.
//

import UIKit
import CoreData

class DetailViewController: UITableViewController, UIActionSheetDelegate, ValuesEditorDelegate, FormulaEditorDelegate {
    
    var project: Project? {
        didSet {
            // Update the view.
            self.configureView()
        }
    }
    
    var managedObjectContext: NSManagedObjectContext? = nil

    func configureView() {
        // Update the user interface for the detail item.
        if let detail: Project = self.project {
            self.title = detail.name
            self.tableView.reloadData()
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.window?.backgroundColor=UIColor.whiteColor()
        // Do any additional setup after loading the view, typically from a nib.
        self.configureView()
        self.clearsSelectionOnViewWillAppear = true
        
        let infoButton = UIButton.buttonWithType(UIButtonType.InfoLight) as UIButton
        infoButton.addTarget(self, action: "infoPressed:", forControlEvents: UIControlEvents.TouchUpInside)
        let editProjectButton = UIBarButtonItem(customView: infoButton);
        
        self.toolbarItems = [editProjectButton, UIBarButtonItem(barButtonSystemItem: UIBarButtonSystemItem.FlexibleSpace, target: nil, action: nil), self.editButtonItem()]
        
        self.navigationController?.setToolbarHidden(false, animated: false)
        
        let addButton = UIBarButtonItem(barButtonSystemItem: .Add, target: self, action: "insertNewObject:")
        self.navigationItem.rightBarButtonItem = addButton
    }
    
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setToolbarHidden(false, animated: true)
        self.tableView.reloadData()
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func configureCell(cell: UITableViewCell, atIndexPath indexPath: NSIndexPath) {
        if project==nil {
            return
        }
        let physicalValue = self.project!.values[indexPath.row]
        cell.textLabel.text = physicalValue.summary(calc: self.project?.calculator)
    }
    
    // MARK: - Table View
    
    override func numberOfSectionsInTableView(tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.project?.values.count ?? 0
    }
    
    override func tableView(tableView: UITableView, cellForRowAtIndexPath indexPath: NSIndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCellWithIdentifier("ValueCell", forIndexPath: indexPath) as UITableViewCell
        self.configureCell(cell, atIndexPath: indexPath)
        return cell
    }
    
    override func tableView(tableView: UITableView, canEditRowAtIndexPath indexPath: NSIndexPath) -> Bool {
        // Return false if you do not want the specified item to be editable.
        return true
    }
    
    override func tableView(tableView: UITableView, commitEditingStyle editingStyle: UITableViewCellEditingStyle, forRowAtIndexPath indexPath: NSIndexPath) {
        if editingStyle == .Delete {
            self.project?.removeValueAtIndex(indexPath.row)
            tableView.deleteRowsAtIndexPaths([indexPath], withRowAnimation: .Fade)
            self.projectChanged()
        }
    }
    
    //call this immediately after the row has been added to the model.
    func appendRow() {
        if project==nil {
            return
        }
        tableView.insertRowsAtIndexPaths([NSIndexPath(forRow: (self.project?.values.count ?? 0)-1, inSection: 0)], withRowAnimation: .Fade)
        self.projectChanged()
    }
    
    func projectChanged() {
        project?.dateEdited = NSDate()
        var error: NSError? = nil
        if !self.managedObjectContext!.save(&error) {
            // Replace this implementation with code to handle the error appropriately.
            // abort() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            println("Unresolved error \(error), \(error!.userInfo)")
            abort()
        }
    }
    
    func insertNewObject(sender: UIBarButtonItem) {
        if project==nil {
            return
        }
        var alertController = UIAlertController(title: nil, message: nil, preferredStyle: UIAlertControllerStyle.ActionSheet)
        let defaultAction = UIAlertAction(title: "Cancel", style: .Cancel, handler: nil)
        func valuesHandler(UIAlertAction!) {
            self.project?.newValues()
            self.appendRow()
        }
        func formulaHandler(UIAlertAction!) {
            self.project?.newFormula()
            self.appendRow()
        }
        let newValue = UIAlertAction(title: "Measured Value(s)", style: UIAlertActionStyle.Default, handler: valuesHandler)
        let newFormula = UIAlertAction(title: "Formula", style: UIAlertActionStyle.Default, formulaHandler)
        alertController.addAction(newValue);
        alertController.addAction(newFormula);
        alertController.addAction(defaultAction)
        alertController.popoverPresentationController?.barButtonItem = sender
        presentViewController(alertController, animated: true, completion: nil)
    }
    
    func infoPressed(sender: UIButton) {
        if project==nil {
            return
        }
        var dateFormatter = NSDateFormatter()
        dateFormatter.locale=NSLocale.autoupdatingCurrentLocale()
        dateFormatter.timeStyle=NSDateFormatterStyle.NoStyle
        dateFormatter.dateStyle=NSDateFormatterStyle.MediumStyle
        dateFormatter.doesRelativeDateFormatting=true
        var alertController = UIAlertController(title: "\(project!.name) created \(dateFormatter.stringFromDate(project!.dateCreated))", message: nil, preferredStyle: UIAlertControllerStyle.ActionSheet)
        let defaultAction = UIAlertAction(title: "Cancel", style: .Cancel, handler: nil)
        func editTitleHandler(UIAlertAction!) {
            var titlePrompt = UIAlertController(title: "Rename Project", message: nil, preferredStyle: UIAlertControllerStyle.Alert)
            var inputTextField: UITextField?
            func setTitleHandler(prompt: UIAlertAction!) {
                self.project?.name = inputTextField!.text
                self.title = inputTextField!.text
                projectChanged()
            }
            titlePrompt.addAction(UIAlertAction(title: "Cancel", style: UIAlertActionStyle.Default, handler: nil))
            titlePrompt.addAction(UIAlertAction(title: "OK", style: UIAlertActionStyle.Default, handler: setTitleHandler))
            titlePrompt.addTextFieldWithConfigurationHandler({(textField: UITextField!) in
                textField.placeholder = "Name"
                inputTextField = textField
            })
            presentViewController(titlePrompt, animated: false, completion: nil)
        }
        let editTitleButton = UIAlertAction(title: "Edit Project Name", style: UIAlertActionStyle.Default, handler: editTitleHandler)
        alertController.addAction(editTitleButton);
        alertController.addAction(defaultAction)
        alertController.popoverPresentationController?.sourceView=sender
        presentViewController(alertController, animated: true, completion: nil)
    }
    
    override func tableView(tableView: UITableView, didSelectRowAtIndexPath indexPath: NSIndexPath) {
        if project!.values[indexPath.row].formula == nil {
            performSegueWithIdentifier("Edit Values", sender: indexPath)
        } else {
            performSegueWithIdentifier("Edit Formula", sender: indexPath)
        }
        
    }
    
    override func prepareForSegue(segue: UIStoryboardSegue, sender: AnyObject?) {
        
        if segue.identifier=="Edit Values" {
            var index = (sender! as NSIndexPath).row
            var dest = segue.destinationViewController as ValuesEditViewController
            dest.values = project?.values[index].values
            dest.valueIndex = index
            dest.finalUnits = project?.values[index].finalUnits
            dest.delegate = self
            dest.valuesName = project?.values[index].name
        } else if segue.identifier=="Edit Formula" {
            var index = (sender! as NSIndexPath).row
            var dest = segue.destinationViewController as FormulaEditViewController
            dest.formula = project?.values[index].formula
            dest.formulaIndex = index
            dest.delegate = self
            dest.formulaName = project?.values[index].name
        }
    }
    
    func formulaChanged(formula: String, index: Int) {
        self.project?.setFormula(formula, atIndex:index)
        self.projectChanged()
    }
    
    func valuesChanged(values: [M], index: Int) {
        self.project?.setValues(values, atIndex: index)
        self.projectChanged()
    }
    
    func finalUnitsChanged(fUnits: [UnitType : Unit], index: Int) {
        self.project?.setFinalUnits(fUnits, atIndex: index)
        self.projectChanged()
    }
    
    func valueNameChanged(newName: String, index: Int) {
        self.project?.setName(newName, atIndex: index)
        self.projectChanged()
    }
    
    var calculator: Calculator? {
        return self.project?.calculator
    }
}

