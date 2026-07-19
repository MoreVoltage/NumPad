//
//  TableViewController.swift
//  NumPad
//
//  Created by Lasha Efremidze on 3/19/17.
//  Copyright © 2017 MoreVoltage. All rights reserved.
//

import UIKit

class TableViewController: UITableViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.tableView.rowHeight = UITableView.automaticDimension
        self.tableView.estimatedRowHeight = 44
        // Self-size section footers — with a fixed height the explainer footers (Keyboard
        // Height's floating-keyboard note, Snippets' empty-state prompt) get measured for one
        // line and truncate to "…". Headers are left on the default metrics deliberately:
        // plain-style floating headers with an automatic height render a phantom gap for
        // title-less sections.
        self.tableView.sectionFooterHeight = UITableView.automaticDimension
        self.tableView.estimatedSectionFooterHeight = 28
        self.tableView.tableHeaderView = UIView()
        self.tableView.tableFooterView = UIView()
        self.tableView.showsVerticalScrollIndicator = false
    }

}

extension TableViewController {

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cell.separatorInset.left = 54
        cell.preservesSuperviewLayoutMargins = false
        cell.layoutMargins = .zero
    }

    // Plain-style footer labels default to a single truncating line, and the default footer is
    // measured BEFORE willDisplay can relax numberOfLines — so explainer copy ended in "…".
    // Providing the footer view ourselves (multi-line from the start) lets the automatic
    // section-footer height above measure the full wrapped text. Screens keep using plain
    // `titleForFooterInSection`; this adapter picks the title up transparently.
    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        guard let title = self.tableView(tableView, titleForFooterInSection: section), !title.isEmpty else { return nil }
        let view = UITableViewHeaderFooterView()
        var config = UIListContentConfiguration.groupedFooter()
        config.text = title
        config.textProperties.numberOfLines = 0
        view.contentConfiguration = config
        return view
    }

}
