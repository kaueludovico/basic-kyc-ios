import UIKit
import ARKit
import AVFoundation
import Vision

class CameraViewController: BaseViewController<CameraView> {

    // MARK: - Mode
    private var usesARKit: Bool {
        ARFaceTrackingConfiguration.isSupported
    }
    
    private var allowBlinkDetection = false

    // MARK: - ARKit
    private var arSession: ARSession?
    private var didBlinkAR = false

    // MARK: - Vision
    private var captureSession: AVCaptureSession!
    private var faceDetectionRequest: VNDetectFaceLandmarksRequest!
    private var didBlinkVision = false

    // EAR
    private var baselineEAR: CGFloat = 0
    private var baselineCaptured = false
    private var earWindow: [CGFloat] = []
    private let windowSize = 5
    private let blinkPersistFrames = 3
    private var consecutiveBelow = 0
    private var lastBlinkTime: Date?
    private let minBlinkInterval: TimeInterval = 0.6

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()

        if usesARKit {
            setupARFlow()
        } else {
            setupVisionFlow()
        }
    }

    // MARK: - ARKit Flow
    private func setupARFlow() {
        customView.setupARKit(sessionDelegate: self)
        arSession = customView.getARSession()
        customView.startARKit()
    }

    // MARK: - Vision Flow
    private func setupVisionFlow() {
        setupCamera()
        setupVision()
    }

    // MARK: - Vision (Requests)
    private func setupVision() {
        faceDetectionRequest = VNDetectFaceLandmarksRequest { [weak self] request, _ in
            guard let self = self else { return }
            guard let results = request.results as? [VNFaceObservation],
                  let face = results.first,
                  let landmarks = face.landmarks else { return }

            if self.isFaceAlignedVision(face) {
                DispatchQueue.main.async {
                    self.customView.updateFaceFrameColor(.systemGreen)
                    self.allowBlinkDetection = true
                }
            } else {
                DispatchQueue.main.async {
                    self.customView.updateFaceFrameColor(.systemBlue)
                    self.allowBlinkDetection = false
                }
                return
            }

            if self.allowBlinkDetection,
               self.isBlinkingVision(landmarks: landmarks, face: face) {

                DispatchQueue.main.async {
                    if !self.didBlinkVision {
                        self.didBlinkVision = true
                        self.showBlinkAlert()
                    }
                }
            }
        }
    }

    // MARK: - Vision Camera Setup
    private func setupCamera() {
        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: .front),
              let input = try? AVCaptureDeviceInput(device: device) else {

            print("Erro: câmera frontal não encontrada")
            return
        }

        captureSession.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(self,
                                       queue: DispatchQueue(label: "visionQueue"))
        captureSession.addOutput(output)

        // customView isolado na outra classe
        customView.attachCaptureSession(captureSession)

        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.startRunning()
        }
    }
    
    // MARK: - ARKit Blink Detection
    private func handleARFace(_ face: ARFaceAnchor) {
        // 1. Verificar alinhamento
        if isFaceAligned(face) {
            customView.updateFaceFrameColor(.systemGreen)
            allowBlinkDetection = true
        } else {
            customView.updateFaceFrameColor(.systemBlue)
            allowBlinkDetection = false
            return
        }
        
        // 2. Só detectar piscar se alinhado
        guard allowBlinkDetection else { return }
        
        let left = face.blendShapes[.eyeBlinkLeft]?.floatValue ?? 0
        let right = face.blendShapes[.eyeBlinkRight]?.floatValue ?? 0
        
        if left > 0.6 || right > 0.6 {
            showBlinkAlert()
        }
    }

    // MARK: - Vision Blink Detection (EAR)
    private func isBlinkingVision(landmarks: VNFaceLandmarks2D,
                                  face: VNFaceObservation) -> Bool {

        guard let left = landmarks.leftEye,
              let right = landmarks.rightEye else { return false }

        let leftRatio = eyeEAR(left.normalizedPoints)
        let rightRatio = eyeEAR(right.normalizedPoints)
        let currentEAR = (leftRatio + rightRatio) / 2

        // smoothing window
        earWindow.append(currentEAR)
        if earWindow.count > windowSize { earWindow.removeFirst() }
        let smoothEAR = earWindow.reduce(0, +) / CGFloat(earWindow.count)

        // first-time baseline
        if !baselineCaptured {
            baselineEAR = smoothEAR
            baselineCaptured = true
            print("📌 Baseline EAR Vision: \(baselineEAR)")
            return false
        }

        let thresholdFactor: CGFloat = 0.88

        if smoothEAR < baselineEAR * thresholdFactor {
            consecutiveBelow += 1
        } else {
            if consecutiveBelow >= blinkPersistFrames {
                if let last = lastBlinkTime,
                   Date().timeIntervalSince(last) < minBlinkInterval {
                } else {
                    lastBlinkTime = Date()
                    consecutiveBelow = 0
                    print("🔥 Blink Vision")
                    return true
                }
            }
            consecutiveBelow = 0
        }

        // slow baseline adaptation
        let alpha: CGFloat = 0.01
        baselineEAR = baselineEAR * (1 - alpha) + smoothEAR * alpha

        return false
    }

    private func eyeEAR(_ points: [CGPoint]) -> CGFloat {
        if points.count < 6 { return 1 }

        let p0 = points[1]
        let p3 = points[4]
        let p1 = points[0]
        let p4 = points[3]

        let v = hypot(p0.x - p3.x, p0.y - p3.y)
        let h = hypot(p1.x - p4.x, p1.y - p4.y)
        return h == 0 ? 1 : v / h
    }

    // MARK: - Alert
    private func showBlinkAlert() {
        let alert = UIAlertController(
            title: "Piscar Detectado",
            message: usesARKit ? "Detectado via ARKit" : "Detectado via Vision",
            preferredStyle: .alert
        )
        alert.addAction(.init(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    
    private func isFaceAligned(_ face: ARFaceAnchor) -> Bool {
        let yaw = abs(face.transform.columns.2.x)
        let pitch = abs(face.transform.columns.2.y)

        return yaw < 0.15 && pitch < 0.15
    }
    
    private func isFaceAlignedVision(_ face: VNFaceObservation) -> Bool {
        let box = face.boundingBox

        return box.width > 0.35 && box.height > 0.35 // próximo o suficiente
    }
}

// MARK: - ARKit Delegate
extension CameraViewController: ARSessionDelegate {
    func session(_ session: ARSession,
                 didUpdate anchors: [ARAnchor]) {

        for a in anchors {
            if let face = a as? ARFaceAnchor {
                handleARFace(face)
            }
        }
    }
}

// MARK: - Vision Delegate
extension CameraViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {

        guard !usesARKit else { return }
        guard let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixel,
            orientation: .leftMirrored
        )

        try? handler.perform([faceDetectionRequest])
    }
}
