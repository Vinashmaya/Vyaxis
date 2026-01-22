//
//  Font+Vyaxis.swift
//  Vyaxis
//
//  Custom font extensions for Vyaxis branding - Integral CF font family
//

import SwiftUI

extension Font {
    // MARK: - Primary Brand Fonts
    
    /// Bold - Primary brand headings
    static func vyaxisBrand(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-Bold", size: size)
    }
    
    /// DemiBold - Secondary headings and emphasis
    static func vyaxisDemiBold(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-DemiBold", size: size)
    }
    
    /// Regular - Body text when brand font is desired
    static func vyaxisRegular(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-Regular", size: size)
    }
    
    // MARK: - Oblique Variants
    
    /// ExtraBold Oblique - Strong emphasis
    static func vyaxisExtraBoldOblique(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-ExtraBoldOblique", size: size)
    }
    
    /// Medium Oblique - Subtle emphasis
    static func vyaxisMediumOblique(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-MediumOblique", size: size)
    }
    
    /// Regular Oblique - Italic style
    static func vyaxisRegularOblique(size: CGFloat) -> Font {
        return Font.custom("IntegralCF-RegularOblique", size: size)
    }
    
    // MARK: - Convenience Aliases
    
    /// Alias for medium weight (uses DemiBold)
    static func vyaxisMedium(size: CGFloat) -> Font {
        return vyaxisDemiBold(size: size)
    }
    
    /// Common size presets
    static var vyaxisTitle: Font { vyaxisBrand(size: 28) }
    static var vyaxisHeadline: Font { vyaxisBrand(size: 20) }
    static var vyaxisSubheadline: Font { vyaxisDemiBold(size: 16) }
    static var vyaxisBody: Font { vyaxisRegular(size: 14) }
}
