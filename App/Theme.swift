import SpriteKit
import UIKit

enum Theme {
    static let grass = UIColor(red: 0.80, green: 0.93, blue: 0.75, alpha: 1.0)
    static let grassDark = UIColor(red: 0.72, green: 0.88, blue: 0.68, alpha: 1.0)
    static let grassDeep = UIColor(red: 0.60, green: 0.82, blue: 0.60, alpha: 1.0)
    static let sidewalk = UIColor(red: 0.98, green: 0.95, blue: 0.89, alpha: 1.0)
    static let road = UIColor(red: 0.70, green: 0.72, blue: 0.78, alpha: 1.0)
    static let cream = UIColor(red: 1.0, green: 0.98, blue: 0.93, alpha: 1.0)
    static let ink = UIColor(red: 0.32, green: 0.24, blue: 0.34, alpha: 1.0)
    static let pink = UIColor(red: 1.0, green: 0.62, blue: 0.74, alpha: 1.0)
    static let deepPink = UIColor(red: 0.93, green: 0.38, blue: 0.55, alpha: 1.0)
    static let yellow = UIColor(red: 1.0, green: 0.84, blue: 0.42, alpha: 1.0)
    static let mint = UIColor(red: 0.62, green: 0.90, blue: 0.80, alpha: 1.0)
    static let sky = UIColor(red: 0.63, green: 0.82, blue: 1.0, alpha: 1.0)
    static let lavender = UIColor(red: 0.78, green: 0.70, blue: 1.0, alpha: 1.0)

    static let carColors: [UIColor] = [
        UIColor(red: 1.0, green: 0.62, blue: 0.74, alpha: 1.0),
        UIColor(red: 0.76, green: 0.65, blue: 1.0, alpha: 1.0),
        UIColor(red: 0.56, green: 0.89, blue: 0.75, alpha: 1.0),
        UIColor(red: 1.0, green: 0.85, blue: 0.45, alpha: 1.0),
        UIColor(red: 0.56, green: 0.80, blue: 1.0, alpha: 1.0),
        UIColor(red: 1.0, green: 0.60, blue: 0.48, alpha: 1.0)
    ]

    static let confettiColors: [UIColor] = [
        UIColor(red: 1.0, green: 0.45, blue: 0.62, alpha: 1.0),
        UIColor(red: 1.0, green: 0.82, blue: 0.35, alpha: 1.0),
        UIColor(red: 0.55, green: 0.85, blue: 1.0, alpha: 1.0),
        UIColor(red: 0.68, green: 0.55, blue: 1.0, alpha: 1.0),
        UIColor(red: 0.50, green: 0.90, blue: 0.72, alpha: 1.0)
    ]

    static let fontName = "PingFangSC-Semibold"
}

extension UIColor {
    func darker(by amount: CGFloat = 0.10) -> UIColor {
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        return UIColor(hue: h, saturation: min(1.0, s + 0.04), brightness: max(0.0, b - amount), alpha: a)
    }
}