//
//  ViewController.swift
//  KYC
//
//  Created by Kaue Ludovico on 20/11/25.
//

import UIKit

class ViewController: BaseViewController<View> {

    override func viewDidLoad() {
        super.viewDidLoad()
        setupActions()
    }
    
    func setupActions() {
        customView.verifyButton.addTarget(self, action: #selector(didTapVerifyButton), for: .touchUpInside)
    }
    
    @objc func didTapVerifyButton() {
        let cameraViewController = CameraViewController()
        modalPresentationStyle = .fullScreen
        present(cameraViewController, animated: true)
    }
}

