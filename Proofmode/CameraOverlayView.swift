//
//  CameraOverlayView.swift
//  Proofmode
//
//  Created by N-Pex on 2023-01-16.
//

import UIKit

@IBDesignable
public class CameraOverlayView: UIView {
    
    // For some reason, hard to get auto layout to work on the overlay view. So we install and update constraints here instead!
    public override func layoutSubviews() {
        if let bounds = self.superview?.bounds {
            if let c = self.widthConstraint {
                c.constant = bounds.width
            } else {
                self.widthConstraint = NSLayoutConstraint(item: self, attribute: .width, relatedBy: .equal, toItem: nil, attribute: .width, multiplier: 1, constant: bounds.width)
                self.widthConstraint?.isActive = true
            }
            if let ch = self.heightConstraint {
                ch.constant = bounds.height
            } else {
                self.heightConstraint = NSLayoutConstraint(item: self, attribute: .height, relatedBy: .equal, toItem: nil, attribute: .height, multiplier: 1, constant: bounds.height)
                self.heightConstraint?.isActive = true
            }
        }
        super.layoutSubviews()
    }
    
    class func createInstance(cameraController: UIImagePickerController, onDone: @escaping () -> Void, onCancel: @escaping () -> Void) -> CameraOverlayView {
        let nib = UINib(nibName: String(describing: self), bundle: Bundle(for: self))
        let overlayView = nib.instantiate(withOwner: cameraController, options: nil).first as! CameraOverlayView
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        overlayView.cameraController = cameraController
        overlayView.onDone = onDone
        overlayView.onCancel = onCancel
        overlayView.setCameraMode(mode: cameraController.cameraCaptureMode)
        return overlayView
    }
    
    @IBOutlet weak var switchToVideoButton: UIButton!
    @IBOutlet weak var switchToPhotoButton: UIButton!
    @IBOutlet weak var switchDeviceButton: UIButton!
    
    @IBOutlet weak var cameraButton: UIButton!
    @IBOutlet weak var itemsBarButtonItem: UIBarButtonItem!
    @IBOutlet weak var doneBarButtonItem: UIBarButtonItem!
    
    var observer: NSKeyValueObservation? = nil

    var heightConstraint: NSLayoutConstraint?
    var widthConstraint: NSLayoutConstraint?
    
    var isRecording: Bool = false
    var onDone: (() -> Void)?
    var onCancel: (() -> Void)?
    
    var cameraController: UIImagePickerController? {
        didSet {
            if let cameraController = self.cameraController {
                self.observer = cameraController.observe(\.cameraCaptureMode, options: [.new, .initial]) { (picker, change) in
                    self.setCameraMode(mode: picker.cameraCaptureMode)
                }
            }
        }
    }
    
    func setCameraMode(mode: UIImagePickerController.CameraCaptureMode) {
        enableButtonIfCaptureModeAvailable(button: switchToPhotoButton, enable: mode != .photo, mode: .photo)
        enableButtonIfCaptureModeAvailable(button: switchToVideoButton, enable: mode != .video, mode: .video)
        updateCameraButton()
    }
    
    func enableButtonIfCaptureModeAvailable(button: UIButton, enable: Bool, mode: UIImagePickerController.CameraCaptureMode) {
        if enable, let device = cameraController?.cameraDevice {
            let supportedModes: [NSNumber] = UIImagePickerController.availableCaptureModes(for: device) ?? []
            button.isHidden = supportedModes.firstIndex(of: NSNumber(value: mode.rawValue)) == nil
        } else {
            button.isHidden = true
        }
    }
    
    func updateCameraButton() {
        guard let cameraController = cameraController else { return }
        if cameraController.cameraCaptureMode == .photo {
            cameraButton.setImage(UIImage(named: "ic_cam_shutter"), for: .normal)
        } else if cameraController.cameraCaptureMode == .video {
            cameraButton.setImage(UIImage(named: isRecording ? "ic_cam_recording" : "ic_cam_record"), for: .normal)
        }
    }
    
    public func updateItemCount(items: Int) {
        itemsBarButtonItem.title = "Items: \(items)"
        doneBarButtonItem.isEnabled = items > 0
    }
    
    @IBAction func didTapCameraButton(_ sender: Any) {
        guard let cameraController = cameraController else { return }
        if cameraController.cameraCaptureMode == .photo {
            cameraController.takePicture()
        } else if cameraController.cameraCaptureMode == .video {
            if self.isRecording {
                cameraController.stopVideoCapture()
                isRecording = false
            } else {
                isRecording = cameraController.startVideoCapture()
            }
            updateCameraButton()
        }
    }
    
    @IBAction func didTapSwitchToPhotoButton(_ sender: Any) {
        cameraController?.cameraCaptureMode = .photo
    }
    
    @IBAction func didTapSwitchToVideoButton(_ sender: Any) {
        cameraController?.cameraCaptureMode = .video
    }
    
    @IBAction func didTapSwitchDeviceButton(_ sender: Any) {
        guard let cameraController = cameraController else { return }
        let device = cameraController.cameraDevice
        if device == .front, UIImagePickerController.isCameraDeviceAvailable(.rear) {
            cameraController.cameraDevice = .rear
        } else if device == .rear, UIImagePickerController.isCameraDeviceAvailable(.front) {
            cameraController.cameraDevice = .front
        }
    }
    
    @IBAction func didTapCancel(_ sender: Any) {
        onCancel?()
    }
    
    @IBAction func didTapDone(_ sender: Any) {
        onDone?()
    }
}
