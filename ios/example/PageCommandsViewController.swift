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
import ActiveLookSDK

class PageCommandsViewController : CommandsTableViewController {
    

    // MARK: - Life cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Page commands"
        
        commandNames = [
            "List pages",
            "Save page",
            "Display page",
            "Clear and display page",
            "Delete page"
        ]
        commandActions = [
            self.listPages,
            self.pageSave,
            self.pageDisplay,
            self.pageClearAndDisplay,
            self.pageDelete
        ]
    }
    
    
    // MARK: - Actions
    
    func listPages() {
        glasses.pageList() { (pages: [Int]) in
            let alert = UIAlertController(title: "Page count", message: "\(pages.count)   ", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            self.present(alert, animated: true)
        }
    }
    
    func pageSave() {
        glasses.cfgWrite(name: "DemoApp", version: 1, password: 42)
        // A page can only use layouts of the same configuration
        glasses.layoutSave(parameters: textLayout(id: 1))
        glasses.layoutSave(parameters: textLayout(id: 2))
        glasses.pageSave(id: 1, layoutIds: [1, 2], xs: [50, 50], ys: [130, 60])
    }

    private func textLayout(id: UInt8) -> LayoutParameters {
        return LayoutParameters(
            id: id,
            x: 0,
            y: 0,
            width: 200,
            height: 60,
            foregroundColor: 15,
            backgroundColor: 0,
            font: 2,
            textValid: true,
            textX: 150,
            textY: 50,
            textRotation: .topLR,
            textOpacity: true
        )
    }

    func pageDisplay() {
        glasses.cfgSet(name: "DemoApp")
        glasses.pageDisplay(id: 1, texts: ["AA", "BB"])
    }
    
    func pageClearAndDisplay() {
        glasses.cfgSet(name: "DemoApp")
        glasses.pageClearAndDisplay(id: 1, texts: ["AA", "BB"])
    }

    func pageDelete() {
        glasses.cfgSet(name: "DemoApp")
        glasses.cfgWrite(name: "DemoApp", version: 1, password: 42)
        glasses.pageDelete(id: 1)
    }
}
