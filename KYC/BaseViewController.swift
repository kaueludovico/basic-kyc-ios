//
//  BaseViewController.swift
//  KYC
//
//  Created by Kaue Ludovico on 03/12/25.
//

import UIKit

class BaseViewController<T: UIView>: UIViewController {
    
    public var customView: T!
    
    override func loadView() {
        customView = T()
        view = customView
    }
}
