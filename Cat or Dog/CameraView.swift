//
//  CameraView.swift
//  Cat or Dog
//
//  Created by Luís Cruz on 21/11/25.
//

import SwiftUI
import Foundation
import UIKit

// extend UIViewControllerRepresentable to implement custom UIKit components in SwiftUI
struct CameraView: UIViewControllerRepresentable {
	@Binding var image: UIImage?
	@Environment(\.presentationMode) var presentationMode  // ensure proper behavior when dismissing view
	
	func makeUIViewController(context: Context) -> UIImagePickerController {
		let picker = UIImagePickerController()  // create camera picker
		picker.delegate = context.coordinator  // set coordinator as delegate
		picker.sourceType = .camera  // set source of picker as camera
		
		return picker
	}
	
	func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
		// no updates
	}
	
	func makeCoordinator() -> Coordinator {
		return Coordinator(self)
	}
	
	class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
		let parent: CameraView
		
		init(_ parent: CameraView) {
			self.parent = parent  // parent refers o CameraView
		}
		
		func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
			if let image = info[.originalImage] as? UIImage {
				parent.image = image  // parent.image is CameraView.image, which in turn will bind to ContentView image
			}
			
			parent.presentationMode.wrappedValue.dismiss()
		}
		
		func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
			parent.presentationMode.wrappedValue.dismiss()
		}
	}
}

//#Preview {
//    CameraView()
//}
