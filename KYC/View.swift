//
//  View.swift
//  KYC
//
//  Created by Kaue Ludovico on 03/12/25.
//

import UIKit

class View: UIView {
    
    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.text = "KYC"
        label.textColor = .black
        label.textAlignment = .center
        return label
    }()
    
    lazy var verifyButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Verificar identidade", for: .normal)
        button.backgroundColor = .systemBlue
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 10
        return button
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        addViews()
        setupViews()
        setupConstraints()
    }
    
    required init?(coder: NSCoder) {
        fatalError("Não funciona")
    }
    
    func addViews() {
        addSubview(titleLabel)
        addSubview(verifyButton)
    }
    
    func setupViews() {
        
    }
    
    func setupConstraints() {
        titleLabel.topAnchor.constraint(equalTo: self.safeAreaLayoutGuide.topAnchor, constant: 20).isActive = true
        titleLabel.centerAnchor(x: self.centerXAnchor, y: nil)
        titleLabel.sizeItems(size: .init(width: 100, height: 30))
        
        verifyButton.centerAnchor(x: self.centerXAnchor, y: self.centerYAnchor)
        verifyButton.sizeItems(size: .init(width: 220, height: 48))
    }
}
