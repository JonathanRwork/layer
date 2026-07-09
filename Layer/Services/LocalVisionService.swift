import Foundation
import UIKit
import Vision

class LocalVisionService {
    static let shared = LocalVisionService()
    
    func classifyImage(_ image: UIImage) async -> String? {
        guard let cgImage = image.cgImage else { return nil }
        
        return await withCheckedContinuation { continuation in
            class ResumeTracker {
                private var isResumed = false
                private let lock = NSLock()
                private let continuation: CheckedContinuation<String?, Never>
                
                init(continuation: CheckedContinuation<String?, Never>) {
                    self.continuation = continuation
                }
                
                func resume(returning value: String?) {
                    lock.lock()
                    defer { lock.unlock() }
                    if !isResumed {
                        isResumed = true
                        continuation.resume(returning: value)
                    }
                }
            }
            
            let tracker = ResumeTracker(continuation: continuation)
            
            let request = VNClassifyImageRequest { request, error in
                guard let results = request.results as? [VNClassificationObservation],
                      let topResult = results.first(where: { $0.confidence > 0.3 }) else {
                    tracker.resume(returning: nil)
                    return
                }
                tracker.resume(returning: topResult.identifier)
            }
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    tracker.resume(returning: nil)
                }
            }
        }
    }
}
