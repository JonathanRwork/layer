import Foundation
import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

class ImageBackgroundRemover {
    static func removeBackground(from image: UIImage) async -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        do {
            try handler.perform([request])
            guard let result = request.results?.first else { return nil }
            
            // Get the scaled mask as a CVPixelBuffer
            let maskBuffer = try result.generateScaledMaskForImage(forInstances: result.allInstances, from: handler)
            
            // Convert to CIImages
            let ciImage = CIImage(cgImage: cgImage)
            let maskCIImage = CIImage(cvPixelBuffer: maskBuffer)
            
            // Create the filter to blend with mask
            let filter = CIFilter.blendWithMask()
            filter.inputImage = ciImage
            filter.maskImage = maskCIImage
            filter.backgroundImage = CIImage.empty()
            
            guard let outputCIImage = filter.outputImage else { return nil }
            
            let context = CIContext()
            if let outputCGImage = context.createCGImage(outputCIImage, from: outputCIImage.extent) {
                // Ensure orientation is preserved
                return UIImage(cgImage: outputCGImage, scale: image.scale, orientation: image.imageOrientation)
            }
        } catch {
            #if DEBUG
            print("Background removal failed: \(error)")
            #endif
        }
        
        return nil
    }
}
