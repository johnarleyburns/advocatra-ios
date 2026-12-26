// SPDX-License-Identifier: AGPL-3.0-only
//
// Writes each PNG again without an alpha channel, which App Store Connect does
// not take. Runs on a Mac:  xcrun swift scripts/flatten-png.swift FILE...

import CoreGraphics
import Foundation
import ImageIO

struct Failure: Error, CustomStringConvertible { let description: String }

for path in CommandLine.arguments.dropFirst() {
    let url = URL(fileURLWithPath: path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
        let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw Failure(description: "Cannot read \(path)") }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let flat = context.makeImage(),
        let target = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
    else { throw Failure(description: "Cannot write \(path)") }
    CGImageDestinationAddImage(target, flat, nil)
    guard CGImageDestinationFinalize(target) else { throw Failure(description: "Cannot write \(path)") }
}
