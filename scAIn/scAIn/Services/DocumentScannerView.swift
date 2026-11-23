// DocumentScannerView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// VisionKit Document Camera Scanner View Wrapper

import SwiftUI
import VisionKit

#if canImport(VisionKit)
public struct DocumentScannerView: UIViewControllerRepresentable {
    public var onScanFinished: (Result<[UIImage], Error>) -> Void
    @Environment(\.dismiss) private var dismiss
    
    public init(onScanFinished: @escaping (Result<[UIImage], Error>) -> Void) {
        self.onScanFinished = onScanFinished
    }
    
    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }
    
    public func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }
    
    public func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}
    
    public class Coordinator: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScannerView
        
        init(parent: DocumentScannerView) {
            self.parent = parent
        }
        
        @MainActor
        public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for i in 0..<scan.pageCount {
                images.append(scan.imageOfPage(at: i))
            }
            parent.onScanFinished(.success(images))
            parent.dismiss()
        }
        
        @MainActor
        public func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }
        
        @MainActor
        public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.onScanFinished(.failure(error))
            parent.dismiss()
        }
    }
}
#endif
