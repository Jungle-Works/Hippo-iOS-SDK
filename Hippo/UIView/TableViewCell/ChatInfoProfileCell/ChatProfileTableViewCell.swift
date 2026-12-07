//
//  ChatProfileTableViewCell.swift
//  Fugu
//
//  Created by clickpass on 10/10/17.
//  Copyright © 2017 Socomo Technologies Private Limited. All rights reserved.
//

import UIKit
protocol ChatProfileCellDelegate: AnyObject {
    func editProfileButtonClicked()
}
class ChatProfileTableViewCell: UITableViewCell {

    @IBOutlet weak var statusImageView: UIImageView!
    @IBOutlet weak var containerViewForStatus: UIView!
    @IBOutlet weak var userLocationTextView: UITextView!
    @IBOutlet weak var userNumberTextView: UITextView!
    @IBOutlet weak var userEmailTextView: UITextView!
    @IBOutlet weak var userImage: UIImageView!
    @IBOutlet weak var lastActiveTimeLabel: UILabel!
    @IBOutlet weak var userNameLabel: UILabel!
    @IBOutlet weak var view_Email : UIView!
    @IBOutlet weak var view_Phone : UIView!
    @IBOutlet weak var view_Location : UIView!
    
    weak var delegate: ChatProfileCellDelegate?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        userEmailTextView.textContainer.maximumNumberOfLines = 1
        setFonts()
    }
    
    func setupCell(with data: ChatDetail) {
        userNameLabel.text = data.customerName.isEmpty ? "NA" : data.customerName
        view_Location.isHidden = true
        userEmailTextView.text = data.customerEmail.isEmpty ? "NA" : data.customerEmail
        userNumberTextView.text = data.customerContactNumber.isEmpty ? "NA" : data.customerContactNumber
        let hideCustomerData = (BussinessProperty.current.shouldHideCustomerData ?? false) && HippoConfig.shared.agentDetail?.agentUserType == .agent
        view_Email.isHidden = hideCustomerData || !HippoConfig.shared.showUserInfoEmail
        view_Phone.isHidden = hideCustomerData || !HippoConfig.shared.showUserInfoMobile
        setNameSectionVisible(HippoConfig.shared.showUserInfoName)
    }

    // The name/picture area isn't in a stack view, so when it's hidden the details area
    // (email/phone) is pinned to the top of the card instead of below the name area.
    private var detailsView: UIView? { return view_Email.superview?.superview }

    private lazy var detailsTopToNameConstraint: NSLayoutConstraint? = {
        guard let details = detailsView, let card = details.superview else { return nil }
        return card.constraints.first { ($0.firstItem as? UIView) === details && $0.firstAttribute == .top }
    }()

    private lazy var detailsTopToCardConstraint: NSLayoutConstraint? = {
        guard let details = detailsView, let card = details.superview else { return nil }
        return details.topAnchor.constraint(equalTo: card.topAnchor, constant: 8)
    }()

    private func setNameSectionVisible(_ visible: Bool) {
        userNameLabel.superview?.isHidden = !visible
        if visible {
            detailsTopToCardConstraint?.isActive = false
            detailsTopToNameConstraint?.isActive = true
        } else {
            detailsTopToNameConstraint?.isActive = false
            detailsTopToCardConstraint?.isActive = true
        }
    }
    
    func setFonts(){
        userLocationTextView.font = UIFont.regular(ofSize: 16.0)
        userNumberTextView.font = UIFont.regular(ofSize: 16.0)
        userEmailTextView.font = UIFont.regular(ofSize: 16.0)
        //lastActiveTimeLabel.font = UIFont.regular(ofSize: 15.0)
        userNameLabel.font = UIFont.bold(ofSize: 22.0)
    }
    
}

