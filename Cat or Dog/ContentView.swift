//
//  ContentView.swift
//  Cat or Dog
//
//  Created by Luís Cruz on 20/11/25.
//

import SwiftUI
import SwiftData
import PhotosUI

struct ContentView: View {
	@Environment(\.modelContext) private var modelContext
	@Query private var items: [Item]
	
	@State private var selectedItem: PhotosPickerItem?  // stores selected photo item
	@State private var selectedImage: UIImage?  // stores loaded photo image
	@State private var showingCamera: Bool = false
	
	@State private var modelLoadingError: Bool = false
	@State private var modelOutput: (predictedClass: Int, proba: Double)?
	
	var body: some View {
		NavigationView {
			VStack {
				Text("Cat or Dog?")
					.font(.largeTitle).bold()
					.padding()
				
				Spacer()
				
				if let selectedImage {
					if modelLoadingError {
						Text("Error loading model")
					} else if let modelOutput {
						let predictedClass = CatsAndDogsClassifierWrapper.Classes(label: modelOutput.predictedClass)?.rawValue ?? "Unknown"
						
						Text("Predicted class \(predictedClass) with \((modelOutput.proba * 100).formatted())% confidence")
					}
					
					Image(uiImage: selectedImage)
						.resizable()
						.scaledToFit()
						.padding()
						.cornerRadius(25)
						.frame(height: 300)
					
					Button("Dismiss", action: {
						self.selectedImage = nil
						self.modelOutput = nil
						self.modelLoadingError = false
						self.selectedItem = nil
					})
					.font(.headline)
					.padding()
					.padding(.bottom, 20)
					
				} else {
					Text("No image selected yet")
						.padding()
				}
				
				PhotosPicker(
					selection: $selectedItem,
					matching: .images,
					photoLibrary: .shared()
				) {
					Text("Choose Photo")
						.font(.headline)
						.padding()
				}
				
				Button("Open Camera", action: {
					showingCamera = true
				})
				.font(.headline)
				.padding()
				.sheet(isPresented: $showingCamera) {
					CameraView(image: $selectedImage)
				}
				
				Spacer()
			}
			.onChange(of: selectedItem) { oldItem, newItem in
				if let newItem = newItem {
					Task {
						if let data = try? await newItem.loadTransferable(type: Data.self), let image = UIImage(data: data) {
							selectedImage = image
						}
					}
				}
			}
			.onChange(of: selectedImage) {
				if let image = selectedImage {
					inference(selectedImage: image)
				}
			}
		}
	}
	
	func inference(selectedImage: UIImage) {
		do {
			let model = try CatsAndDogsClassifierWrapper(input: selectedImage)
			let res = try model.runInference()
			print(res)
			modelOutput = res
			
		} catch let error {
			print(error)
			modelLoadingError = true
		}
		
	}
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
