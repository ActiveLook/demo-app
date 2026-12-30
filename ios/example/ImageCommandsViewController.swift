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

class ImageCommandsViewController : CommandsTableViewController {
    
    let testImageWidth: UInt16 = 15

    let testImageData: [UInt8] = [0x11, 0x32, 0x43, 0x55, 0x76, 0x88, 0xA9, 0x0A, 0x21, 0x32, 0x44, 0x65, 0x77, 0x98, 0xA9, 0x0B, 0x21, 0x43, 0x54, 0x66, 0x87, 0x98, 0xBA, 0x0B, 0x32, 0x43, 0x55, 0x76, 0x88, 0xA9, 0xBA, 0x0C, 0x32, 0x44, 0x65, 0x77, 0x98, 0xA9, 0xBB, 0x0C, 0x43, 0x54, 0x66, 0x87, 0x98, 0xBA, 0xCB, 0x0D, 0x43, 0x65, 0x76, 0x88, 0xA9, 0xBA, 0xCC, 0x0D, 0x44, 0x65, 0x77, 0x98, 0xA9, 0xBB, 0xDC, 0x0E, 0x54, 0x66, 0x87, 0x98, 0xBA, 0xCB, 0xDD, 0x0E, 0x65, 0x76, 0x88, 0xA9, 0xBA, 0xCC, 0xED, 0x0E]

    // MARK: - Life cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Image commands"
        
        commandNames = [
            "List images",
            "Display image 1",
            "Display image 2",
            "Display image 3",
            "Display image 4",
            "Display image at the bottom of the screen",
            "Save test image",
            "Save image 4bpp",
            "Save image 4bpp Heatshrink",
            "Save image 1bpp",
            "Stream image 1bpp",
            "Stream image 4bpp Heatshrink",
            "Delete image",
            "Clear"
        ]

        commandActions = [
            self.listImages,
            self.displayImage1,
            self.displayImage2,
            self.displayImage3,
            self.displayImage4,
            self.displayImageBottomScreen,
            self.saveImage,
            self.imageSave4bpp,
            self.imageSave4bppHeatshrink,
            self.imageSave1bpp,
            self.imageStream1bpp,
            self.imageStream4bppHeatshrink,
            self.deleteImage,
            self.clear
        ]

        if glasses.isColorCapable() {
            commandNames += ["Color test image", "Save image in color"]
            commandActions += [self.displayColorTestImage, self.imageSaveColor]
        }
    }
    
    
    // MARK: - Actions
    
    func listImages() {
        glasses.imgList { (images: [ImageInfo]) in
            let alert = UIAlertController(title: "Image count", message: "\(images.count)   ", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            self.present(alert, animated: true)
        }
    }
    
    func displayImage1() {
        glasses.cfgSet(name: "DemoApp")
        glasses.imgDisplay(id: 0, x: 152, y: 128)
    }
    
    func displayImage2() {
        glasses.cfgSet(name: "DemoApp")
        glasses.imgDisplay(id: 1, x: 152, y: 128)
    }
    
    func displayImage3() {
        glasses.cfgSet(name: "DemoApp")
        glasses.imgDisplay(id: 2, x: 152, y: 128)
    }

    func displayImage4() {
        glasses.cfgSet(name: "DemoApp")
        glasses.imgDisplay(id: 3, x: 152, y: 128)
    }
    
    func displayImageBottomScreen() {
        glasses.cfgSet(name: "DemoApp")
        glasses.imgDisplay(id: 0, x: 152, y: 0)
    }
    
    func imageSave4bpp() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageSave4bpp"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    func imageSave4bppHeatshrink() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageSave4bppHeatshrink"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    func imageSave1bpp() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageSave1bpp"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    func imageSaveColor() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageSaveColor"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    /// An arrow pointing up, above red, green, yellow and white blocks, from left to right.
    /// The display has no blue, so white looks yellow.
    func displayColorTestImage() {
        let size = CGSize(width: 304, height: 256) // the whole display
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let arrow = UIBezierPath()
            arrow.move(to: CGPoint(x: 152, y: 5))
            arrow.addLine(to: CGPoint(x: 232, y: 85))
            arrow.addLine(to: CGPoint(x: 177, y: 85))
            arrow.addLine(to: CGPoint(x: 177, y: 150))
            arrow.addLine(to: CGPoint(x: 127, y: 150))
            arrow.addLine(to: CGPoint(x: 127, y: 85))
            arrow.addLine(to: CGPoint(x: 72, y: 85))
            arrow.close()
            UIColor.orange.setFill()
            arrow.fill()

            let colors: [UIColor] = [.red, .green, .yellow, .white]
            for (index, color) in colors.enumerated() {
                color.setFill()
                context.fill(CGRect(x: index * 76 + 5, y: 165, width: 66, height: 86))
            }
        }

        glasses.clear()
        glasses.cfgWrite(name: "DemoApp", version: 1, password: 42)
        glasses.cfgSet(name: "DemoApp")
        glasses.imgSave(id: 5, image: image, imgSaveFmt: .RG_COLOR_8BPP)
        glasses.imgDisplay(id: 5, x: 0, y: 0)
    }
    
    func imageStream1bpp() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageStream1bpp"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    func imageStream4bppHeatshrink() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let viewController = storyboard.instantiateViewController(identifier: "ImagePickerViewController") as? ImagePickerViewController {
            viewController.glasses = glasses
            viewController.imageFormat = "imageStream4bppHeatshrink"
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
    
    func saveImage() {
        glasses.cfgWrite(name: "DemoApp", version: 1, password: 42)
        glasses.imgSave(id: 0, imageData: ImageData(width: testImageWidth, data: testImageData))
    }

    func deleteImage() {
        glasses.cfgWrite(name: "DemoApp", version: 1, password: 42)
        glasses.imgDelete(id: 0)
    }
}
