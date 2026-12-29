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

import UIKit
import ActiveLookSDK

class GlassesTableViewController: UITableViewController {
    
    @IBOutlet weak var scanNavigationItem: UIBarButtonItem!

    
    // MARK: - Private properties

    private let scanDuration: TimeInterval = 20.0
    private let connectionTimeoutDuration: TimeInterval = 120.0
    
    private var scanTimer: Timer?
    private var connectionTimer: Timer?
    
    private lazy var activeLook: ActiveLookSDK = {
        try! ActiveLookSDK.shared(
                onUpdateStartCallback: { [weak self] update in
                    print("onUpdateStartCallback")
                    self?.updateDidStart(update)
                }, onUpdateAvailableCallback: { [weak self] (update, authorize: () -> Void) in
                    // `authorize` can only be called now, so the user is asked before connecting
                    if update.getState() == .UPDATING_FIRMWARE, self?.isFirmwareUpdateAllowed != true {
                        self?.firmwareUpdateNotAllowed(update)
                    } else {
                        authorize()
                    }
                }, onUpdateProgressCallback: { [weak self] update in
                    print("onUpdateProgressCallback:",
                          " \(update.getSourceFirmwareVersion()) -> \(update.getTargetFirmwareVersion())",
                          " =>\(String(format: "%.2f", update.getProgress()))%")
                    self?.updateDidProgress(update)
                }, onUpdateSuccessCallback: { [weak self] update in
                    print("onUpdateSuccessCallback")
                    self?.updateDidSucceed(update)
                }, onUpdateFailureCallback: { [weak self] update in
                    print("onUpdateFailureCallback")
                    self?.updateDidFail(update)
                })
    }()

    private var discoveredGlassesArray: [DiscoveredGlasses] = []
    private var connecting: Bool = false

    private var selectedGlasses: DiscoveredGlasses?
    private var isFirmwareUpdateAllowed = false
    private var isRestartingAfterUpdate = false
    private var hasShownUpdateFailure = false
    private var updateAlert: UIAlertController? // Shown during an update
    
    
    // MARK: - Life cycle
    
    override func viewDidDisappear(_ animated: Bool) {
        activeLook.stopScanning()
        super.viewDidDisappear(animated)
    }

    
    // MARK: - Table view data source

    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return discoveredGlassesArray.count
    }

    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "GlassesTableViewCell", for: indexPath) as UITableViewCell
        cell.textLabel?.text = discoveredGlassesArray[indexPath.row].name
        return cell
    }
    
    
    // MARK: - Table view delegate
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if connecting { return }

        let selectedGlasses = discoveredGlassesArray[indexPath.row]

        let alert = UIAlertController(title: selectedGlasses.name,
                                      message: "If a newer firmware is available, do you want to install it? Only do it if the glasses are charged.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Connect", style: .default) { _ in
            self.connect(to: selectedGlasses, allowingFirmwareUpdate: false)
        })
        alert.addAction(UIAlertAction(title: "Connect and update firmware", style: .default) { _ in
            self.connect(to: selectedGlasses, allowingFirmwareUpdate: true)
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        present(alert, animated: true)
    }


    // MARK: - Connection

    private func connect(to selectedGlasses: DiscoveredGlasses, allowingFirmwareUpdate: Bool) {
        connecting = true
        self.selectedGlasses = selectedGlasses
        isFirmwareUpdateAllowed = allowingFirmwareUpdate
        isRestartingAfterUpdate = false
        hasShownUpdateFailure = false

        selectedGlasses.connect(
            onGlassesConnected: { [weak self] (glasses: Glasses) in
                guard let self = self else { return }
                
                self.connecting = false
                self.connectionTimer?.invalidate()
                self.isRestartingAfterUpdate = false
                self.updateAlert?.dismiss(animated: false)
                self.updateAlert = nil
                if (glasses.isFirmwareAtLeast(version: "4.0")) {
                    let viewController = CommandsMenuTableViewController(glasses)
                    self.navigationController?.pushViewController(viewController, animated: true)
                } else {
                    let alert = UIAlertController(title: "Update glasses firmware", message: "The glasses firmware is not up to date.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "Ok", style: .default, handler: nil))
                    self.present(alert, animated: true)
                }
            }, onGlassesDisconnected: { [weak self] in
                guard let self = self else { return }

                // The SDK reconnects by itself after a firmware update
                if self.isRestartingAfterUpdate { return }
                
                let alert = UIAlertController(title: "Glasses disconnected", message: "Connection to glasses lost", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { (_) in
                    self.navigationController?.popToRootViewController(animated: true)
                }))
                
                self.navigationController?.present(alert, animated: true)
                
            }, onConnectionError: { [weak self] (error: Error) in
                guard let self = self else { return }
                
                self.connecting = false
                self.connectionTimer?.invalidate()

                if self.hasShownUpdateFailure { return }
                
                let alert = UIAlertController(title: "Error", message: "Connection to glasses failed: \(error.localizedDescription)", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
                self.present(alert, animated: true)
            })

        connectionTimer = Timer.scheduledTimer(withTimeInterval: connectionTimeoutDuration, repeats: false, block: { [weak self] (timer) in
            guard let self = self else { return }

            print("connection to glasses timed out")
            self.connecting = false

            let alert = UIAlertController(title: "Error", message: "The connection to the glasses timed out", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            self.present(alert, animated: true)
        })
    }


    // MARK: - Updates

    private func updateDidStart(_ update: SdkGlassesUpdate) {
        // An update can take longer than the connection timeout
        connectionTimer?.invalidate()

        let isFirmware = update.getState() == .DOWNLOADING_FIRMWARE
        showUpdate(title: isFirmware ? "Firmware update" : "Configuration update", message: "Downloading…")
    }

    private func updateDidProgress(_ update: SdkGlassesUpdate) {
        let progress = String(format: "%.0f%%", update.getProgress())

        if update.getState() == .UPDATING_FIRMWARE {
            showUpdate(title: "Firmware update",
                       message: "\(update.getSourceFirmwareVersion()) → \(update.getTargetFirmwareVersion())\n\(progress)\nKeep the glasses close to the phone.")
        } else {
            showUpdate(title: "Configuration update", message: progress)
        }
    }

    private func updateDidSucceed(_ update: SdkGlassesUpdate) {
        // The other updates are followed by the connection callback
        guard update.getState() == .UPDATING_FIRMWARE else { return }

        isRestartingAfterUpdate = true
        showUpdate(title: "Firmware update", message: "The glasses are restarting. Wait until they are connected again.")
    }

    private func updateDidFail(_ update: SdkGlassesUpdate) {
        if update.getState() == .ERROR_UPDATE_FAIL_LOW_BATTERY {
            connectionTimer?.invalidate()
            showUpdate(title: "Low battery", message: "Charge the glasses to at least 10%: the update will then start.")
            return
        }

        // Without internet access, the SDK reports a failure but the glasses are connected
        guard updateAlert != nil else { return }

        connecting = false
        isRestartingAfterUpdate = false
        hasShownUpdateFailure = true
        endUpdate(title: "Update failed",
                  message: "Select the glasses again to retry. If it does not work, restart the app and scan again.",
                  actions: [UIAlertAction(title: "OK", style: .default, handler: nil)])
    }

    private func firmwareUpdateNotAllowed(_ update: SdkGlassesUpdate) {
        connecting = false

        // The glasses are still connected, so another scan would not find them
        let later = UIAlertAction(title: "Not now", style: .cancel, handler: nil)
        let updateNow = UIAlertAction(title: "Update now", style: .default) { _ in
            guard let glasses = self.selectedGlasses else { return }
            self.connect(to: glasses, allowingFirmwareUpdate: true)
        }
        endUpdate(title: "Firmware update available",
                  message: """
                      \(update.getSourceFirmwareVersion()) → \(update.getTargetFirmwareVersion())
                      The SDK cannot finish connecting without installing it. To use the glasses without updating, turn off \
                      Wi-Fi and mobile data (not Bluetooth), then select them again without scanning.
                      """,
                  actions: [later, updateNow])
    }

    private func showUpdate(title: String, message: String) {
        if let alert = updateAlert {
            alert.title = title
            alert.message = message
            return
        }
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        updateAlert = alert
        navigationController?.present(alert, animated: false)
    }

    /// Replaces the alert shown during the update with one that can be closed
    private func endUpdate(title: String, message: String, actions: [UIAlertAction]) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        actions.forEach { alert.addAction($0) }

        guard let updateAlert = updateAlert else {
            navigationController?.present(alert, animated: true)
            return
        }
        self.updateAlert = nil
        updateAlert.dismiss(animated: false) {
            self.navigationController?.present(alert, animated: true)
        }
    }
    
    
    // MARK: - Data
    
    private func addDiscoveredGlasses(_ glasses: DiscoveredGlasses) {
        discoveredGlassesArray.append(glasses)
        // TODO: // Use -performBatchUpdates:completion: instead of these methods, which will be deprecated in a future release. (introduced iOS 11)
        tableView.beginUpdates()
        tableView.insertRows(at: [IndexPath(row: self.discoveredGlassesArray.count - 1, section: 0)], with: .automatic)
        tableView.endUpdates()
    }
    

    // MARK: - Scan
    
    private func startScanning() {
        scanNavigationItem.title = "Stop"

        self.discoveredGlassesArray = []
        self.tableView.reloadData()
        
        activeLook.startScanning(
            onGlassesDiscovered: { [weak self] (discoveredGlasses: DiscoveredGlasses) in
                self?.addDiscoveredGlasses(discoveredGlasses)

            }, onScanError: { [weak self] (error: Error) in
                self?.stopScanning()
            }
        )

        scanTimer = Timer.scheduledTimer(withTimeInterval: scanDuration, repeats: false) { timer in
            self.stopScanning()
        }
    }
    
    private func stopScanning() {
        activeLook.stopScanning()
        scanNavigationItem.title = "Scan"
        scanTimer?.invalidate()
    }

    
    // MARK: - Actions
    
    @IBAction func onScanButtonTap(_ sender: Any) {
        activeLook.isScanning() ? stopScanning() : startScanning()
    }
}
