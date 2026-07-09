import UIKit

extension UIImage {
    func resized(toMaxDimension maxDimension: CGFloat) -> UIImage {
        let size = self.size
        let aspectRatio = size.width / size.height
        var newSize: CGSize
        
        if size.width > size.height {
            let width = min(size.width, maxDimension)
            newSize = CGSize(width: width, height: width / aspectRatio)
        } else {
            let height = min(size.height, maxDimension)
            newSize = CGSize(width: height * aspectRatio, height: height)
        }
        
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
