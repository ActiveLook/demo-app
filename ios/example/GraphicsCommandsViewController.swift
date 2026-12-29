/*
 
Copyright 2021 Microoled
Licensed under the Apache License, Version 2.0 (the “License”);
you may not use this file except in compliance with the License.
You may obtain a copy of the License at
    http://www.apache.org/licenses/LICENSE-2.0
Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an “AS IS” BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
 
*/

import Foundation
import UIKit
import ActiveLookSDK

/// Color codes from the palette of the ActiveLook API documentation (5.5.5), for color glasses only
enum ColorCode {
    static let black: UInt8 = 0x00
    static let dimRed: UInt8 = 0x04
    static let red: UInt8 = 0x3C
    static let dimGreen: UInt8 = 0x01
    static let green: UInt8 = 0xC3
    static let orange: UInt8 = 0x7D
    static let yellow: UInt8 = 0xFF
}

class GraphicsCommandsViewController : CommandsTableViewController {
    
    // `txt` has its own color parameter: it does not use the one given to `color`
    private lazy var textColor: UInt8 = glasses.isColorCapable() ? ColorCode.yellow : 15

    // MARK: - Life cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Graphics commands"
        
        commandNames = [
            "Draw point",
            "Draw line",
            "Draw polyline",
            "Draw circle",
            "Draw square",
            "Draw full circle",
            "Draw full square",
            "Draw text"
        ]

        commandActions = [
            self.drawPoint,
            self.drawLine,
            self.drawPolyline,
            self.drawCircle,
            self.drawSquare,
            self.drawFullCircle,
            self.drawFullSquare,
            self.drawText
        ]

        if glasses.isColorCapable() {
            addColorCommand("black", ColorCode.black)
            addColorCommand("dim red", ColorCode.dimRed)
            addColorCommand("red", ColorCode.red)
            addColorCommand("dim green", ColorCode.dimGreen)
            addColorCommand("green", ColorCode.green)
            addColorCommand("orange", ColorCode.orange)
            addColorCommand("yellow", ColorCode.yellow)
        } else {
            addColorCommand("black", 0)
            addColorCommand("medium", 5)
            addColorCommand("max", 15)
        }

        addGrayscaleCommand("low", 3)
        addGrayscaleCommand("medium", 8)
        addGrayscaleCommand("max", 15)
    }
    
    
    // MARK: - Actions
    
    func drawPoint() {
        glasses.clear()
        glasses.point(x: 152, y: 128)
    }
    
    func drawLine() {
        glasses.clear()
        glasses.line(x0: 102, x1: 202, y0: 128, y1: 128)
    }
    
    func drawPolyline() {
        glasses.clear()
        glasses.polyline(thickness: 5, points: [Point(x:102,y:202), Point(x:128,y:128), Point(x:20,y:20)])
    }
    
    func drawCircle() {
        glasses.clear()
        glasses.circ(x: 152, y: 128, radius: 50)
    }
    
    func drawSquare() {
        glasses.clear()
        glasses.rect(x0: 102, x1: 202, y0: 78, y1: 178)
    }
    
    func drawFullCircle() {
        glasses.clear()
        glasses.circf(x: 152, y: 128, radius: 50)
    }
    
    func drawFullSquare() {
        glasses.clear()
        glasses.rectf(x0: 102, x1: 202, y0: 78, y1: 178)
    }
    
    func drawText() {
        glasses.clear()
        glasses.txt(x: 102, y: 128, rotation: .bottomRL, font: 2, color: textColor, string: "Hello")
    }
    
    private func addColorCommand(_ name: String, _ code: UInt8) {
        commandNames.append("Set color to \(name)")
        commandActions.append { [unowned self] in
            self.glasses.color(level: code)
            self.textColor = code
        }
    }

    private func addGrayscaleCommand(_ name: String, _ level: UInt8) {
        commandNames.append("Set grayscale to \(name)")
        commandActions.append { [unowned self] in
            self.glasses.grayscale(level: level)
        }
    }
}
