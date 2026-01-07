//
//  CameraView.swift
//  KYC
//
//  Created by Kaue Ludovico on 03/12/25.
//

import UIKit
import ARKit
import AVFoundation

class CameraView: UIView {
    
    // MARK: - ARKit
    private var arView: ARSCNView?
    private var arSession: ARSession?
    
    // MARK: - Vision (AVCapture)
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    // MARK: - View properties
    
    private let faceFrameView: UIView = {
        let view = UIView()
        view.layer.borderWidth = 4
        view.layer.borderColor = UIColor.systemBlue.cgColor
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        return view
    }()
    
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        clipsToBounds = true
        addSubview(faceFrameView)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - ARKIT PREVIEW
    func setupARKit(sessionDelegate: ARSessionDelegate) {
        // Evitar recriar caso já exista
        if arView != nil { return }
        
        let view = ARSCNView(frame: bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.backgroundColor = .black
        
        let session = ARSession()
        session.delegate = sessionDelegate
        
        view.session = session
        
        arView = view
        arSession = session
        
        addSubview(view)
    }
    
    func startARKit() {
        guard ARFaceTrackingConfiguration.isSupported else { return }
        
        let config = ARFaceTrackingConfiguration()
        config.isLightEstimationEnabled = true
        
        arSession?.run(config, options: [.resetTracking, .removeExistingAnchors])
    }
    
    func getARSession() -> ARSession? {
        return arSession
    }
    
    // MARK: - CAMERA PREVIEW FOR VISION
    func attachCaptureSession(_ session: AVCaptureSession) {
        arView?.removeFromSuperview()
        arView = nil
        arSession = nil
        
        previewLayer?.removeFromSuperlayer()
        
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.frame = bounds
        layer.videoGravity = .resizeAspectFill
        
        previewLayer = layer
        self.layer.insertSublayer(layer, at: 0)
    }
    
    // MARK: - STOP EVERYTHING
    func stop() {
        arSession?.pause()
        previewLayer?.session?.stopRunning()
    }
    
    // MARK: - Layout (keep preview aligned)
    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
        arView?.frame = bounds
        
        let width = bounds.width * 0.75
        let height = width * 1.25
        
        faceFrameView.frame = CGRect(
            x: (bounds.width - width) / 2,
            y: (bounds.height - height) / 2,
            width: width,
            height: height
        )
        
        faceFrameView.layer.cornerRadius = height / 2
        
        let maskLayer = CAShapeLayer()
        let path = UIBezierPath(rect: bounds)
        
        let ovalPath = UIBezierPath(ovalIn: faceFrameView.frame)
        
        path.append(ovalPath)
        maskLayer.path = path.cgPath
        maskLayer.fillRule = .evenOdd
        
        layer.mask = maskLayer
    }
    
    func updateFaceFrameColor(_ color: UIColor) {
        faceFrameView.layer.borderColor = color.cgColor
    }
}
