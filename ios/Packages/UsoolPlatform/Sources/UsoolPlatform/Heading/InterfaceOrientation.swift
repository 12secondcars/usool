import CoreLocation
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// The interface orientation of the window scene showing the compass, without UIKit in the signature, so the
/// mapping below is tested on any platform. `UsoolFeatures` passes the scene's orientation on every change.
public enum InterfaceOrientation: Hashable, Sendable, CaseIterable {
    case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight

    /// The `CLLocationManager.headingOrientation` that makes "ahead" the top of the screen (CLAUDE.md "Compass").
    ///
    /// `CLDeviceOrientation` is a device orientation, and UIKit defines interface landscape left as device
    /// landscape right and the other way round ("rotating the device to the left requires rotating the content to
    /// the right", UIOrientation.h). Nil for `unknown`: Core Location ignores unknown anyway, and the current
    /// reference is kept.
    public var headingOrientation: CLDeviceOrientation? {
        switch self {
        case .unknown: nil
        case .portrait: .portrait
        case .portraitUpsideDown: .portraitUpsideDown
        case .landscapeLeft: .landscapeRight
        case .landscapeRight: .landscapeLeft
        }
    }
}

#if canImport(UIKit)
extension InterfaceOrientation {
    /// From UIKit's `UIWindowScene.effectiveGeometry.interfaceOrientation`.
    public init(_ orientation: UIInterfaceOrientation) {
        switch orientation {
        case .portrait: self = .portrait
        case .portraitUpsideDown: self = .portraitUpsideDown
        case .landscapeLeft: self = .landscapeLeft
        case .landscapeRight: self = .landscapeRight
        case .unknown: self = .unknown
        @unknown default: self = .unknown
        }
    }
}
#endif
