import Foundation
import CryptoKit
import ImageIO

struct NoMetadata: LocalizedError {
    var errorDescription: String? { "Required image metadata unavailable" }
}
func evidence(_ item: Entry, _ mode: Mode) throws -> Data {
    guard try Stamp(item.path) == item.stamp else { throw Issue("Changed before reading") }
    let url = URL(fileURLWithPath:item.path,isDirectory:false)
    if mode == .metadata {
        return try autoreleasepool {
            guard let image = CGImageSourceCreateWithURL(url as CFURL,nil),
                  let fields = CGImageSourceCopyPropertiesAtIndex(image,0,nil) as? [String:Any],
                  let exif = fields[kCGImagePropertyExifDictionary as String] as? [String:Any],
                  let time = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String,
                  let tiff = fields[kCGImagePropertyTIFFDictionary as String] as? [String:Any],
                  let model = tiff[kCGImagePropertyTIFFModel as String] as? String,
                  let w = fields[kCGImagePropertyPixelWidth as String] as? Int,
                  let h = fields[kCGImagePropertyPixelHeight as String] as? Int,
                  !time.isEmpty, !model.isEmpty else { throw NoMetadata() }
            return try JSONEncoder().encode([time,model,String(w),String(h)])
        }
    }
    let fd = open(item.path,O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
    guard fd >= 0 else { throw Issue(String(cString:strerror(errno))) }
    let handle = FileHandle(fileDescriptor:fd,closeOnDealloc:true)
    defer { try? handle.close() }
    var hash = SHA256(), total: Int64 = 0
    while true {
        try Task.checkCancellation()
        guard let data = try autoreleasepool(invoking:{ try handle.read(upToCount:1048576) }), !data.isEmpty else { break }
        total += Int64(data.count)
        guard total <= item.size else { throw Issue("File grew") }
        hash.update(data:data)
    }
    guard total == item.size, try Stamp(item.path) == item.stamp else { throw Issue("Changed while hashing") }
    return Data(hash.finalize())
}
