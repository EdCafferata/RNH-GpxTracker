//
//  PreferencesTableViewController.swift
//  OpenRHNTracker
//
//  Created by merlos on 24/10/15.
//
//  Localized by nitricware on 19/08/19.
//

import Foundation
import UIKit
import CoreLocation
import MapCache
import CoreServices

/// Alltrexx.live (live meevaren) — bovenaan
let kAlltrexxSection = 0

/// Units Section Id in PreferencesTableViewController
let kUnitsSection = 1

/// Screen always on section id
let kScreenSection = 2

/// Cache Section Id in PreferencesTableViewController
let kCacheSection = 3

/// Map Source Section Id in PreferencesTableViewController
let kMapSourceSection = 4

/// Activity Type Section Id in PreferencesTableViewController
let kActivityTypeSection = 5

/// Default Name Section Id in PreferencesTableViewController
let kDefaultNameSection = 6

/// GPX Files Location Section Id in PreferencesTableViewController
let kGPXFilesLocationSection = 7

/// Tracking Section Id in PreferencesTableViewController
let kTrackingSection = 8

/// Cell Id for track interval in kTrackingSection
let kTrackIntervalCell = 0

/// Cell Id for charger mode in kTrackingSection
let kChargerModeCell = 1

/// Cell Id of the Use Imperial units in UnitsSection
let kUseImperialUnitsCell = 0

/// Cell Id of the keepScreenAlwaysOnl units in ScreenSection
let kKeepScreenAlwaysOnCell = 0

/// Cell Id of the showScaleBar in ScreenSection
let kShowScaleBarCell = 1

/// Cell Id for Use offline cache in CacheSection of PreferencesTableViewController
let kUseOfflineCacheCell = 0

/// Cell Id for Clear cache in CacheSection of PreferencesTableViewController
let kClearCacheCell = 1

///
/// There are two preferences available:
///  * use or not cache
///  * select the map source (tile server)
///
/// Preferences are kept on UserDefaults with the keys `kDefaultKeyTileServerInt` (Int)
/// and `kDefaultUseCache`` (Bool)
///
class PreferencesTableViewController: UITableViewController, UINavigationBarDelegate, UIDocumentPickerDelegate {
    
    /// Delegate for this table view controller.
    weak var delegate: PreferencesTableViewControllerDelegate?
    
    /// Global Preferences
    var preferences: Preferences = Preferences.shared
    
    var cache: MapCache = MapCache(withConfig: MapCacheConfig(withUrlTemplate: ""))
    
    // Compute once, better performance for scrolling table view (reuse)
    /// Store cached size for reuse.
    var cachedSize = String()
    
    /// Does the following:
    /// 1. Defines the areas for navBar and the Table view
    /// 2. Sets the title
    /// 3. Loads the Preferences from defaults
    override func viewDidLoad() {
        super.viewDidLoad()
        let navBarFrame = CGRect(x: 0, y: 0, width: self.view.frame.width, height: 64)
        self.tableView.frame = CGRect(x: navBarFrame.width + 1, y: 0, width: self.view.frame.width, height:
            self.view.frame.height - navBarFrame.height)
        
        self.title = NSLocalizedString("PREFERENCES", comment: "no comment")
        let shareItem = UIBarButtonItem(title: NSLocalizedString("DONE", comment: "no comment"),
                                        style: UIBarButtonItem.Style.plain, target: self,
                                        action: #selector(PreferencesTableViewController.closePreferencesTableViewController))
        self.navigationItem.rightBarButtonItems = [shareItem]
        
        // Set a temporary value for cachedSize
        cachedSize = NSLocalizedString("CALCULATING", comment: "Calculating cache")
        print("PreferencesTableViewConroller: Starting cache calculation")
        // Perform the file size calculation asynchronously
        DispatchQueue.global(qos: .background).async {
            let fileSize = self.cache.diskCache.fileSize ?? 0
            self.cachedSize = Int(fileSize).asFileSize()
            // Update the cachedSize on the main thread once the operation is complete
            DispatchQueue.main.async {
                print("PreferencesTableViewController: Completing cache calculation")
                if let cell = self.tableView.cellForRow(at: IndexPath(row: kUseOfflineCacheCell, section: kCacheSection)) {
                    cell.detailTextLabel?.text = self.cachedSize
                }
            }
        }
    }
    
    /// Close this controller.
    @objc func closePreferencesTableViewController() {
        print("closePreferencesTableViewController()")
        self.dismiss(animated: true, completion: { () -> Void in
        })
    }
    
    /// Loads data
    override func viewDidAppear(_ animated: Bool) {
        self.tableView.reloadData()
    }
    
    /// Does nothing for now.
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    // MARK: - Table view data source
    
    override func numberOfSections(in tableView: UITableView?) -> Int {
        return 9
    }
    
    /// Returns the title of the existing sections.
    /// Uses `kCacheSection`, `kUnitsSection`, `kMapSourceSection` and `kActivityTypeSection`
    /// for deciding which is the section title
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case kAlltrexxSection: return "Alltrexx.live"
        case kUnitsSection: return NSLocalizedString("UNITS", comment: "no comment")
        case kCacheSection: return NSLocalizedString("CACHE", comment: "no comment")
        case kMapSourceSection: return NSLocalizedString("MAP_SOURCE", comment: "no comment")
        case kActivityTypeSection: return NSLocalizedString("ACTIVITY_TYPE", comment: "no comment")
        case kDefaultNameSection: return NSLocalizedString("DEFAULT_NAME_SECTION", comment: "no comment")
        case kGPXFilesLocationSection: return NSLocalizedString("GPX_FILES_FOLDER", comment: "no comment")
        case kScreenSection: return NSLocalizedString("SCREEN", comment: "no comment")
        case kTrackingSection: return NSLocalizedString("TRACKING_SECTION", comment: "no comment")
        default: fatalError("Unknown section")
        }
    }
    
    /// For section `kCacheSection` returns 2, for `kUnitsSection` returns 1,
    /// for `kMapSourceSection` returns the number of tile servers defined in `GPXTileServer`,
    /// and for kActivityTypeSection returns `CLActivityType.count`
    override func tableView(_ tableView: UITableView?, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case kAlltrexxSection: return AlltrexxKoppeling.isGekoppeld ? 3 : 1
        case kCacheSection: return 2
        case kUnitsSection: return 1
        case kMapSourceSection: return GPXTileServer.count + 2 + OWMLayer.allCases.count // +1 wind, +1 OWM account, +OWM lagen
        case kActivityTypeSection: return CLActivityType.count
        case kDefaultNameSection: return 1
        case kGPXFilesLocationSection: return 1
        case kScreenSection: return 2
        case kTrackingSection: return 2
        default: fatalError("Unknown section")
        }
    }
    
    /// For `kCacheSection`:
    /// 1. If `indexPath.row` is equal to `kUserOfflineCacheCell`, returns a cell with a checkmark
    /// 2. If `indexPath.row` is equal to `kClearCacheCell`, returns a cell with a red text
    /// `kClearCacheCell`
    ///
    /// If the section is kMapSourceSection, it returns a chekmark cell with the name of
    /// the tile server in the  `indexPath.row` index in `GPXTileServer`. The cell is marked
    /// if `selectedTileServerInt` is the same as `indexPath.row`.
    ///
    /// If the section is kActivityTypeSection it returns a checkmark cell with the name
    /// and description of the CLActivityType whose indexPath.row matches with the activity type.
    ///
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {
        case kAlltrexxSection:
            return cellForAlltrexxSection(at: indexPath)
        case kUnitsSection:
            return cellForUnitsSection(at: indexPath)
        case kScreenSection:
            return cellForScreenSection(at: indexPath)
        case kCacheSection:
            return cellForCacheSection(at: indexPath)
        case kMapSourceSection:
            return cellForMapSourceSection(at: indexPath)
        case kActivityTypeSection:
            return cellForActivityTypeSection(at: indexPath)
        case kDefaultNameSection:
            return cellForDefaultNameSection(at: indexPath)
        case kGPXFilesLocationSection:
            return cellForGPXFilesLocationSection(at: indexPath)
        case kTrackingSection:
            return cellForTrackingSection(at: indexPath)
        default:
            fatalError("Unknown section")
        }
    }
    
    private func cellForUnitsSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "CacheCell")
        switch indexPath.row {
        case kUseImperialUnitsCell:
            cell.textLabel?.text = NSLocalizedString("USE_IMPERIAL_UNITS", comment: "no comment")
            if preferences.useImperial {
                cell.accessoryType = .checkmark
            }
        default:
            fatalError("Unknown cell")
        }
        return cell
    }
    
    private func cellForScreenSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "CacheCell")
        switch indexPath.row {
        case kKeepScreenAlwaysOnCell:
            cell.textLabel?.text = NSLocalizedString("KEEP_SCREEN_ALWAYS_ON", comment: "no comment")
            if preferences.keepScreenAlwaysOn {
                cell.accessoryType = .checkmark
            }
        case kShowScaleBarCell:
            cell.textLabel?.text = NSLocalizedString("SHOW_SCALE_BAR", comment: "no comment")
            if preferences.showScaleBar {
                cell.accessoryType = .checkmark
            }
        default:
            fatalError("Unknown cell")
        }
        return cell
    }
    
    private func cellForCacheSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell: UITableViewCell
        switch indexPath.row {
        case kUseOfflineCacheCell:
            cell = UITableViewCell(style: .subtitle, reuseIdentifier: "CacheCell")
            cell.textLabel?.text = NSLocalizedString("OFFLINE_CACHE", comment: "no comment")
            cell.detailTextLabel?.text = cachedSize
            if preferences.useCache {
                cell.accessoryType = .checkmark
            }
        case kClearCacheCell:
            cell = UITableViewCell(style: .value1, reuseIdentifier: "CacheCell")
            cell.textLabel?.text = NSLocalizedString("CLEAR_CACHE", comment: "no comment")
            cell.textLabel?.textColor = UIColor.red
        default:
            fatalError("Unknown cell")
        }
        return cell
    }
    
    private func cellForMapSourceSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "MapCell")
        // Wind overlay toggle
        if indexPath.row == GPXTileServer.count {
            cell.textLabel?.text = "Wind overlay"
            cell.accessoryType = preferences.showWindOverlay ? .checkmark : .none
            return cell
        }
        // OWM account instellen
        if indexPath.row == GPXTileServer.count + 1 {
            let owmCell = UITableViewCell(style: .subtitle, reuseIdentifier: "OWMCell")
            owmCell.textLabel?.text = "OpenWeatherMap account"
            owmCell.detailTextLabel?.text = preferences.owmApiKey.isEmpty ? "Geen key ingesteld" : "Key ingesteld ✓"
            owmCell.detailTextLabel?.textColor = preferences.owmApiKey.isEmpty ? .systemRed : .systemGreen
            owmCell.accessoryType = .disclosureIndicator
            return owmCell
        }
        // OWM kaartlagen
        let owmIndex = indexPath.row - GPXTileServer.count - 2
        if owmIndex >= 0 && owmIndex < OWMLayer.allCases.count {
            let layer = OWMLayer.allCases[owmIndex]
            let isSelected = preferences.showOWMOverlay && preferences.owmLayer == layer
            cell.textLabel?.text = "OWM: \(layer.displayName)"
            cell.accessoryType = isSelected ? .checkmark : .none
            return cell
        }
        let tileServer = GPXTileServer(rawValue: indexPath.row)
        cell.textLabel?.text = tileServer!.name
        if indexPath.row == preferences.tileServerInt {
            cell.accessoryType = .checkmark
        }
        return cell
    }
    
    private func cellForActivityTypeSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "ActivityCell")
        let activity = CLActivityType(rawValue: indexPath.row + 1)!
        cell.textLabel?.text = activity.name
        cell.detailTextLabel?.text = activity.description
        if indexPath.row + 1 == preferences.locationActivityTypeInt {
            cell.accessoryType = .checkmark
        }
        return cell
    }
    
    private func cellForDefaultNameSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "DefaultNameCell")
        let dateFormatter = DefaultDateFormat()
        cell.textLabel?.text = preferences.dateFormatPreset == -1 ? preferences.dateFormatInput : preferences.dateFormatPresetName
        let dateText = dateFormatter.getDate(processedFormat: preferences.dateFormat,
                                             useUTC: preferences.dateFormatUseUTC,
                                             useENLocale: preferences.dateFormatUseEN)
        cell.detailTextLabel?.text = dateText
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    
    private func cellForGPXFilesLocationSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "GPXFilesLocation")
        if let url = preferences.gpxFilesFolderURL {
            cell.textLabel?.text = url.lastPathComponent
        } else {
            cell.textLabel?.text = NSLocalizedString("USING_DEFAULT_FOLDER", comment: "no comment")
        }
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    private func cellForTrackingSection(at indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.row {
        case kTrackIntervalCell:
            let cell = UITableViewCell(style: .value1, reuseIdentifier: "TrackingCell")
            cell.textLabel?.text = NSLocalizedString("TRACK_INTERVAL", comment: "no comment")
            cell.detailTextLabel?.text = formatTrackInterval(preferences.trackIntervalSeconds)
            cell.accessoryType = .disclosureIndicator
            return cell
        case kChargerModeCell:
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "ChargerModeCell")
            cell.textLabel?.text = "📱 Telefoon op de lader"
            cell.detailTextLabel?.text = "Hoogste GPS-nauwkeurigheid + maximale kaart-zoom"
            if #available(iOS 13.0, *) {
                cell.detailTextLabel?.textColor = .secondaryLabel
            } else {
                cell.detailTextLabel?.textColor = .gray
            }
            if preferences.chargerMode {
                cell.accessoryType = .checkmark
            }
            return cell
        default:
            fatalError("cellForTrackingSection: Unknown cell")
        }
    }

    private func formatTrackInterval(_ seconds: Double) -> String {
        let s = Int(seconds)
        if s % 3600 == 0 {
            let h = s / 3600
            return h == 1 ? NSLocalizedString("TRACK_INTERVAL_1_HOUR", comment: "no comment")
                          : String(format: NSLocalizedString("TRACK_INTERVAL_HOURS", comment: "no comment"), h)
        } else if s % 60 == 0 {
            let m = s / 60
            return m == 1 ? NSLocalizedString("TRACK_INTERVAL_1_MIN", comment: "no comment")
                          : String(format: NSLocalizedString("TRACK_INTERVAL_MINS", comment: "no comment"), m)
        } else {
            return s == 1 ? NSLocalizedString("TRACK_INTERVAL_1_SEC", comment: "no comment")
                          : String(format: NSLocalizedString("TRACK_INTERVAL_SECS", comment: "no comment"), s)
        }
    }
    
    /// Performs the following actions depending on the section and row selected:
    /// If the cell `kUseImperialUnitCell` in `kUnitsSection`it sets or unsets the use of imperial
    /// units (`useImperial` in `Preferences``and calls the delegate method `didUpdateUseImperial`.
    ///
    /// If a cell in kCacheSection is selected and the cell is
    ///     1. kUseOfflineCacheCell: Activates or desactivates the `useCache` in `Preferences`,
    ///        and calls the delegate method `didUpdateUseCache`
    ///     2. KClearCacheCacheCell: Clears the current cache and calls
    ///
    /// If a cell in `kMapSourceSection` is selected: Updates `tileServerInt` in `Preferences` and
    /// calls the delegate method `didUpdateTileServer`
    ///
    /// If a cell in `kActivitySection` is selected: Updates the `activityType` in `Preferences` and
    /// calls the delegate method `didUpdateActivityType`.
    ///
    /// In each case checks or unchecks the corresponding cell in the UI.
    ///
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.section == kAlltrexxSection {
            didSelectAlltrexx(row: indexPath.row)
            tableView.deselectRow(at: indexPath, animated: true)
            return
        }
        
        if indexPath.section == kUnitsSection {
            switch indexPath.row {
            case kUseImperialUnitsCell:
                let newUseImperial = !preferences.useImperial
                preferences.useImperial = newUseImperial
                print("PreferencesTableViewController: toggle imperial units to \(newUseImperial)")
                // Update cell UI
                tableView.cellForRow(at: indexPath)?.accessoryType = newUseImperial ? .checkmark : .none
                // Notify the map
                self.delegate?.didUpdateUseImperial(newUseImperial)
            default:
                fatalError("didSelectRowAt: Unknown cell")
            }
        }
        
        if indexPath.section == kScreenSection {
            switch indexPath.row {
            case kKeepScreenAlwaysOnCell:
                let newKeepScreenAlwaysOn = !preferences.keepScreenAlwaysOn
                preferences.keepScreenAlwaysOn = newKeepScreenAlwaysOn
                print("PreferencesTableViewController: toggle keep screen always on to \(newKeepScreenAlwaysOn)")
                // Update cell UI
                tableView.cellForRow(at: indexPath)?.accessoryType = newKeepScreenAlwaysOn ? .checkmark : .none
                // Notify the map
                self.delegate?.didUpdateKeepScreenAlwaysOn(newKeepScreenAlwaysOn)
            case kShowScaleBarCell:
                let newShowScaleBar = !preferences.showScaleBar
                preferences.showScaleBar = newShowScaleBar
                print("PreferencesTableViewController: toggle show scale bar to \(newShowScaleBar)")
                // Update cell UI
                tableView.cellForRow(at: indexPath)?.accessoryType = newShowScaleBar ? .checkmark : .none
                // Notify the map
                self.delegate?.didUpdateShowScaleBar(newShowScaleBar)
            default:
                fatalError("didSelectRowAt: Unknown cell")
            }
        }
        
        if indexPath.section == kCacheSection {  // 0 -> sets and unsets cache
            switch indexPath.row {
            case kUseOfflineCacheCell:
                print("toggle cache")
                let newUseCache = !preferences.useCache // Toggle value
                preferences.useCache = newUseCache
                // Update cell
                tableView.cellForRow(at: indexPath)?.accessoryType = newUseCache ? .checkmark : .none
                // Notify the map
                self.delegate?.didUpdateUseCache(newUseCache)
            case kClearCacheCell:
                print("clear cache")
                // Create a cache
                cache.clear {
                    print("Cache cleaned")
                    let cell = tableView.cellForRow(at: indexPath)!
                    cell.textLabel?.text = NSLocalizedString("CACHE_IS_EMPTY", comment: "no comment")
                    cell.textLabel?.textColor = UIColor.gray
                    // Clear the size text
                    let cell2 = tableView.cellForRow(at: IndexPath(row: kUseOfflineCacheCell, section: kCacheSection))
                    self.cachedSize = 0.asFileSize()
                    cell2?.detailTextLabel?.text = self.cachedSize
                }
            default:
                fatalError("didSelectRowAt: Unknown cell")
            }
        }
        
        if indexPath.section == kMapSourceSection {
            // Wind overlay toggle
            if indexPath.row == GPXTileServer.count {
                let newValue = !preferences.showWindOverlay
                preferences.showWindOverlay = newValue
                tableView.cellForRow(at: indexPath)?.accessoryType = newValue ? .checkmark : .none
                self.delegate?.didUpdateShowWindOverlay(newValue)
                return
            }
            // OWM account scherm
            if indexPath.row == GPXTileServer.count + 1 {
                let vc = OWMRegistrationViewController()
                vc.delegate = self
                let nav = UINavigationController(rootViewController: vc)
                present(nav, animated: true)
                tableView.deselectRow(at: indexPath, animated: true)
                return
            }
            // OWM laag selecteren
            let owmIndex = indexPath.row - GPXTileServer.count - 2
            if owmIndex >= 0 && owmIndex < OWMLayer.allCases.count {
                guard !preferences.owmApiKey.isEmpty else {
                    let alert = UIAlertController(title: "Geen API key", message: "Stel eerst een OpenWeatherMap API key in via 'OpenWeatherMap account'.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    present(alert, animated: true)
                    tableView.deselectRow(at: indexPath, animated: true)
                    return
                }
                let layer = OWMLayer.allCases[owmIndex]
                let wasSelected = preferences.showOWMOverlay && preferences.owmLayer == layer
                // Deselecteer alle OWM rijen
                for i in 0..<OWMLayer.allCases.count {
                    tableView.cellForRow(at: IndexPath(row: GPXTileServer.count + 2 + i, section: indexPath.section))?.accessoryType = .none
                }
                if wasSelected {
                    preferences.showOWMOverlay = false
                    self.delegate?.didUpdateShowOWMOverlay(false, layer: layer)
                } else {
                    preferences.owmLayer = layer
                    preferences.showOWMOverlay = true
                    tableView.cellForRow(at: indexPath)?.accessoryType = .checkmark
                    self.delegate?.didUpdateShowOWMOverlay(true, layer: layer)
                }
                return
            }

            print("PreferenccesTableView Map Tile Server section Row at index:  \(indexPath.row)")

            // Remove checkmark from selected tile server
            let selectedTileServerIndexPath = IndexPath(row: preferences.tileServerInt, section: indexPath.section)
            tableView.cellForRow(at: selectedTileServerIndexPath)?.accessoryType = .none

            // Add checkmark to new tile server
            tableView.cellForRow(at: indexPath)?.accessoryType = .checkmark
            preferences.tileServerInt = indexPath.row

            // Update map
            self.delegate?.didUpdateTileServer((indexPath as NSIndexPath).row)
        }
        
        if indexPath.section == kActivityTypeSection {
            print("PreferencesTableView Activity Type section Row at index:  \(indexPath.row + 1)")
            let selected = IndexPath(row: preferences.locationActivityTypeInt - 1, section: indexPath.section)
            
            tableView.cellForRow(at: selected)?.accessoryType = .none
            
            // Add checkmark to new tile server
            tableView.cellForRow(at: indexPath)?.accessoryType = .checkmark
            preferences.locationActivityTypeInt = indexPath.row + 1 // +1 as activityType raw value starts at index 1
            
            self.delegate?.didUpdateActivityType((indexPath as NSIndexPath).row + 1)
        }
        
        if indexPath.section == kDefaultNameSection {
            print("PreferencesTableView Default Name cell clicked")
            self.navigationController?.pushViewController(DefaultNameSetupViewController(style: .grouped), animated: true)
        }
        
        if indexPath.section == kGPXFilesLocationSection {
            print("PreferencesTableView GPX Files Location cell clicked")
            let documentVC = UIDocumentPickerViewController(documentTypes: [kUTTypeFolder as String], in: .open)
            documentVC.allowsMultipleSelection = false
            documentVC.delegate = self
            self.present(documentVC, animated: true)
        }

        if indexPath.section == kTrackingSection {
            switch indexPath.row {
            case kTrackIntervalCell:
                showTrackIntervalPicker()
            case kChargerModeCell:
                let newChargerMode = !preferences.chargerMode
                preferences.chargerMode = newChargerMode
                print("PreferencesTableViewController: toggle chargerMode to \(newChargerMode)")
                tableView.cellForRow(at: indexPath)?.accessoryType = newChargerMode ? .checkmark : .none
                delegate?.didUpdateChargerMode(newChargerMode)
            default:
                break
            }
        }

        // Unselect row
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    // MARK: - Track interval picker

    private func showTrackIntervalPicker() {
        let alert = UIAlertController(
            title: NSLocalizedString("TRACK_INTERVAL", comment: "no comment"),
            message: NSLocalizedString("TRACK_INTERVAL_MESSAGE", comment: "no comment"),
            preferredStyle: .alert
        )
        alert.addTextField { tf in
            tf.keyboardType = .numberPad
            tf.placeholder = "1"
            // Pre-fill current value in the most natural unit
            let s = Int(self.preferences.trackIntervalSeconds)
            if s % 3600 == 0 { tf.text = "\(s / 3600)" }
            else if s % 60 == 0 { tf.text = "\(s / 60)" }
            else { tf.text = "\(s)" }
        }

        let applyInterval: (Double) -> Void = { [weak self] seconds in
            guard let self else { return }
            self.preferences.trackIntervalSeconds = seconds
            let ip = IndexPath(row: kTrackIntervalCell, section: kTrackingSection)
            self.tableView.reloadRows(at: [ip], with: .none)
            self.delegate?.didUpdateTrackInterval(seconds)
        }

        alert.addAction(UIAlertAction(title: NSLocalizedString("TRACK_INTERVAL_UNIT_SEC", comment: "no comment"), style: .default) { _ in
            let n = Double(alert.textFields?.first?.text ?? "1") ?? 1
            applyInterval(max(1, n))
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("TRACK_INTERVAL_UNIT_MIN", comment: "no comment"), style: .default) { _ in
            let n = Double(alert.textFields?.first?.text ?? "1") ?? 1
            applyInterval(max(1, n) * 60)
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("TRACK_INTERVAL_UNIT_HOUR", comment: "no comment"), style: .default) { _ in
            let n = Double(alert.textFields?.first?.text ?? "1") ?? 1
            applyInterval(max(1, n) * 3600)
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("CANCEL", comment: "no comment"), style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - UIDocumentPickerDelegate

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let folderURL = urls.first else {
            print("Didn't select any folder")
            return
        }
        preferences.gpxFilesFolderURL = folderURL
        tableView.reloadData()
    }
}

extension PreferencesTableViewController: OWMRegistrationDelegate {
    func didSaveOWMApiKey(_ key: String) {
        tableView.reloadSections(IndexSet(integer: kMapSourceSection), with: .automatic)
    }
}

// MARK: - Alltrexx.live (live meevaren)

extension PreferencesTableViewController {

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == kAlltrexxSection ? NSLocalizedString("ALLTREXX_FOOTER", comment: "") : nil
    }

    /// Rij 0: live delen aan/uit. Gekoppeld: rij 1 = bekijk live kaart, rij 2 = ontkoppelen.
    func cellForAlltrexxSection(at indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "AlltrexxCell")
        switch indexPath.row {
        case 0:
            cell.textLabel?.text = NSLocalizedString("ALLTREXX_SHARE_LIVE", comment: "")
            cell.detailTextLabel?.text = AlltrexxKoppeling.naam
            cell.accessoryType = AlltrexxKoppeling.actief ? .checkmark : .none
        case 1:
            cell.textLabel?.text = NSLocalizedString("ALLTREXX_VIEW_MAP", comment: "")
            cell.textLabel?.textColor = .systemBlue
        default:
            cell.textLabel?.text = NSLocalizedString("ALLTREXX_UNLINK", comment: "")
            cell.textLabel?.textColor = .systemRed
        }
        return cell
    }

    func didSelectAlltrexx(row: Int) {
        switch row {
        case 0:
            if AlltrexxKoppeling.actief {
                AlltrexxKoppeling.actief = false
                tableView.reloadSections(IndexSet(integer: kAlltrexxSection), with: .automatic)
            } else if AlltrexxKoppeling.isGekoppeld {
                AlltrexxKoppeling.actief = true
                tableView.reloadSections(IndexSet(integer: kAlltrexxSection), with: .automatic)
            } else {
                vraagBootnaamEnKoppel()
            }
        case 1:
            UIApplication.shared.open(AlltrexxKoppeling.liveKaartURL)
        default:
            vraagOntkoppelen(bron: tableView.cellForRow(at: IndexPath(row: row, section: kAlltrexxSection)))
        }
    }

    /// Ontkoppelen: alleen het delen stoppen, of ook alle gegevens op alltrexx.live wissen (AVG art. 17).
    private func vraagOntkoppelen(bron: UIView?) {
        let uitleg = String(format: NSLocalizedString("ALLTREXX_UNLINK_MESSAGE", comment: ""),
                            "https://cafferata.info/rnh-tracker/privacy.html")
        let sheet = UIAlertController(title: NSLocalizedString("ALLTREXX_UNLINK_TITLE", comment: ""),
                                      message: uitleg, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: NSLocalizedString("ALLTREXX_UNLINK_ONLY", comment: ""), style: .default) { [weak self] _ in
            AlltrexxKoppeling.ontkoppel()
            self?.tableView.reloadSections(IndexSet(integer: kAlltrexxSection), with: .automatic)
        })
        sheet.addAction(UIAlertAction(title: NSLocalizedString("ALLTREXX_UNLINK_DELETE", comment: ""), style: .destructive) { [weak self] _ in
            self?.bevestigWissen()
        })
        sheet.addAction(UIAlertAction(title: NSLocalizedString("CANCEL", comment: ""), style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = bron ?? view
            pop.sourceRect = (bron ?? view).bounds
        }
        present(sheet, animated: true)
    }

    private func bevestigWissen() {
        let alert = UIAlertController(title: nil,
                                      message: NSLocalizedString("ALLTREXX_DELETE_CONFIRM", comment: ""),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("CANCEL", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: NSLocalizedString("ALLTREXX_DELETE", comment: ""), style: .destructive) { [weak self] _ in
            AlltrexxKoppeling.verwijderAlleGegevens { resultaat in
                guard let self = self else { return }
                self.tableView.reloadSections(IndexSet(integer: kAlltrexxSection), with: .automatic)
                let melding: UIAlertController
                switch resultaat {
                case .success(let aantal):
                    let tekst = aantal.map { String(format: NSLocalizedString("ALLTREXX_DELETED_COUNT", comment: ""), $0) }
                        ?? NSLocalizedString("ALLTREXX_DELETED", comment: "")
                    melding = UIAlertController(title: "Alltrexx.live", message: tekst, preferredStyle: .alert)
                    melding.addAction(UIAlertAction(title: "OK", style: .default))
                case .failure(let fout):
                    melding = UIAlertController(title: "Alltrexx.live", message: fout.localizedDescription, preferredStyle: .alert)
                    melding.addAction(UIAlertAction(title: NSLocalizedString("CANCEL", comment: ""), style: .cancel))
                    melding.addAction(UIAlertAction(title: NSLocalizedString("ALLTREXX_RETRY", comment: ""), style: .default) { _ in
                        self.bevestigWissen()
                    })
                }
                self.present(melding, animated: true)
            }
        })
        present(alert, animated: true)
    }

    private func vraagBootnaamEnKoppel() {
        let alert = UIAlertController(title: NSLocalizedString("ALLTREXX_NAME_TITLE", comment: ""),
                                      message: NSLocalizedString("ALLTREXX_NAME_MESSAGE", comment: ""),
                                      preferredStyle: .alert)
        alert.addTextField { $0.placeholder = NSLocalizedString("ALLTREXX_NAME_PLACEHOLDER", comment: ""); $0.autocapitalizationType = .words }
        alert.addAction(UIAlertAction(title: NSLocalizedString("CANCEL", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: NSLocalizedString("ALLTREXX_LINK", comment: ""), style: .default) { [weak self] _ in
            let naam = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespaces) ?? ""
            guard !naam.isEmpty else { return }
            AlltrexxKoppeling.koppel(naam: naam) { resultaat in
                guard let self = self else { return }
                if case .failure(let fout) = resultaat {
                    let melding = UIAlertController(title: "Alltrexx.live", message: fout.localizedDescription, preferredStyle: .alert)
                    melding.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(melding, animated: true)
                }
                self.tableView.reloadData()
            }
        })
        present(alert, animated: true)
    }
}

