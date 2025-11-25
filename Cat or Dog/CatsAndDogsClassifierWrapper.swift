//
//  CatsAndDogsClassifierWrapper.swift
//  Cat or Dog
//
//  Created by Luís Cruz on 21/11/25.
//

import Foundation
import SwiftUI
import CoreML
import Vision

class CatsAndDogsClassifierWrapper {
	
	private var model: CatsAndDogsModel?
	private var inputImage: UIImage
	
	init(input: UIImage) throws {
		model = try CatsAndDogsModel()
		inputImage = input
	}
	
	enum ModelErrors: Error {
		case dataPreprocessingError
		case modelNotAvailable
	}
	
	enum Classes: String {
		case cat = "Cat"
		case dog = "Dog"

		init?(label: Int) {
			switch label {
			case 0: self = .cat
			case 1: self = .dog
			default: return nil    // if unexpected value
			}
		}
	}
	
	func preprocess(image: UIImage, size: CGSize = CGSize(width: 256, height: 256)) -> MLMultiArray? {
		
		// Resize to match the model input
		UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
		image.draw(in: CGRect(origin: .zero, size: size))
		let resized = UIGraphicsGetImageFromCurrentImageContext()
		UIGraphicsEndImageContext()

		guard let cgImage = resized?.cgImage else { return nil }

		// Create MLMultiArray: 1 × H × W
		let shape: [NSNumber] = [1, 1, size.height as NSNumber, size.width as NSNumber]
		guard let array = try? MLMultiArray(shape: shape, dataType: .float32) else {
			return nil
		}

		// Access pixel data
		guard let buffer = cgImage.dataProvider?.data, let ptr = CFDataGetBytePtr(buffer) else { return nil }

		let mean: Float = 0.4607
		let std: Float = 0.2192
		
		let width = Int(size.width)
		let height = Int(size.height)

		for y in 0..<height {
			for x in 0..<width {
				let pixelIndex = (y * cgImage.bytesPerRow) + x * 4
				let r = Float(ptr[pixelIndex])     // red channel

				// Convert to normalized grayscale like in PyTorch
				let pixel = ((r / 255.0) - mean) / std
				
				let index = y * width + x
				array[index] = NSNumber(value: pixel)
			}
		}

		print(array.shape)
		return array
	}
	
	func runInference() throws -> (predictedClass: Int, proba: Double) {
		let preprocessedData = preprocess(image: self.inputImage)
		
		guard let preprocessedData else {
			throw ModelErrors.dataPreprocessingError
		}
		
		guard let model else {
			throw ModelErrors.modelNotAvailable
		}
		
		let logits = try model.prediction(input: .init(input_1: preprocessedData)).var_57
		
		let probas = softmax(mlMultiArrayToDoubleArray(logits))
		
		self.model = nil
		
		return argmax(array: probas)
	}
	
	func softmax(_ values: [Double]) -> [Double] {
		let maxVal = values.max() ?? 0                      // improve numerical stability
		let expVals = values.map { exp($0 - maxVal) }       // exponentiate
		let sumExp = expVals.reduce(0, +)
		return expVals.map { $0 / sumExp }
	}
	
	func mlMultiArrayToDoubleArray(_ array: MLMultiArray) -> [Double] {
		return (0..<array.count).map { i in
			array[i].doubleValue
		}
	}
	
	func argmax(array: [Double]) -> (predictedClass: Int, proba: Double) {
		var max_i = -1
		var max_val = -1.0
		
		for i in (0..<array.count) {
			if array[i] > max_val {
				max_val = array[i]
				max_i = i
			}
		}
		
		return (predictedClass: max_i, proba: max_val)
	}
}
