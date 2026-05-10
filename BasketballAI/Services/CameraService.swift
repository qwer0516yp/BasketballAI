// CameraService.swift
// BasketballAI — AVFoundation camera pipeline

import AVFoundation
import UIKit
import Combine

// MARK: - Camera Service
final class CameraService: NSObject, ObservableObject {

    // MARK: Published state
    @Published var isRunning   = false
    @Published var isAuthorized = false
    @Published var error: CameraError?

    // MARK: AV objects
    let session = AVCaptureSession()
    private var videoOutput = AVCaptureVideoDataOutput()
    private var queue = DispatchQueue(label: "basketball.ai.camera", qos: .userInitiated)

    // MARK: Frame sink
    var frameHandler: ((CMSampleBuffer) -> Void)?

    // MARK: - Setup
    func configure() {
        checkPermission()
    }

    private func checkPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isAuthorized = true
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.isAuthorized = granted
                    if granted { self?.setupSession() }
                }
            }
        default:
            isAuthorized = false
            error = .unauthorized
        }
    }

    private func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .hd1280x720

        // Input — prefer back wide camera for full court view
        guard let device = bestCamera() else {
            error = .noCamera
            session.commitConfiguration()
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) { session.addInput(input) }
        } catch {
            self.error = .setupFailed(error.localizedDescription)
            session.commitConfiguration()
            return
        }

        // Output
        videoOutput.setSampleBufferDelegate(self, queue: queue)
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        videoOutput.connection(with: .video)?.videoOrientation = .portrait

        session.commitConfiguration()
    }

    private func bestCamera() -> AVCaptureDevice? {
        // Try ultra-wide for full court view, fall back to normal wide
        if let ultra = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
            return ultra
        }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    }

    // MARK: - Start / Stop
    func start() {
        guard !session.isRunning else { return }
        queue.async { [weak self] in
            self?.session.startRunning()
            DispatchQueue.main.async { self?.isRunning = true }
        }
    }

    func stop() {
        guard session.isRunning else { return }
        queue.async { [weak self] in
            self?.session.stopRunning()
            DispatchQueue.main.async { self?.isRunning = false }
        }
    }

    // MARK: - Torch
    func toggleTorch(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }

    // MARK: - Error
    enum CameraError: LocalizedError {
        case unauthorized
        case noCamera
        case setupFailed(String)

        var errorDescription: String? {
            switch self {
            case .unauthorized:        return "需要相机权限，请在设置中开启。"
            case .noCamera:            return "未找到可用相机。"
            case .setupFailed(let m):  return "相机初始化失败：\(m)"
            }
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        frameHandler?(sampleBuffer)
    }
}

// MARK: - Camera Preview (UIViewRepresentable helper)
import SwiftUI

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
