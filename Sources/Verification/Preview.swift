import Foundation
import ImageIO

/// User-initiated review only. Never invoked by the verifier.
public func embeddedPreview(_ path: String) -> (CGImage?,String) {
    autoreleasepool { () -> (CGImage?,String) in
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil) else { return (nil,"") }
        let options: [CFString:Any] = [kCGImageSourceCreateThumbnailWithTransform:true,
           kCGImageSourceCreateThumbnailFromImageIfAbsent:false,kCGImageSourceThumbnailMaxPixelSize:1600,
           kCGImageSourceShouldCacheImmediately:true]
        let props = CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [String:Any]
        let exif = props?[kCGImagePropertyExifDictionary as String] as? [String:Any]
        return (CGImageSourceCreateThumbnailAtIndex(source,0,options as CFDictionary),
                exif?[kCGImagePropertyExifDateTimeOriginal as String] as? String ?? "")
    }
}
