// GENERATED FILE — do not edit by hand.
// Regenerate after changing lib/l10n/app_en.arb:
//   dart run scripts/gen_map_overrides.dart
//
// Backing for the language-map feature (v1.10.0 WS4): every
// AppLocalizations string member reads the user map first and
// falls back to the built-in text. ICU plurals always fall back
// (custom maps are simple key->string in v1).
import '../l10n/app_localizations.dart';

/// English template catalog (key -> ARB text).
const Map<String, String> kFlowStringCatalog = {
  'navHome': 'Home',
  'navFolders': 'Folders',
  'navDevices': 'Devices',
  'navSettings': 'Settings',
  'commonCancel': 'Cancel',
  'commonClose': 'Close',
  'commonNoDetailReported': 'No detail was reported.',
  'commonOperationFailed': '{operation} failed',
  'statusConnectingToEngine': 'Connecting to engine…',
  'statusStarting': 'Starting…',
  'statusEngineDisabled': 'Engine disabled',
  'statusEngineNeedsAttention': 'Engine needs attention',
  'statusReadingEngineState': 'Reading engine state…',
  'statusIndexingFolders': 'Indexing folders',
  'statusSyncing': 'Syncing',
  'statusWaitingForChanges': 'Waiting for changes',
  'statusWaitingToConnect': 'Waiting to connect',
  'statusNoFoldersYet': 'No folders yet',
  'statusUpToDate': 'Up to date',
  'devicePauseAllTitle': 'Pause all devices?',
  'deviceResumeAllTitle': 'Resume all devices?',
  'devicePauseAllMessage': 'Stops all transfer with every known device until resumed. Folder data on disk is untouched.',
  'deviceResumeAllMessage': 'Resumes synchronization with every paused device.',
  'devicePauseAllConfirm': 'Pause all',
  'deviceResumeAllConfirm': 'Resume all',
  'devicePausingOperation': 'Pausing devices',
  'deviceResumingOperation': 'Resuming devices',
  'deviceAllPaused': 'All devices paused.',
  'deviceAllResumed': 'All devices resumed.',
  'deviceManageDisabledHint': 'Start the engine (Status tab) and wait for the REST connection before managing devices.',
  'deviceRemoveTitle': 'Remove device "{name}"?',
  'deviceRemoveMessage': 'This device is removed from Syncthing on THIS device only: folders shared with it stop syncing to it. Files on either device are NOT deleted, and the other device keeps syncing with its other peers.',
  'deviceRemoveAction': 'Remove device',
  'deviceRemovingOperation': 'Removing device',
  'deviceIgnorePairingTitle': 'Ignore pairing request?',
  'deviceIgnorePairingMessage': 'Ignores the request from "{name}". The device can try again later; ignoring does not notify it.',
  'deviceIgnoreAction': 'Ignore',
  'deviceIgnoringOperation': 'Ignoring request',
  'deviceUpdatingOperation': 'Updating device',
  'deviceScreenTitle': 'Devices',
  'deviceActionsTooltip': 'Device actions',
  'devicePauseAllMenu': 'Pause all devices',
  'deviceResumeAllMenu': 'Resume all devices',
  'deviceAddAction': 'Add device',
  'deviceLoadErrorTitle': 'Cannot read devices',
  'deviceThisDeviceSection': 'This device',
  'deviceIncomingRequestsSection': 'Incoming pairing requests',
  'deviceKnownDevicesSection': 'Known devices',
  'deviceEmptyState': 'No other devices yet. Add a device by its ID to pair, or wait for an incoming request after sharing this device ID.',
  'deviceLocalCardTitle': 'Syncthing Flow on this phone',
  'deviceIdCopied': 'Device ID copied.',
  'deviceCopyAction': 'Copy',
  'deviceHideQr': 'Hide QR',
  'deviceShowQr': 'Show QR',
  'deviceShareText': 'My Syncthing device ID: {deviceId}',
  'deviceSharingOperation': 'Sharing device ID',
  'deviceShareAction': 'Share',
  'deviceQrHint': 'Let the other device scan this (or share your ID).',
  'deviceQrFailed': 'QR failed: {error}',
  'deviceFromAddress': 'From {address}',
  'devicePairAcceptAction': 'Accept',
  'deviceStatusPaused': 'paused',
  'deviceStatusConnected': 'connected',
  'deviceStatusDisconnected': 'disconnected',
  'deviceViaAddress': 'via {address}',
  'deviceIntroducerTag': 'introducer',
  'deviceResumeTooltip': 'Resume device',
  'devicePauseTooltip': 'Pause device',
  'deviceFormEditTitle': 'Edit device',
  'deviceFormAcceptingPairing': 'Accepting the pairing request from "{name}".',
  'deviceFormFieldId': 'Device ID',
  'deviceFormFieldIdHelper': '56 characters, e.g. ABCDEFG-7 digits…',
  'deviceIdRequired': 'Device ID is required.',
  'deviceScanQrTooltip': 'Scan a QR code',
  'deviceFormFieldName': 'Name',
  'deviceFormFieldNameHint': 'e.g. Laptop',
  'deviceFormFieldAddresses': 'Addresses',
  'deviceFormFieldAddressesHelper': 'Comma separated. "dynamic" discovers automatically.',
  'deviceFormFieldCompression': 'Compression',
  'deviceCompressionMetadataOnly': 'Metadata only',
  'deviceCompressionAll': 'All data',
  'deviceCompressionOff': 'Off',
  'deviceIntroducerTitle': 'Introducer',
  'deviceIntroducerSubtitle': 'This device may introduce us to other devices it knows.',
  'deviceAutoAcceptTitle': 'Always accept folders',
  'deviceAutoAcceptSubtitle': 'Folders shared by this device are accepted automatically, without asking (engine autoAcceptFolders).',
  'deviceAllowedNetworksLabel': 'Allowed networks',
  'deviceAllowedNetworksHelper': 'Comma-separated CIDR list, e.g. 192.168.0.0/16. Empty = connect from any network (engine allowedNetworks).',
  'deviceUntrustedTitle': 'Untrusted device',
  'deviceUntrustedSubtitle': 'Mark this device as untrusted — its introductions and folder proposals require explicit approval (engine untrusted).',
  'deviceFormSaveChanges': 'Save changes',
  'deviceSavingOperation': 'Saving device',
  'deviceAddingOperation': 'Adding device',
  'detailResumingFolderOperation': 'Resuming folder',
  'detailPausingFolderOperation': 'Pausing folder',
  'detailRemoveFolderTitle': 'Remove folder "{name}"?',
  'detailRemoveFolderMessage': 'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in "{path}" are NOT deleted.',
  'detailRemoveFolderAction': 'Remove folder',
  'detailRemovingFolderOperation': 'Removing folder',
  'detailFolderRemovedTitle': 'Folder removed',
  'detailFolderRemovedMessage': 'This folder is no longer part of the configuration.',
  'detailResumeFolderTooltip': 'Resume folder',
  'detailPauseFolderTooltip': 'Pause folder',
  'detailEditFolderTooltip': 'Edit folder',
  'detailEngineInactiveTitle': 'Engine not active',
  'detailEngineInactiveMessage': 'Start the engine on the Status tab to browse this folder, inspect conflicts, and run sync operations.',
  'detailFilesReportedLabel': 'Files reported by the engine for this directory:',
  'detailTypeSendOnly': 'send only',
  'detailTypeReceiveOnly': 'receive only',
  'detailTypeSendReceive': 'send & receive',
  'detailPausedTag': 'paused',
  'detailNotSharedTag': 'not shared',
  'detailSharedWithCount': 'shared with {count} device(s)',
  'detailSyncStateLabel': 'Sync state: {state}',
  'detailStateNotRead': 'not read yet',
  'detailPausedChip': 'PAUSED',
  'detailFilesCount': '{inSync} / {total} files',
  'detailWaitingForRead': 'Waiting for the next dashboard read…',
  'detailSyncProgressSemantics': 'Folder sync progress {percent} percent',
  'detailProgressInSync': '{done} of {total} in sync with the global set',
  'detailProgressRemaining': ' · {bytes} remaining',
  'detailPullErrors': '{count} file(s) failed to pull — see Folder errors.',
  'detailReceiveOnlyNote': 'This receive-only folder has {count} locally changed file(s) ({bytes}). Revert discards them.',
  'detailSendOnlyNote': 'Send-only: this device never applies remote changes. Use Override to publish local changes to peers.',
  'detailRescanAction': 'Rescan',
  'detailIgnorePatternsButton': 'Ignore patterns',
  'detailFolderErrorsTitle': 'Folder errors',
  'detailOverrideAction': 'Override',
  'detailOverrideDialogTitle': 'Override this folder?',
  'detailOverrideDialogMessage': 'This folder is send-only. Override publishes THIS device\'\'s current local state as the global state: peers will adopt these files and versions, and remote changes that were never overridden are superseded. The engine performs the override after you confirm.',
  'detailRevertAction': 'Revert',
  'detailRevertDialogTitle': 'Revert this folder?',
  'detailRevertDialogMessage': 'This receive-only folder has {count} locally changed file(s). Revert discards the local changes and restores the global state — locally edited content that was never synced elsewhere is lost. The engine performs the revert after you confirm.',
  'detailRescanAccepted': 'Rescan accepted by the engine — the index updates as the scan completes.',
  'detailOverrideRequested': 'Override requested — the engine is publishing the local state; dashboard counters update as it completes.',
  'detailRevertCompleted': 'Revert completed — the folder reports no local changes anymore.',
  'detailNoFileErrors': 'The engine reports no per-file errors for this folder. (Errors also clear when the affected file syncs successfully.)',
  'detailReadFailed': 'Read failed.',
  'detailBreadcrumbRoot': 'Root',
  'detailConflictsBanner': '{count, plural, one{{count} conflict copy in this directory} other{{count} conflict copies in this directory}}',
  'detailConflictsSubtitle': 'Conflict copies appear when the same file changed on two devices. Both versions are kept — merge manually, then remove the copies.',
  'detailOnlyConflictsChip': 'Only conflicts',
  'detailOpeningRoot': 'Opening the folder root…',
  'detailListingErrorFallback': 'The listing could not be read.',
  'detailRetryAction': 'Retry',
  'detailNoConflictsInListing': 'No conflict copies in the current listing.',
  'detailEngineNoEntries': 'The engine reports no entries for this directory yet. The global index can take a few seconds to catch up with recent changes — or the directory is genuinely empty.',
  'detailRefreshAction': 'Refresh',
  'detailEntryFolderSemantics': 'Folder',
  'detailEntryFileSemantics': 'File',
  'detailSymlinkTag': 'symlink (not synced)',
  'detailSymlinkOperation': 'Symlink entry',
  'detailSymlinkMessage': 'Symlinks are not synchronized by Syncthing — only the link itself would (optionally) be recorded. There is no file content to inspect.',
  'detailModifiedAt': 'modified {time}',
  'detailConflictCopyNote': 'This is a conflict copy: the same file changed on two devices before they could sync. Keep the version you need and remove the other — both are normal files in the folder.',
  'detailGlobalVersionLabel': 'Global version',
  'detailLocalVersionLabel': 'Local version',
  'detailSyncStateRowLabel': 'Sync state',
  'detailSyncStateInSync': 'Local matches the global version',
  'detailSyncStateDiffers': 'Local differs from the global version',
  'detailSyncStateNotGlobal': 'Not part of the global set (or deleted)',
  'detailAvailableFromLabel': 'Available from',
  'detailNoAvailability': 'no other device can currently serve this file',
  'detailVersionDeleted': 'deleted',
  'detailVersionIgnored': 'ignored',
  'detailVersionInvalid': 'invalid',
  'detailVersionInfo': '{size}, modified {time}',
  'detailVersionModifiedBy': ' by {by}',
  'detailUnknownTime': 'unknown time',
  'fvisReadError': 'READ ERROR',
  'fvisPaused': 'PAUSED',
  'fvisNoData': 'NO DATA',
  'fvisInvalid': 'INVALID',
  'fvisError': 'ERROR',
  'fvisUpToDate': 'UP TO DATE',
  'fvisSyncing': 'SYNCING',
  'fvisScanning': 'SCANNING',
  'folderStartEngineHint': 'Start the engine (Status tab) and wait for the REST connection before managing folders.',
  'folderOpGrantStorageAccess': 'Granting storage access',
  'folderAllFilesAccessHint': 'Enable "All files access" for Syncthing Flow in the system page, then come back and pick the folder again.',
  'folderStorageDialogTitle': 'Storage access needed',
  'folderStorageDialogMessage': 'The sync engine needs read/write access to the folder you pick. Android requires "All files access" for Syncthing Flow. Grant it now?',
  'folderOpenSettings': 'Open settings',
  'folderRemoveConfirmTitle': 'Remove folder "{label}"?',
  'folderRemoveConfirmMessage': 'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in "{path}" are NOT deleted.',
  'folderConfirmRemove': 'Remove folder',
  'folderOpRemove': 'Removing folder',
  'folderOpUpdate': 'Updating folder',
  'folderIgnoreOfferTitle': 'Ignore folder offer?',
  'folderIgnoreOfferMessage': 'Ignores the "{label}" folder shared by this device. The offering device is notified and will not re-offer it; you can still accept a new offer later.',
  'folderIgnore': 'Ignore',
  'folderOpIgnoreOffer': 'Ignoring offer',
  'folderTitle': 'Folders',
  'folderAddButton': 'Add folder',
  'folderLoadErrorTitle': 'Cannot read folders',
  'folderEmptyHintManage': 'Add a folder to start syncing. You will pick its location with the system picker.',
  'folderEmptyHintStartEngine': 'The engine is not managing folders yet — start it first.',
  'folderOffersHeader': 'Incoming folder offers',
  'folderSyncingHeader': 'Syncing folders',
  'folderNoneConfigured': 'No folders configured yet.',
  'folderEmptyTitle': 'No folders yet',
  'folderOfferCardTitle': '"{title}" (id: {id})',
  'folderOfferedBy': 'Offered by {device}…',
  'folderAccept': 'Accept',
  'folderTypeSendOnly': 'send only',
  'folderTypeReceiveOnly': 'receive only',
  'folderTypeSendReceive': 'send & receive',
  'folderPullErrorsBadge': '{count} errors',
  'folderBytesOf': '{done} of {total}',
  'folderFilesCount': '{done} / {total} {count, plural, one{file} other{files}}',
  'folderPausedLabel': 'paused',
  'folderNotShared': 'not shared',
  'folderSharedWith': 'shared with {devices}',
  'folderTooltipEdit': 'Edit folder',
  'folderTooltipResume': 'Resume folder',
  'folderTooltipPause': 'Pause folder',
  'folderTooltipRemove': 'Remove folder',
  'folderFormEditTitle': 'Edit folder',
  'folderFormAddTitle': 'Add folder',
  'folderAcceptOfferNote': 'Accepting the folder offer "{name}" from {device}… — the folder ID is fixed by the offer.',
  'folderFieldLabel': 'Label',
  'folderFieldLabelHint': 'e.g. Photos',
  'folderFieldId': 'Folder ID',
  'folderFieldIdHelperFixed': 'Fixed for existing folders',
  'folderFieldIdHelperUnique': 'Unique, lowercase letters/digits/dashes',
  'folderIdRegenerate': 'Generate a new random folder ID',
  'folderFieldLocationFixed': 'Location (fixed)',
  'folderFieldLocationFixedHelper': 'The path of an existing folder cannot be changed here.',
  'folderFieldLocation': 'Location on this device',
  'folderFieldLocationHelper': 'Pick a directory via the button or type an absolute path.',
  'folderAppStorageHelper': 'App storage (no permissions needed): {dir}',
  'folderPickButton': 'Choose location…',
  'folderUseAppStorageButton': 'Use app storage',
  'folderSegmentSendReceive': 'Send & receive',
  'folderSegmentSendOnly': 'Send only',
  'folderSegmentReceiveOnly': 'Receive only',
  'folderWatchTitle': 'Watch for changes',
  'folderWatchSubtitle': 'Near-realtime syncing via filesystem watching',
  'folderShareHeader': 'Share with devices',
  'folderNoDevicesHint': 'No other devices configured yet. Add one on the Devices tab to sync this folder with it.',
  'folderFormSave': 'Save changes',
  'folderFormCreate': 'Create folder',
  'folderErrorIdRequired': 'Folder ID is required.',
  'folderErrorPickLocation': 'Pick a location for the folder.',
  'folderErrorIdInUse': 'Folder ID "{id}" is already in use.',
  'folderOpSaveFolder': 'Saving folder',
  'folderOpCreateFolder': 'Creating folder',
  'ignoreTitle': 'Ignore patterns',
  'ignoreSaveTooltip': 'Save patterns',
  'ignoreIntro': 'One pattern per line, saved to the folder\'\'s .stignore. Patterns are shared between devices. Examples:',
  'ignoreAppendTooltip': 'Append {pattern} to the patterns',
  'ignoreReadFailed': 'Read failed.',
  'ignoreRetry': 'Retry',
  'ignoreEmptyHint': 'No .stignore exists yet — enter patterns to create one',
  'ignorePatternsLabel': 'Patterns (one per line)',
  'ignoreSave': 'Save',
  'ignoreExpandedToggle': 'Engine-expanded ({count} patterns)',
  'ignoreEngineError': 'Engine pattern error: {error}',
  'ignoreExpandedExplainer': 'What the engine expands your patterns to (read-only, from the engine):',
  'ignoreOperationSave': 'Saving ignore patterns',
  'ignoreSavedWithEngineError': 'Saved — the engine reports a pattern problem: {error}',
  'ignoreSaved': 'Ignore patterns saved. New patterns apply on the next scan (use Rescan to apply immediately).',
  'qrScreenTitle': 'Scan device QR',
  'qrToggleTorchTooltip': 'Toggle torch',
  'qrScanHint': 'Point the camera at the other device\'\'s QR code (Status tab → device card, or the Web GUI).',
  'qrPermissionDenied': 'Camera access was denied. The scanner needs the camera to read QR codes — nothing is recorded or uploaded. You can grant access below, or type the device ID manually instead.',
  'qrScannerFailed': 'The scanner could not start: {error} ({detail}).',
  'qrNoFurtherDetail': 'no further detail',
  'qrTryAgain': 'Try again',
  'qrClose': 'Close',
  'settingsTitle': 'Settings',
  'settingsSyncthingSectionTitle': 'Syncthing settings',
  'settingsSyncthingSectionBody': 'Device name, discovery, relays, NAT traversal and transfer limits — configured natively, saved straight to the engine. A raw JSON editor covers every option Syncthing has.',
  'settingsOpenSyncthingSettings': 'Open Syncthing settings',
  'settingsHelpSectionTitle': 'Help & technical',
  'settingsTroubleshootButton': 'Troubleshoot',
  'settingsDiagnosticsButton': 'Diagnostics',
  'settingsBuildIdentityTitle': 'Build identity',
  'settingsUiBuildLabel': 'UI build',
  'settingsApkBuildLabel': 'APK build',
  'settingsApkBuildValue': 'v{version} (build {build})',
  'settingsApkBuildMismatch': '  — MISMATCH: stale APK',
  'settingsEngineSectionTitle': 'Engine',
  'settingsVersionLabel': 'Version',
  'settingsReading': 'reading…',
  'settingsStartEngineToRead': 'start the engine to read',
  'settingsEngineVersionValue': '{version} "{codename}"',
  'settingsPinnedLabel': 'Pinned',
  'settingsAbiLabel': 'ABI',
  'settingsBinaryLabel': 'Binary',
  'settingsDataDirLabel': 'Data dir',
  'settingsThisDeviceTitle': 'This device',
  'settingsDeviceIdLabel': 'Device ID',
  'settingsSyncOverviewTitle': 'Sync overview',
  'settingsStartEngineToReadConfig': 'Start the engine to read the live configuration.',
  'settingsFoldersLabel': 'Folders',
  'settingsRemoteDevicesLabel': 'Remote devices',
  'settingsSyncReadErrors': 'Some live reads failed — see the dashboard for details.',
  'settingsBackgroundTitle': 'Background',
  'settingsBackgroundExplainer': 'While the engine runs, a persistent foreground service keeps it alive and its notification truthful. The engine restarts itself if it stops responding (bounded retries), and resumes after a reboot or app update when it was running before. If the system still stops it, exempting the app from battery optimizations (next row) tells Android to leave the synchronization alone.',
  'settingsWebGuiTitle': 'Web GUI',
  'settingsWebGuiStateError': 'Web GUI unavailable: {error}',
  'settingsWebGuiExplainer': 'The engine ships its own web interface on this device. This opens it in your EXTERNAL browser — the app itself stays native, and your API key is never placed in the link. The browser will show the engine\'\'s self-signed-certificate warning (expected).',
  'settingsAddressLabel': 'Address',
  'settingsOpenInBrowser': 'Open in browser',
  'settingsStartEngineFirst': 'Start the engine first',
  'settingsBackupRestoreTitle': 'Backup & restore',
  'settingsBackupExplainer': 'A backup contains the engine configuration AND this device\'\'s identity (config.xml, certificates, private key). Restoring one replaces the whole configuration — always confirmed first, with a safety copy of the current files kept before anything is overwritten.',
  'settingsWorking': 'Working…',
  'settingsExportButton': 'Export configuration',
  'settingsImportButton': 'Import a backup',
  'settingsNothingToExport': 'Nothing to export yet: the engine configuration is created on first start.',
  'settingsNotificationsTitle': 'Notifications',
  'settingsPermissionStateError': 'Permission state unavailable: {error}',
  'settingsPermissionGrantedPre33': 'Granted (Android {sdkInt} — no runtime permission needed)',
  'settingsPermissionGranted': 'Granted',
  'settingsPermissionDenied': 'Denied — background notifications are hidden; the engine still runs',
  'settingsPermissionAskFailed': 'Could not ask: {error}',
  'settingsPermissionNotAsked': 'Not asked yet',
  'settingsAsking': 'Asking…',
  'settingsAskForPermission': 'Ask for permission',
  'settingsStorageTitle': 'Storage',
  'settingsStorageStateError': 'Storage state unavailable: {error}',
  'settingsStorageGranted': 'Granted — the engine can sync shared folders anywhere',
  'settingsStorageNotGranted': 'Not granted — pick folders in app storage, or grant access',
  'settingsAppStorageLabel': 'App storage',
  'settingsGrantStorage': 'Grant storage access',
  'settingsRetry': 'Retry',
  'settingsAboutTitle': 'About',
  'settingsAboutTagline': 'An independent Syncthing client for Android',
  'settingsAboutEngineVersion': 'Engine: Syncthing {version}',
  'settingsChangelogButton': 'Changelog',
  'settingsGitHubButton': 'GitHub',
  'settingsMackeosButton': 'mackeos.com',
  'settingsLicenseAppVersion': '{version} (build {build})',
  'settingsLicensesButton': 'Licenses',
  'settingsAboutLegal': '© 2026 mackeos — Syncthing Flow is an independent client for the Syncthing engine. It is not affiliated with or endorsed by the Syncthing project. The embedded engine is unmodified Syncthing v{engine}, licensed under MPL-2.0.',
  'settingsOperationBattery': 'Battery optimization',
  'settingsBatteryStateError': 'Battery-optimization state unavailable: {error}',
  'settingsBatteryExempted': 'Exempted — Android will not aggressively stop synchronization',
  'settingsBatteryOptimized': 'Optimized — Android MAY stop the engine under battery pressure',
  'settingsOpenBatterySettings': 'Open battery settings',
  'settingsRequestExemption': 'Request exemption',
  'settingsWebGuiConfirmTitle': 'Open the Web GUI in your browser?',
  'settingsWebGuiConfirmMessage': 'Opens {url} in your device browser (the engine\'\'s own web interface — not part of this app).\n\nThe browser will warn about an untrusted certificate: the engine uses a self-signed HTTPS certificate that this app pins. This is expected for a local address; accept it in the browser to continue. The API key is never placed in the link.',
  'settingsWebGuiConfirmOpen': 'Open browser',
  'settingsOperationOpenWebGui': 'Opening the Web GUI',
  'settingsWebGuiNotOpened': 'The browser did not open.',
  'settingsExportConfirmTitle': 'Export the engine configuration?',
  'settingsExportConfirmMessage': 'Writes the engine\'\'s configuration and identity (config.xml, certificates, private key) to a file you choose.\n\nThe file contains the engine\'\'s API key and private identity key — keep it private. Do not share it like you share a device ID.',
  'settingsExportConfirmAction': 'Choose location',
  'settingsBackupWritten': 'Backup written: {count} entries, {size} KB.',
  'settingsOperationExportConfig': 'Exporting configuration',
  'settingsOperationImportConfig': 'Importing configuration',
  'settingsImportNotABackup': 'The selected file is not a Syncthing Flow configuration backup (no config.xml inside).',
  'settingsImportConfirmTitle': 'Replace the engine configuration?',
  'settingsImportConfirmMessage': 'This backup holds {deviceCount} device(s) and {folderCount} folder(s).\n\nImporting REPLACES the entire engine configuration AND this device\'\'s identity: the device ID changes, existing peers must re-approve this device, and folder paths must exist on this device. Your current configuration is kept as a safety copy first. This cannot be applied while the engine is running.{runningWarning}',
  'settingsImportEngineRunningWarning': '\n\nThe engine is currently RUNNING — you will be asked to stop it first.',
  'settingsImportConfirmAction': 'Import and replace',
  'settingsStopToImportTitle': 'Stop the engine to import?',
  'settingsStopToImportMessage': 'The configuration can only be replaced while the engine is stopped. Stop the engine now and import? (After the import the engine stays stopped until you start it again.)',
  'settingsStopToImportAction': 'Stop engine and import',
  'settingsImportTimeoutError': 'The engine did not reach a stopped state in time; nothing was imported. Try again once the engine shows stopped.',
  'settingsImportedTitle': 'Configuration imported',
  'settingsImportedBody': 'The engine configuration was replaced. The previous files are kept in a pre-import-backup folder inside the app\'\'s data directory.\n\nThe engine is stopped — start it from the Status tab. If it was synced with other devices, they need to re-approve this device\'\'s new ID (shown on the Status tab).',
  'settingsUnderstood': 'Understood',
  'settingsOperationOpenLink': 'Opening the link',
  'settingsOpenLinkError': 'No app could open {uri}.',
  'settingsCopyTooltip': 'Copy {label}',
  'settingsCopied': '{label} copied',
  'settingsAppearanceTitle': 'Appearance',
  'settingsThemeLabel': 'Theme',
  'settingsThemeFollowSystem': 'Follow system',
  'settingsThemeLight': 'Light',
  'settingsThemeDark': 'Dark',
  'settingsColorsDark': 'Colors (dark theme)',
  'settingsColorsLight': 'Colors (light theme)',
  'settingsColorsHelperDark': 'Used when the dark theme is active',
  'settingsColorsHelperLight': 'Used when the light theme is active',
  'settingsLauncherLabel': 'Launcher icon',
  'settingsLauncherHelper': 'Node Ring finish on your home screen; some launchers refresh after a short delay',
  'settingsAppearanceNote': 'Colors apply instantly; the launcher icon switch may take a moment to appear on some devices.',
  'homeStartEngineToReadDeviceId': 'Start the engine to read this device ID.',
  'homeStartEngineToRescan': 'Start the engine and wait for the folder list to rescan.',
  'homeRescanRequested': 'Rescan requested for {count} folder(s).',
  'homeTooltipMyDeviceId': 'My device ID (QR)',
  'homeRecentActivity': 'Recent activity',
  'homeTooltipConnectionDetails': 'Connection details',
  'homeTooltipRescanAll': 'Rescan all folders',
  'homeStartupFailed': 'Startup failed',
  'homeEngineStatusSemantics': 'Engine status: {status}',
  'homeSemanticsOpenConnections': 'Open connection details',
  'homeDownloadLabel': 'DOWNLOAD',
  'homeUploadLabel': 'UPLOAD',
  'homeRateSemantics': '{label} rate {rate}, total {total}',
  'homeUnknown': 'unknown',
  'homeTotalMissing': 'total —',
  'homeTotalBytes': 'total {total}',
  'homeUptimeLabel': 'UPTIME',
  'homeSinceEngineStart': 'since engine start',
  'homeUptimeUnknownTooltip': 'Uptime unknown — start the engine.',
  'homeUptimeStartedTooltip': 'Engine started {startTime} · up {uptime}',
  'homeUptimeSemantics': 'Engine uptime {value}',
  'homeSemanticsStartEngine': 'Start engine',
  'homeStart': 'Start',
  'homeSemanticsStopEngine': 'Stop engine',
  'homeStop': 'Stop',
  'homeSemanticsRestartEngine': 'Restart engine',
  'homeRestart': 'Restart',
  'homeStartEngineForActivity': 'Start the engine to see live activity.',
  'homeWaitingForEvents': 'Waiting for engine events…',
  'homeDeviceIdTitle': 'Device ID',
  'homeQrHint': 'Let the other device scan this (or share your ID).',
  'homeDeviceIdCopied': 'Device ID copied.',
  'homeCopy': 'Copy',
  'homeShareMyDeviceId': 'My Syncthing device ID: {id}',
  'homeOpSharingDeviceId': 'Sharing device ID',
  'homeShare': 'Share',
  'homeRunningVersion': 'Running {version}',
  'homeErrorOccurredOn': 'Error occurred on {version}',
  'homeHideDetails': 'Hide details',
  'homeViewDetails': 'View details',
  'homeRetry': 'Retry',
  'homeOnboardingWelcome': 'Welcome to Syncthing Flow',
  'homeOnboardingIntro': 'This app runs the real Syncthing synchronization engine on your device. On first start it creates a unique engine identity (device ID) and a private configuration in this app\'\'s storage. Nothing is uploaded anywhere: synchronization only happens with devices you explicitly pair later.',
  'homeOnboardingNotifications': 'On Android 13+ the app will ask whether to allow notifications. The engine runs either way — the notification keeps the synchronization visible and protected in the background.',
  'homeOnboardingIdentityNote': 'The identity is generated only when you press the button below — nothing is created until then.',
  'homeOnboardingCreating': 'Creating configuration…',
  'homeOnboardingCreate': 'Create engine configuration',
  'homeStateWaitingRest': 'Waiting for the engine REST API to answer…',
  'homeStateStoppedExitCode': 'Engine stopped (exit code {exitCode}). Configuration preserved.',
  'homeStateStopped': 'Engine stopped. Configuration preserved.',
  'homeStateUnknownError': 'Unknown engine error.',
  'homeStateInitializing': 'Initializing…',
  'syncsetTitle': 'Syncthing settings',
  'syncsetThisDeviceTitle': 'This device',
  'syncsetDeviceNameLabel': 'Device name',
  'syncsetDeviceNameHelper': 'Shown to other devices you sync with. Saved separately and broadcast to all peers.',
  'syncsetSaving': 'Saving…',
  'syncsetSaveName': 'Save name',
  'syncsetDiscoveryTitle': 'Discovery & connections',
  'syncsetGlobalDiscoveryLabel': 'Global discovery',
  'syncsetGlobalDiscoveryHint': 'Announce this device to Syncthing\'\'s global discovery network so peers can find it behind NAT.',
  'syncsetLocalDiscoveryLabel': 'Local discovery',
  'syncsetLocalDiscoveryHint': 'Broadcast on the local network to find nearby devices without any infrastructure.',
  'syncsetRelaysLabel': 'Relays',
  'syncsetRelaysHint': 'Allow connecting through relay servers when a direct connection is impossible.',
  'syncsetNatLabel': 'NAT traversal (UPnP)',
  'syncsetNatHint': 'Ask the router to open a port automatically (UPnP / NAT-PMP).',
  'syncsetLimitLanLabel': 'Limit bandwidth in LAN',
  'syncsetLimitLanHint': 'Apply the transfer limits below to local-network devices too (they are exempt by default).',
  'syncsetListenLabel': 'Listen addresses',
  'syncsetBandwidthTitle': 'Bandwidth',
  'syncsetMaxSendLabel': 'Max send KiB/s',
  'syncsetMaxRecvLabel': 'Max receive KiB/s',
  'syncsetUnlimitedHelper': '0 = unlimited',
  'syncsetFolderOffersTitle': 'Folder offers',
  'syncsetShareBackLabel': 'Share back with folder owner',
  'syncsetShareBackHint': 'When you accept a folder offer, the offering device is pre-checked in the share list — the folder is shared back automatically, like the official Syncthing client.',
  'syncsetApplying': 'Applying…',
  'syncsetApplyConnectionSettings': 'Apply connection settings',
  'syncsetOperationSaveDeviceName': 'Saving the device name',
  'syncsetNameEmptyError': 'The device name cannot be empty.',
  'syncsetNameSaved': 'Device name saved — visible to all peers.',
  'syncsetOperationApplySettings': 'Applying settings',
  'syncsetSavedRestartRequired': 'Saved. The engine needs a restart to apply everything.',
  'syncsetSavedApplied': 'Settings saved and applied.',
  'syncsetInvalidJson': 'Invalid JSON: {message}',
  'syncsetRawMustBeObject': 'The options document must be a JSON object.',
  'syncsetOperationSaveRaw': 'Saving raw options',
  'syncsetRawSavedRestartRequired': 'Raw options saved. The engine needs a restart to apply everything.',
  'syncsetRawSavedApplied': 'Raw options saved and applied.',
  'syncsetRestartConfirmTitle': 'Restart the engine?',
  'syncsetRestartConfirmMessage': 'The engine restarts to apply the pending configuration. Active transfers pause and resume afterwards; nothing is lost.',
  'syncsetRestart': 'Restart',
  'syncsetOperationRestartEngine': 'Restarting the engine',
  'syncsetRestartRequiredBanner': 'A restart is required to fully apply configuration changes.',
  'syncsetRetry': 'Retry',
  'syncsetRawTitle': 'Raw options (JSON)',
  'syncsetEdited': 'edited',
  'syncsetRawExplainer': 'The complete engine options object. Everything here is documented in the Syncthing configuration reference. Saved with REPLACE semantics — removed keys are removed. The engine validates the schema and rejects invalid values verbatim.',
  'syncsetSaveRaw': 'Save raw options',
  'troubleTitle': 'Troubleshoot',
  'troubleTagline': 'Common problems, in plain words.',
  'troubleDeviceMissingSymptom': 'My other device doesn’t appear',
  'troubleDeviceMissingSolution': 'Both devices must be on the same network and running Syncthing with the engine started. If the other device is a phone on mobile data, it cannot be discovered — connect it to the same Wi-Fi, or add it manually by device ID.',
  'troubleWaitingToConnectSymptom': 'Folders stay “Waiting to connect”',
  'troubleWaitingToConnectSolution': 'The folder is shared, but the peer holding the data is not connected. Check that the peer is online and has accepted the folder share on their side.',
  'troubleBackgroundSyncSymptom': 'Syncing stops when the app is in the background',
  'troubleBackgroundSyncSolution': 'Android may be putting the app to sleep. Settings ▸ Background asks Android to exempt the engine from battery optimizations — that is the single most effective fix on most phones.',
  'troublePermissionSymptom': 'Folder errors mention permissions or missing paths',
  'troublePermissionSolution': 'The folder’s location must exist and be readable. If storage access was revoked, Settings ▸ Storage has the grant button; folders stored in app storage never lose access.',
  'troubleConflictSymptom': 'A sync conflict file appeared',
  'troubleConflictSolution': 'Conflicts are safe: the file was changed on two devices at once, so Syncthing kept both versions. The conflicted copy is marked “conflict” — compare them and delete the one you don’t want.',
  'troubleCertSymptom': 'The browser warns about the Web GUI certificate',
  'troubleCertSolution': 'Expected: the GUI uses the engine’s own locally-generated certificate instead of a paid one. It is safe on this device; the connection never leaves your phone.',
  'settingsLayoutDirectionLabel': 'Layout direction',
  'settingsLayoutDirectionHelper': 'Force the whole app left-to-right or right-to-left; system follows the app language.',
  'settingsLayoutDirectionSystem': 'System',
  'settingsLayoutDirectionLtr': 'Left to right',
  'settingsLayoutDirectionRtl': 'Right to left',
  'settingsLanguageSectionTitle': 'Language',
  'settingsLanguageLabel': 'App language',
  'settingsLanguageHelper': 'System follows the device language.',
  'settingsLanguageSystem': 'System language',
  'settingsLanguageEnglish': 'English',
  'settingsLanguagePersian': 'Persian',
  'settingsLanguageMapsRow': 'Custom language maps',
  'settingsLanguageMapsHelper': 'Run the app in any language: export the example map, edit the values, import it back. Missing keys fall back to English.',
  'lmapTitle': 'Language maps',
  'lmapIntro': 'Custom translations ride on top of the built-in languages. Export the example map (every app string in English), edit any values offline, then import the file back. Missing keys fall back to English; the app never needs a server. Maps are written for app version {version} but keep working after minor updates.',
  'lmapExportTemplateAction': 'Export example map',
  'lmapImportAction': 'Import map',
  'lmapEmpty': 'No custom maps installed yet. Export the example map, translate what you need, then import it.',
  'lmapCoveragePercent': '{percent}% translated',
  'lmapEntryCount': '{count} strings',
  'lmapWarningsCount': '{count} notes',
  'lmapRemoveTooltip': 'Remove this map',
  'lmapRemoveConfirmTitle': 'Remove language map?',
  'lmapRemoveConfirmMessage': 'The app stops using {name} ({code}) immediately. The file on your storage is not touched.',
  'lmapRemoveConfirmAction': 'Remove map',
  'lmapImportSuccessTitle': 'Map installed',
  'lmapImportSuccessBody': '{name} ({code}) is active: {percent} of the app strings translated, {notes} notes from validation.',
  'lmapExportSuccess': 'Example map saved. Edit meta.targetLanguage and the values, then import the file back.',
  'lmapOperationImport': 'Importing the language map',
  'lmapOperationExport': 'Exporting the example map',
  'settingsWifiOnlyLabel': 'Sync only on Wi-Fi',
  'settingsWifiOnlyHint': 'Pauses all folders automatically while the device has no Wi-Fi (Ethernet counts too). Resumes the moment Wi-Fi is back. Default off.',
  'settingsChargingOnlyLabel': 'Sync only while charging',
  'settingsChargingOnlyHint': 'Pauses all folders automatically while the device is unplugged. Resumes as soon as power is connected. Default off.',
  'settingsResumeAfterBootLabel': 'Resume after device restart',
  'settingsResumeAfterBootHint': 'When the phone reboots or the app updates, the engine starts again if it was running before. Default on.',
  'settingsEventsLabel': 'Sync event notifications',
  'settingsEventsHint': 'Notifies when a folder finishes syncing, when the engine had to restart itself, and when a new device asks to connect.',
  'settingsSuspendedWifi': 'Paused by Wi-Fi-only condition — waiting for Wi-Fi',
  'settingsSuspendedCharging': 'Paused by charging condition — waiting for power',
  'settingsSuspendedBoth': 'Paused by run conditions — waiting for Wi-Fi or power',
  'settingsSuspendedManual': 'Paused from the notification (Stop All) — Resume All starts it again',
  'settingsSuspendedGeneric': 'Folders are paused by a background rule',
  'settingsOemCardTitle': 'Manufacturer background restrictions',
  'settingsOemCardBody': 'Some manufacturers (Xiaomi, Huawei, Oppo, Vivo, Samsung…) force-stop background apps regardless of battery optimization. If synchronization stops while the app is closed, allow autostart and remove battery restrictions for Syncthing Flow in the manufacturer\'s own settings.',
  'settingsOemOpenButton': 'Open manufacturer settings',
  'settingsOemNotOpened': 'No manufacturer settings page could be opened on this device.',
  'settingsUpdatesTitle': 'Updates',
  'settingsUpdatesCheckNow': 'Check now',
  'settingsUpdatesChecking': 'Checking…',
  'settingsUpdatesAutoLabel': 'Check for updates weekly',
  'settingsUpdatesAutoHint': 'Contacts the release feed at most once a week. Off by default — the app never contacts anything unless you turn this on.',
  'settingsUpdatesNeverChecked': 'Not checked yet',
  'settingsUpdatesLastChecked': 'Last checked {when}',
  'settingsUpdatesUpToDate': 'You are on the latest version ({version})',
  'settingsUpdatesAvailable': 'Version {version} is available',
  'settingsUpdatesCheckFailedShort': 'The check did not go through',
  'settingsUpdatesOperation': 'Update check',
  'settingsUpdatesCurrentTitle': 'Up to date',
  'settingsUpdatesAvailableTitle': 'Update available',
  'settingsUpdatesReleased': 'Released {when}',
  'settingsUpdatesExpectedSha': 'Expected SHA-256',
  'settingsUpdatesDownload': 'Download APK',
  'settingsUpdatesButton': 'Check for update',
  'settingsUpdatesFoundShort': 'v{version} available',
  'settingsOpenWebGuiButton': 'Open Web GUI',
  'shareInboundTitle': 'Shared items',
  'shareInboundExplainer': 'These items were shared from another app. Pick a sync folder to copy them into.',
  'shareInboundSharedText': 'Shared text',
  'shareInboundChooseFolder': 'Destination folder',
  'shareInboundImport': 'Copy into folder',
  'shareInboundImporting': 'Copying…',
  'shareInboundDiscard': 'Discard',
  'shareInboundEmpty': 'Nothing was shared.',
  'shareInboundNoFolders': 'No sync folders yet — add one first.',
  'shareInboundImportSummary': '{count} item(s) copied',
  'shareInboundEngineOffTitle': 'The sync engine isn\'t running',
  'shareInboundEngineOffBody': 'Files are copied into the folder now; syncing starts once the engine runs.',
  'shareInboundCachedListNote': 'Showing your folders from the last run.',
  'shareInboundStartEngine': 'Start engine',
  'shareInboundEngineOffNoList': 'Your sync folders will appear here once the engine is running.',
  'folderVersioningTitle': 'File versioning',
  'folderVersioningHelper': 'Keeps safe copies when files are overwritten or deleted by syncing. Applies to changes arriving from other devices.',
  'folderVersioningKind': 'Versioning',
  'folderVersioningNone': 'Off',
  'folderVersioningSimple': 'Simple (keep N versions)',
  'folderVersioningTrashcan': 'Trash can (deleted files)',
  'folderVersioningStaggered': 'Staggered',
  'folderVersioningExternal': 'External command',
  'folderVersioningParamKeep': 'Versions to keep',
  'folderVersioningParamCleanout': 'Days to keep deleted files',
  'folderVersioningParamMaxAge': 'Days to keep old versions',
  'folderVersioningParamMaxAgeSeconds': 'Max age (seconds)',
  'folderVersioningParamCommand': 'Command',
  'folderVersioningParamDefaultNote': 'Leave empty for the engine default.',
  'folderVersioningParamInvalid': 'Enter a whole number.',
  'detailConflictsDeleteAll': 'Delete all {count} conflict copies',
  'detailConflictsDeleteAllTitle': 'Delete all conflict copies?',
  'detailConflictsDeleteAllBody': 'The {count} conflict copies in this listing will be removed from disk. The original files stay untouched.',
  'detailConflictsDeleteAllConfirm': 'Delete all copies',
  'detailConflictsDeleteAllOp': 'Delete all conflict copies',
  'detailConflictsResolveOp': 'Resolve conflict copy',
  'detailConflictsResolveTooltip': 'Conflict copy actions',
  'detailConflictsRestoreTitle': 'Restore this copy?',
  'detailConflictsRestoreBody': 'The content of this conflict copy replaces "{name}". The copy is removed afterwards.',
  'detailConflictsRestoreConfirm': 'Restore copy',
  'detailConflictsRestoreItem': 'Restore over original',
  'detailConflictsDeleteTitle': 'Delete this conflict copy?',
  'detailConflictsDeleteBody': '"{name}" will be removed from disk. The original file stays untouched.',
  'detailConflictsDeleteConfirm': 'Delete copy',
  'detailConflictsDeleteItem': 'Delete copy',
  'diagTitle': 'Diagnostics',
  'diagThisDeviceTitle': 'This device',
  'diagDeviceIdHint': 'Device identity appears after the engine has started once.',
  'diagCopyDeviceIdTooltip': 'Copy device ID',
  'diagDeviceIdCopied': 'Device ID copied',
  'diagRunningLine': 'Running {app} · engine v{engine}',
  'diagRestNotChecked': 'REST not checked yet',
  'diagRestAuthenticated': 'REST authenticated (X-API-Key accepted)',
  'diagRestRejected': 'REST rejected the API key',
  'diagRestUnreachable': 'REST unreachable',
  'diagRestRetryTooltip': 'Retry REST read',
  'diagEndpointLabel': 'Endpoint',
  'diagEndpointValue': 'https://{address} · TLS-pinned to engine cert',
  'diagEngineLabel': 'Engine',
  'diagAppBuildLabel': 'App build',
  'diagAppBuildValue': 'v{version} (build {code})',
  'diagAppBuildMismatch': '  — MISMATCH: APK is older than the UI expects',
  'diagLogTitle': 'Engine log',
  'diagLogLineCount': '{count} lines',
  'diagLogEmpty': 'No engine output yet. Start the engine to see its live log.',
  'diagLogCopyButton': 'Copy',
  'diagLogSaveButton': 'Save',
  'diagLogCopied': 'Engine log copied',
  'diagLogSaved': 'Engine log saved',
  'diagLogCopyFailed': 'Could not copy the engine log: {error}',
  'diagLogSaveFailed': 'Could not save the engine log: {error}',
  'settingsSecurityTitle': 'Security',
  'settingsSecurityExplainer': 'Protect the web interface of the engine with a username and password. Anyone on your Wi-Fi network can open the Web GUI in a browser — credentials keep them out. The in-app Web GUI asks for them once and then stays signed in.',
  'settingsSecurityStatusOn': 'GUI protection is on — user {user}',
  'settingsSecurityStatusOff': 'GUI protection is off',
  'settingsSecurityEngineOff': 'Start the engine to manage GUI access',
  'settingsSecurityUsername': 'Username',
  'settingsSecurityPassword': 'Password',
  'settingsSecurityPasswordKeep': 'New password (leave blank to keep the current one)',
  'settingsSecurityConfirm': 'Confirm password',
  'settingsSecuritySave': 'Save credentials',
  'settingsSecurityRemove': 'Remove',
  'settingsSecurityRemoveTitle': 'Remove GUI protection?',
  'settingsSecurityRemoveMessage': 'After this, anyone who can reach this device on the network can open the Web GUI without signing in.',
  'settingsSecurityRemoveConfirm': 'Remove',
  'settingsSecuritySaved': 'GUI credentials saved',
  'settingsSecurityRemoved': 'GUI protection removed',
  'settingsSecurityOpSave': 'Save GUI credentials',
  'settingsSecurityOpRemove': 'Remove GUI protection',
  'settingsSecurityIssueUser': 'Enter a username',
  'settingsSecurityIssuePassword': 'Enter a password',
  'settingsSecurityIssueConfirm': 'Passwords do not match',
  'settingsSecurityStateError': 'Could not read GUI access state: {error}',
  'folderAdvancedTitle': 'Advanced',
  'folderAdvancedPullOrder': 'Pull order',
  'folderAdvancedPullOrderHelper': 'Order in which out-of-date files are copied from other devices',
  'folderOrderRandom': 'Random (default)',
  'folderOrderAlphabetic': 'Alphabetic',
  'folderOrderNewestFirst': 'Newest first',
  'folderOrderOldestFirst': 'Oldest first',
  'folderOrderSmallestFirst': 'Smallest first',
  'folderOrderLargestFirst': 'Largest first',
  'folderAdvancedIgnorePerms': 'Ignore permissions',
  'folderAdvancedIgnorePermsHelper': 'Do not apply permission bits from other devices (recommended on Android storage)',
  'folderAdvancedMaxConflicts': 'Max conflict copies',
  'folderAdvancedMaxConflictsHelper': 'Copies kept per conflicting file. 0 disables conflict copies, -1 means unlimited, default 10',
  'folderAdvancedMaxConflictsInvalid': 'Enter a whole number of -1 or more',
  'folderAdvancedSummaryConflicts': 'Max conflicts ({count})',
  'deviceConnRelayTag': 'relay',
  'deviceConnDirectTag': 'direct',
  'settingsAboutPoweredBy': 'Powered by Syncthing · Built with Flutter',
  'licensesCoreTitle': 'Core',
  'licensesLibrariesTitle': 'Libraries',
  'licensesLibrariesButton': 'View all library licenses',
  'licensesViewLicense': 'View license',
  'licensesEngineRole': 'The sync engine, embedded as a child process — unmodified, pinned, and checksummed. Provenance: native/PROVENANCE.md.',
  'licensesFlutterRole': 'The UI framework this app is built with.',
  'licensesGoRole': 'The language runtime inside the engine binary.',
  'licensesLibrariesEmpty': 'No package licenses are registered.',
  'ignorePresetGroupVcs': 'Version control',
  'ignorePresetGroupTemp': 'Temp & lock files',
  'ignorePresetGroupCaches': 'Caches',
  'ignorePresetAdded': 'Added {count}.',
  'ignorePresetAlready': 'Already in the list.',
  'ignoreUndo': 'Undo',
  'folderBulkPausedAll': 'All {count} folders paused.',
  'folderBulkResumedAll': 'All {count} folders resumed.',
  'folderBulkPausePartial': 'Paused {done} of {total} folders — {error}',
  'folderBulkResumePartial': 'Resumed {done} of {total} folders — {error}',
  'folderAdvancedWatchDelay': 'Watch delay (seconds)',
  'folderAdvancedWatchDelayHelper': 'Seconds between a detected change and a rescan. Default 10.',
  'folderAdvancedWatchDelayInvalid': 'Enter a number of seconds of 0 or more',
  'folderAdvancedMinDiskFree': 'Min free disk',
  'folderAdvancedMinDiskFreeHelper': 'Pause syncing when free space falls below this. Default 1%.',
  'folderAdvancedMinDiskFreeInvalid': 'Enter a value of 0 or more',
  'folderAdvancedMinDiskFreeUnit': 'Unit',
  'folderAdvancedSummaryPullOrder': 'Pull order: {order}',
  'folderAdvancedSummaryOrderRandom': 'Random',
  'folderAdvancedSummaryIgnorePermsOn': 'Ignore permission (on)',
  'folderAdvancedSummaryIgnorePermsOff': 'Ignore permission (off)',
  'folderAdvancedSummaryWatchDelay': 'Watch delay ({seconds} s)',
  'folderAdvancedSummaryMinDiskFree': 'Min free disk ({value} {unit})',
  'deviceMaxRecvLabel': 'Max receive (KiB/s)',
  'deviceMaxSendLabel': 'Max send (KiB/s)',
  'deviceBandwidthUnlimitedHelper': '0 = unlimited',
  'deviceBandwidthInvalid': 'Enter a whole number of 0 or more',
  'appLockToggleTitle': 'Require screen unlock',
  'appLockToggleHelper': 'Lock the app behind the device\'s screen lock (biometric or PIN). The engine keeps syncing while the app is locked.',
  'appLockNoScreenLock': 'No device screen lock found — set one in Android settings to use this.',
  'appLockUnlockButton': 'Unlock',
  'appLockAuthReason': 'Unlock Syncthing Flow',
  'appLockLockedLabel': 'Locked',
  'settingsAboutPrivacy': 'No analytics, no telemetry. The app contacts api.github.com only when you check for updates; sync traffic follows your Syncthing configuration.',
};

/// Keys whose built-in text is an ICU plural — not overridable
// by v1 language maps (custom entries for them are ignored).
const Set<String> kFlowPluralKeys = {
  'detailConflictsBanner',
  'folderFilesCount',
};

/// An [AppLocalizations] whose members read [mapEntries] first
/// and fall back to [mapFallback] (the built-in instance for the
/// effective locale).
class MappedAppLocalizations extends AppLocalizations {
  MappedAppLocalizations(super.locale, this.mapFallback, this.mapEntries);

  final AppLocalizations mapFallback;
  final Map<String, String> mapEntries;

  String _plain(String key, String fb) => mapEntries[key] ?? fb;
  String _fmt(String key, String fb, Map<String, String> ph) {
    final template = mapEntries[key];
    if (template == null) return fb;
    var out = template;
    ph.forEach((name, value) { out = out.replaceAll('{$name}', value); });
    return out;
  }

  @override
  String get navHome => _plain('navHome', mapFallback.navHome);

  @override
  String get navFolders => _plain('navFolders', mapFallback.navFolders);

  @override
  String get navDevices => _plain('navDevices', mapFallback.navDevices);

  @override
  String get navSettings => _plain('navSettings', mapFallback.navSettings);

  @override
  String get commonCancel => _plain('commonCancel', mapFallback.commonCancel);

  @override
  String get commonClose => _plain('commonClose', mapFallback.commonClose);

  @override
  String get commonNoDetailReported => _plain('commonNoDetailReported', mapFallback.commonNoDetailReported);

  @override
  String commonOperationFailed(String operation) => _fmt('commonOperationFailed', mapFallback.commonOperationFailed(operation), {'operation': operation});

  @override
  String get statusConnectingToEngine => _plain('statusConnectingToEngine', mapFallback.statusConnectingToEngine);

  @override
  String get statusStarting => _plain('statusStarting', mapFallback.statusStarting);

  @override
  String get statusEngineDisabled => _plain('statusEngineDisabled', mapFallback.statusEngineDisabled);

  @override
  String get statusEngineNeedsAttention => _plain('statusEngineNeedsAttention', mapFallback.statusEngineNeedsAttention);

  @override
  String get statusReadingEngineState => _plain('statusReadingEngineState', mapFallback.statusReadingEngineState);

  @override
  String get statusIndexingFolders => _plain('statusIndexingFolders', mapFallback.statusIndexingFolders);

  @override
  String get statusSyncing => _plain('statusSyncing', mapFallback.statusSyncing);

  @override
  String get statusWaitingForChanges => _plain('statusWaitingForChanges', mapFallback.statusWaitingForChanges);

  @override
  String get statusWaitingToConnect => _plain('statusWaitingToConnect', mapFallback.statusWaitingToConnect);

  @override
  String get statusNoFoldersYet => _plain('statusNoFoldersYet', mapFallback.statusNoFoldersYet);

  @override
  String get statusUpToDate => _plain('statusUpToDate', mapFallback.statusUpToDate);

  @override
  String get devicePauseAllTitle => _plain('devicePauseAllTitle', mapFallback.devicePauseAllTitle);

  @override
  String get deviceResumeAllTitle => _plain('deviceResumeAllTitle', mapFallback.deviceResumeAllTitle);

  @override
  String get devicePauseAllMessage => _plain('devicePauseAllMessage', mapFallback.devicePauseAllMessage);

  @override
  String get deviceResumeAllMessage => _plain('deviceResumeAllMessage', mapFallback.deviceResumeAllMessage);

  @override
  String get devicePauseAllConfirm => _plain('devicePauseAllConfirm', mapFallback.devicePauseAllConfirm);

  @override
  String get deviceResumeAllConfirm => _plain('deviceResumeAllConfirm', mapFallback.deviceResumeAllConfirm);

  @override
  String get devicePausingOperation => _plain('devicePausingOperation', mapFallback.devicePausingOperation);

  @override
  String get deviceResumingOperation => _plain('deviceResumingOperation', mapFallback.deviceResumingOperation);

  @override
  String get deviceAllPaused => _plain('deviceAllPaused', mapFallback.deviceAllPaused);

  @override
  String get deviceAllResumed => _plain('deviceAllResumed', mapFallback.deviceAllResumed);

  @override
  String get deviceManageDisabledHint => _plain('deviceManageDisabledHint', mapFallback.deviceManageDisabledHint);

  @override
  String deviceRemoveTitle(String name) => _fmt('deviceRemoveTitle', mapFallback.deviceRemoveTitle(name), {'name': name});

  @override
  String get deviceRemoveMessage => _plain('deviceRemoveMessage', mapFallback.deviceRemoveMessage);

  @override
  String get deviceRemoveAction => _plain('deviceRemoveAction', mapFallback.deviceRemoveAction);

  @override
  String get deviceRemovingOperation => _plain('deviceRemovingOperation', mapFallback.deviceRemovingOperation);

  @override
  String get deviceIgnorePairingTitle => _plain('deviceIgnorePairingTitle', mapFallback.deviceIgnorePairingTitle);

  @override
  String deviceIgnorePairingMessage(String name) => _fmt('deviceIgnorePairingMessage', mapFallback.deviceIgnorePairingMessage(name), {'name': name});

  @override
  String get deviceIgnoreAction => _plain('deviceIgnoreAction', mapFallback.deviceIgnoreAction);

  @override
  String get deviceIgnoringOperation => _plain('deviceIgnoringOperation', mapFallback.deviceIgnoringOperation);

  @override
  String get deviceUpdatingOperation => _plain('deviceUpdatingOperation', mapFallback.deviceUpdatingOperation);

  @override
  String get deviceScreenTitle => _plain('deviceScreenTitle', mapFallback.deviceScreenTitle);

  @override
  String get deviceActionsTooltip => _plain('deviceActionsTooltip', mapFallback.deviceActionsTooltip);

  @override
  String get devicePauseAllMenu => _plain('devicePauseAllMenu', mapFallback.devicePauseAllMenu);

  @override
  String get deviceResumeAllMenu => _plain('deviceResumeAllMenu', mapFallback.deviceResumeAllMenu);

  @override
  String get deviceAddAction => _plain('deviceAddAction', mapFallback.deviceAddAction);

  @override
  String get deviceLoadErrorTitle => _plain('deviceLoadErrorTitle', mapFallback.deviceLoadErrorTitle);

  @override
  String get deviceThisDeviceSection => _plain('deviceThisDeviceSection', mapFallback.deviceThisDeviceSection);

  @override
  String get deviceIncomingRequestsSection => _plain('deviceIncomingRequestsSection', mapFallback.deviceIncomingRequestsSection);

  @override
  String get deviceKnownDevicesSection => _plain('deviceKnownDevicesSection', mapFallback.deviceKnownDevicesSection);

  @override
  String get deviceEmptyState => _plain('deviceEmptyState', mapFallback.deviceEmptyState);

  @override
  String get deviceLocalCardTitle => _plain('deviceLocalCardTitle', mapFallback.deviceLocalCardTitle);

  @override
  String get deviceIdCopied => _plain('deviceIdCopied', mapFallback.deviceIdCopied);

  @override
  String get deviceCopyAction => _plain('deviceCopyAction', mapFallback.deviceCopyAction);

  @override
  String get deviceHideQr => _plain('deviceHideQr', mapFallback.deviceHideQr);

  @override
  String get deviceShowQr => _plain('deviceShowQr', mapFallback.deviceShowQr);

  @override
  String deviceShareText(String deviceId) => _fmt('deviceShareText', mapFallback.deviceShareText(deviceId), {'deviceId': deviceId});

  @override
  String get deviceSharingOperation => _plain('deviceSharingOperation', mapFallback.deviceSharingOperation);

  @override
  String get deviceShareAction => _plain('deviceShareAction', mapFallback.deviceShareAction);

  @override
  String get deviceQrHint => _plain('deviceQrHint', mapFallback.deviceQrHint);

  @override
  String deviceQrFailed(String error) => _fmt('deviceQrFailed', mapFallback.deviceQrFailed(error), {'error': error});

  @override
  String deviceFromAddress(String address) => _fmt('deviceFromAddress', mapFallback.deviceFromAddress(address), {'address': address});

  @override
  String get devicePairAcceptAction => _plain('devicePairAcceptAction', mapFallback.devicePairAcceptAction);

  @override
  String get deviceStatusPaused => _plain('deviceStatusPaused', mapFallback.deviceStatusPaused);

  @override
  String get deviceStatusConnected => _plain('deviceStatusConnected', mapFallback.deviceStatusConnected);

  @override
  String get deviceStatusDisconnected => _plain('deviceStatusDisconnected', mapFallback.deviceStatusDisconnected);

  @override
  String deviceViaAddress(String address) => _fmt('deviceViaAddress', mapFallback.deviceViaAddress(address), {'address': address});

  @override
  String get deviceIntroducerTag => _plain('deviceIntroducerTag', mapFallback.deviceIntroducerTag);

  @override
  String get deviceResumeTooltip => _plain('deviceResumeTooltip', mapFallback.deviceResumeTooltip);

  @override
  String get devicePauseTooltip => _plain('devicePauseTooltip', mapFallback.devicePauseTooltip);

  @override
  String get deviceFormEditTitle => _plain('deviceFormEditTitle', mapFallback.deviceFormEditTitle);

  @override
  String deviceFormAcceptingPairing(String name) => _fmt('deviceFormAcceptingPairing', mapFallback.deviceFormAcceptingPairing(name), {'name': name});

  @override
  String get deviceFormFieldId => _plain('deviceFormFieldId', mapFallback.deviceFormFieldId);

  @override
  String get deviceFormFieldIdHelper => _plain('deviceFormFieldIdHelper', mapFallback.deviceFormFieldIdHelper);

  @override
  String get deviceIdRequired => _plain('deviceIdRequired', mapFallback.deviceIdRequired);

  @override
  String get deviceScanQrTooltip => _plain('deviceScanQrTooltip', mapFallback.deviceScanQrTooltip);

  @override
  String get deviceFormFieldName => _plain('deviceFormFieldName', mapFallback.deviceFormFieldName);

  @override
  String get deviceFormFieldNameHint => _plain('deviceFormFieldNameHint', mapFallback.deviceFormFieldNameHint);

  @override
  String get deviceFormFieldAddresses => _plain('deviceFormFieldAddresses', mapFallback.deviceFormFieldAddresses);

  @override
  String get deviceFormFieldAddressesHelper => _plain('deviceFormFieldAddressesHelper', mapFallback.deviceFormFieldAddressesHelper);

  @override
  String get deviceFormFieldCompression => _plain('deviceFormFieldCompression', mapFallback.deviceFormFieldCompression);

  @override
  String get deviceCompressionMetadataOnly => _plain('deviceCompressionMetadataOnly', mapFallback.deviceCompressionMetadataOnly);

  @override
  String get deviceCompressionAll => _plain('deviceCompressionAll', mapFallback.deviceCompressionAll);

  @override
  String get deviceCompressionOff => _plain('deviceCompressionOff', mapFallback.deviceCompressionOff);

  @override
  String get deviceIntroducerTitle => _plain('deviceIntroducerTitle', mapFallback.deviceIntroducerTitle);

  @override
  String get deviceIntroducerSubtitle => _plain('deviceIntroducerSubtitle', mapFallback.deviceIntroducerSubtitle);

  @override
  String get deviceAutoAcceptTitle => _plain('deviceAutoAcceptTitle', mapFallback.deviceAutoAcceptTitle);

  @override
  String get deviceAutoAcceptSubtitle => _plain('deviceAutoAcceptSubtitle', mapFallback.deviceAutoAcceptSubtitle);

  @override
  String get deviceAllowedNetworksLabel => _plain('deviceAllowedNetworksLabel', mapFallback.deviceAllowedNetworksLabel);

  @override
  String get deviceAllowedNetworksHelper => _plain('deviceAllowedNetworksHelper', mapFallback.deviceAllowedNetworksHelper);

  @override
  String get deviceUntrustedTitle => _plain('deviceUntrustedTitle', mapFallback.deviceUntrustedTitle);

  @override
  String get deviceUntrustedSubtitle => _plain('deviceUntrustedSubtitle', mapFallback.deviceUntrustedSubtitle);

  @override
  String get deviceFormSaveChanges => _plain('deviceFormSaveChanges', mapFallback.deviceFormSaveChanges);

  @override
  String get deviceSavingOperation => _plain('deviceSavingOperation', mapFallback.deviceSavingOperation);

  @override
  String get deviceAddingOperation => _plain('deviceAddingOperation', mapFallback.deviceAddingOperation);

  @override
  String get detailResumingFolderOperation => _plain('detailResumingFolderOperation', mapFallback.detailResumingFolderOperation);

  @override
  String get detailPausingFolderOperation => _plain('detailPausingFolderOperation', mapFallback.detailPausingFolderOperation);

  @override
  String detailRemoveFolderTitle(String name) => _fmt('detailRemoveFolderTitle', mapFallback.detailRemoveFolderTitle(name), {'name': name});

  @override
  String detailRemoveFolderMessage(String path) => _fmt('detailRemoveFolderMessage', mapFallback.detailRemoveFolderMessage(path), {'path': path});

  @override
  String get detailRemoveFolderAction => _plain('detailRemoveFolderAction', mapFallback.detailRemoveFolderAction);

  @override
  String get detailRemovingFolderOperation => _plain('detailRemovingFolderOperation', mapFallback.detailRemovingFolderOperation);

  @override
  String get detailFolderRemovedTitle => _plain('detailFolderRemovedTitle', mapFallback.detailFolderRemovedTitle);

  @override
  String get detailFolderRemovedMessage => _plain('detailFolderRemovedMessage', mapFallback.detailFolderRemovedMessage);

  @override
  String get detailResumeFolderTooltip => _plain('detailResumeFolderTooltip', mapFallback.detailResumeFolderTooltip);

  @override
  String get detailPauseFolderTooltip => _plain('detailPauseFolderTooltip', mapFallback.detailPauseFolderTooltip);

  @override
  String get detailEditFolderTooltip => _plain('detailEditFolderTooltip', mapFallback.detailEditFolderTooltip);

  @override
  String get detailEngineInactiveTitle => _plain('detailEngineInactiveTitle', mapFallback.detailEngineInactiveTitle);

  @override
  String get detailEngineInactiveMessage => _plain('detailEngineInactiveMessage', mapFallback.detailEngineInactiveMessage);

  @override
  String get detailFilesReportedLabel => _plain('detailFilesReportedLabel', mapFallback.detailFilesReportedLabel);

  @override
  String get detailTypeSendOnly => _plain('detailTypeSendOnly', mapFallback.detailTypeSendOnly);

  @override
  String get detailTypeReceiveOnly => _plain('detailTypeReceiveOnly', mapFallback.detailTypeReceiveOnly);

  @override
  String get detailTypeSendReceive => _plain('detailTypeSendReceive', mapFallback.detailTypeSendReceive);

  @override
  String get detailPausedTag => _plain('detailPausedTag', mapFallback.detailPausedTag);

  @override
  String get detailNotSharedTag => _plain('detailNotSharedTag', mapFallback.detailNotSharedTag);

  @override
  String detailSharedWithCount(int count) => _fmt('detailSharedWithCount', mapFallback.detailSharedWithCount(count), {'count': count.toString()});

  @override
  String detailSyncStateLabel(String state) => _fmt('detailSyncStateLabel', mapFallback.detailSyncStateLabel(state), {'state': state});

  @override
  String get detailStateNotRead => _plain('detailStateNotRead', mapFallback.detailStateNotRead);

  @override
  String get detailPausedChip => _plain('detailPausedChip', mapFallback.detailPausedChip);

  @override
  String detailFilesCount(String inSync, String total) => _fmt('detailFilesCount', mapFallback.detailFilesCount(inSync, total), {'inSync': inSync, 'total': total});

  @override
  String get detailWaitingForRead => _plain('detailWaitingForRead', mapFallback.detailWaitingForRead);

  @override
  String detailSyncProgressSemantics(int percent) => _fmt('detailSyncProgressSemantics', mapFallback.detailSyncProgressSemantics(percent), {'percent': percent.toString()});

  @override
  String detailProgressInSync(String done, String total) => _fmt('detailProgressInSync', mapFallback.detailProgressInSync(done, total), {'done': done, 'total': total});

  @override
  String detailProgressRemaining(String bytes) => _fmt('detailProgressRemaining', mapFallback.detailProgressRemaining(bytes), {'bytes': bytes});

  @override
  String detailPullErrors(int count) => _fmt('detailPullErrors', mapFallback.detailPullErrors(count), {'count': count.toString()});

  @override
  String detailReceiveOnlyNote(int count, String bytes) => _fmt('detailReceiveOnlyNote', mapFallback.detailReceiveOnlyNote(count, bytes), {'count': count.toString(), 'bytes': bytes});

  @override
  String get detailSendOnlyNote => _plain('detailSendOnlyNote', mapFallback.detailSendOnlyNote);

  @override
  String get detailRescanAction => _plain('detailRescanAction', mapFallback.detailRescanAction);

  @override
  String get detailIgnorePatternsButton => _plain('detailIgnorePatternsButton', mapFallback.detailIgnorePatternsButton);

  @override
  String get detailFolderErrorsTitle => _plain('detailFolderErrorsTitle', mapFallback.detailFolderErrorsTitle);

  @override
  String get detailOverrideAction => _plain('detailOverrideAction', mapFallback.detailOverrideAction);

  @override
  String get detailOverrideDialogTitle => _plain('detailOverrideDialogTitle', mapFallback.detailOverrideDialogTitle);

  @override
  String get detailOverrideDialogMessage => _plain('detailOverrideDialogMessage', mapFallback.detailOverrideDialogMessage);

  @override
  String get detailRevertAction => _plain('detailRevertAction', mapFallback.detailRevertAction);

  @override
  String get detailRevertDialogTitle => _plain('detailRevertDialogTitle', mapFallback.detailRevertDialogTitle);

  @override
  String detailRevertDialogMessage(int count) => _fmt('detailRevertDialogMessage', mapFallback.detailRevertDialogMessage(count), {'count': count.toString()});

  @override
  String get detailRescanAccepted => _plain('detailRescanAccepted', mapFallback.detailRescanAccepted);

  @override
  String get detailOverrideRequested => _plain('detailOverrideRequested', mapFallback.detailOverrideRequested);

  @override
  String get detailRevertCompleted => _plain('detailRevertCompleted', mapFallback.detailRevertCompleted);

  @override
  String get detailNoFileErrors => _plain('detailNoFileErrors', mapFallback.detailNoFileErrors);

  @override
  String get detailReadFailed => _plain('detailReadFailed', mapFallback.detailReadFailed);

  @override
  String get detailBreadcrumbRoot => _plain('detailBreadcrumbRoot', mapFallback.detailBreadcrumbRoot);

  @override
  String detailConflictsBanner(int count) => mapFallback.detailConflictsBanner(count); // ICU plural: built-in only (v1)

  @override
  String get detailConflictsSubtitle => _plain('detailConflictsSubtitle', mapFallback.detailConflictsSubtitle);

  @override
  String get detailOnlyConflictsChip => _plain('detailOnlyConflictsChip', mapFallback.detailOnlyConflictsChip);

  @override
  String get detailOpeningRoot => _plain('detailOpeningRoot', mapFallback.detailOpeningRoot);

  @override
  String get detailListingErrorFallback => _plain('detailListingErrorFallback', mapFallback.detailListingErrorFallback);

  @override
  String get detailRetryAction => _plain('detailRetryAction', mapFallback.detailRetryAction);

  @override
  String get detailNoConflictsInListing => _plain('detailNoConflictsInListing', mapFallback.detailNoConflictsInListing);

  @override
  String get detailEngineNoEntries => _plain('detailEngineNoEntries', mapFallback.detailEngineNoEntries);

  @override
  String get detailRefreshAction => _plain('detailRefreshAction', mapFallback.detailRefreshAction);

  @override
  String get detailEntryFolderSemantics => _plain('detailEntryFolderSemantics', mapFallback.detailEntryFolderSemantics);

  @override
  String get detailEntryFileSemantics => _plain('detailEntryFileSemantics', mapFallback.detailEntryFileSemantics);

  @override
  String get detailSymlinkTag => _plain('detailSymlinkTag', mapFallback.detailSymlinkTag);

  @override
  String get detailSymlinkOperation => _plain('detailSymlinkOperation', mapFallback.detailSymlinkOperation);

  @override
  String get detailSymlinkMessage => _plain('detailSymlinkMessage', mapFallback.detailSymlinkMessage);

  @override
  String detailModifiedAt(String time) => _fmt('detailModifiedAt', mapFallback.detailModifiedAt(time), {'time': time});

  @override
  String get detailConflictCopyNote => _plain('detailConflictCopyNote', mapFallback.detailConflictCopyNote);

  @override
  String get detailGlobalVersionLabel => _plain('detailGlobalVersionLabel', mapFallback.detailGlobalVersionLabel);

  @override
  String get detailLocalVersionLabel => _plain('detailLocalVersionLabel', mapFallback.detailLocalVersionLabel);

  @override
  String get detailSyncStateRowLabel => _plain('detailSyncStateRowLabel', mapFallback.detailSyncStateRowLabel);

  @override
  String get detailSyncStateInSync => _plain('detailSyncStateInSync', mapFallback.detailSyncStateInSync);

  @override
  String get detailSyncStateDiffers => _plain('detailSyncStateDiffers', mapFallback.detailSyncStateDiffers);

  @override
  String get detailSyncStateNotGlobal => _plain('detailSyncStateNotGlobal', mapFallback.detailSyncStateNotGlobal);

  @override
  String get detailAvailableFromLabel => _plain('detailAvailableFromLabel', mapFallback.detailAvailableFromLabel);

  @override
  String get detailNoAvailability => _plain('detailNoAvailability', mapFallback.detailNoAvailability);

  @override
  String get detailVersionDeleted => _plain('detailVersionDeleted', mapFallback.detailVersionDeleted);

  @override
  String get detailVersionIgnored => _plain('detailVersionIgnored', mapFallback.detailVersionIgnored);

  @override
  String get detailVersionInvalid => _plain('detailVersionInvalid', mapFallback.detailVersionInvalid);

  @override
  String detailVersionInfo(String size, String time) => _fmt('detailVersionInfo', mapFallback.detailVersionInfo(size, time), {'size': size, 'time': time});

  @override
  String detailVersionModifiedBy(String by) => _fmt('detailVersionModifiedBy', mapFallback.detailVersionModifiedBy(by), {'by': by});

  @override
  String get detailUnknownTime => _plain('detailUnknownTime', mapFallback.detailUnknownTime);

  @override
  String get fvisReadError => _plain('fvisReadError', mapFallback.fvisReadError);

  @override
  String get fvisPaused => _plain('fvisPaused', mapFallback.fvisPaused);

  @override
  String get fvisNoData => _plain('fvisNoData', mapFallback.fvisNoData);

  @override
  String get fvisInvalid => _plain('fvisInvalid', mapFallback.fvisInvalid);

  @override
  String get fvisError => _plain('fvisError', mapFallback.fvisError);

  @override
  String get fvisUpToDate => _plain('fvisUpToDate', mapFallback.fvisUpToDate);

  @override
  String get fvisSyncing => _plain('fvisSyncing', mapFallback.fvisSyncing);

  @override
  String get fvisScanning => _plain('fvisScanning', mapFallback.fvisScanning);

  @override
  String get folderStartEngineHint => _plain('folderStartEngineHint', mapFallback.folderStartEngineHint);

  @override
  String get folderOpGrantStorageAccess => _plain('folderOpGrantStorageAccess', mapFallback.folderOpGrantStorageAccess);

  @override
  String get folderAllFilesAccessHint => _plain('folderAllFilesAccessHint', mapFallback.folderAllFilesAccessHint);

  @override
  String get folderStorageDialogTitle => _plain('folderStorageDialogTitle', mapFallback.folderStorageDialogTitle);

  @override
  String get folderStorageDialogMessage => _plain('folderStorageDialogMessage', mapFallback.folderStorageDialogMessage);

  @override
  String get folderOpenSettings => _plain('folderOpenSettings', mapFallback.folderOpenSettings);

  @override
  String folderRemoveConfirmTitle(String label) => _fmt('folderRemoveConfirmTitle', mapFallback.folderRemoveConfirmTitle(label), {'label': label});

  @override
  String folderRemoveConfirmMessage(String path) => _fmt('folderRemoveConfirmMessage', mapFallback.folderRemoveConfirmMessage(path), {'path': path});

  @override
  String get folderConfirmRemove => _plain('folderConfirmRemove', mapFallback.folderConfirmRemove);

  @override
  String get folderOpRemove => _plain('folderOpRemove', mapFallback.folderOpRemove);

  @override
  String get folderOpUpdate => _plain('folderOpUpdate', mapFallback.folderOpUpdate);

  @override
  String get folderIgnoreOfferTitle => _plain('folderIgnoreOfferTitle', mapFallback.folderIgnoreOfferTitle);

  @override
  String folderIgnoreOfferMessage(String label) => _fmt('folderIgnoreOfferMessage', mapFallback.folderIgnoreOfferMessage(label), {'label': label});

  @override
  String get folderIgnore => _plain('folderIgnore', mapFallback.folderIgnore);

  @override
  String get folderOpIgnoreOffer => _plain('folderOpIgnoreOffer', mapFallback.folderOpIgnoreOffer);

  @override
  String get folderTitle => _plain('folderTitle', mapFallback.folderTitle);

  @override
  String get folderAddButton => _plain('folderAddButton', mapFallback.folderAddButton);

  @override
  String get folderLoadErrorTitle => _plain('folderLoadErrorTitle', mapFallback.folderLoadErrorTitle);

  @override
  String get folderEmptyHintManage => _plain('folderEmptyHintManage', mapFallback.folderEmptyHintManage);

  @override
  String get folderEmptyHintStartEngine => _plain('folderEmptyHintStartEngine', mapFallback.folderEmptyHintStartEngine);

  @override
  String get folderOffersHeader => _plain('folderOffersHeader', mapFallback.folderOffersHeader);

  @override
  String get folderSyncingHeader => _plain('folderSyncingHeader', mapFallback.folderSyncingHeader);

  @override
  String get folderNoneConfigured => _plain('folderNoneConfigured', mapFallback.folderNoneConfigured);

  @override
  String get folderEmptyTitle => _plain('folderEmptyTitle', mapFallback.folderEmptyTitle);

  @override
  String folderOfferCardTitle(String id, String title) => _fmt('folderOfferCardTitle', mapFallback.folderOfferCardTitle(id, title), {'id': id, 'title': title});

  @override
  String folderOfferedBy(String device) => _fmt('folderOfferedBy', mapFallback.folderOfferedBy(device), {'device': device});

  @override
  String get folderAccept => _plain('folderAccept', mapFallback.folderAccept);

  @override
  String get folderTypeSendOnly => _plain('folderTypeSendOnly', mapFallback.folderTypeSendOnly);

  @override
  String get folderTypeReceiveOnly => _plain('folderTypeReceiveOnly', mapFallback.folderTypeReceiveOnly);

  @override
  String get folderTypeSendReceive => _plain('folderTypeSendReceive', mapFallback.folderTypeSendReceive);

  @override
  String folderPullErrorsBadge(int count) => _fmt('folderPullErrorsBadge', mapFallback.folderPullErrorsBadge(count), {'count': count.toString()});

  @override
  String folderBytesOf(String done, String total) => _fmt('folderBytesOf', mapFallback.folderBytesOf(done, total), {'done': done, 'total': total});

  @override
  String folderFilesCount(int count, String done, String total) => mapFallback.folderFilesCount(count, done, total); // ICU plural: built-in only (v1)

  @override
  String get folderPausedLabel => _plain('folderPausedLabel', mapFallback.folderPausedLabel);

  @override
  String get folderNotShared => _plain('folderNotShared', mapFallback.folderNotShared);

  @override
  String folderSharedWith(String devices) => _fmt('folderSharedWith', mapFallback.folderSharedWith(devices), {'devices': devices});

  @override
  String get folderTooltipEdit => _plain('folderTooltipEdit', mapFallback.folderTooltipEdit);

  @override
  String get folderTooltipResume => _plain('folderTooltipResume', mapFallback.folderTooltipResume);

  @override
  String get folderTooltipPause => _plain('folderTooltipPause', mapFallback.folderTooltipPause);

  @override
  String get folderTooltipRemove => _plain('folderTooltipRemove', mapFallback.folderTooltipRemove);

  @override
  String get folderFormEditTitle => _plain('folderFormEditTitle', mapFallback.folderFormEditTitle);

  @override
  String get folderFormAddTitle => _plain('folderFormAddTitle', mapFallback.folderFormAddTitle);

  @override
  String folderAcceptOfferNote(String device, String name) => _fmt('folderAcceptOfferNote', mapFallback.folderAcceptOfferNote(device, name), {'device': device, 'name': name});

  @override
  String get folderFieldLabel => _plain('folderFieldLabel', mapFallback.folderFieldLabel);

  @override
  String get folderFieldLabelHint => _plain('folderFieldLabelHint', mapFallback.folderFieldLabelHint);

  @override
  String get folderFieldId => _plain('folderFieldId', mapFallback.folderFieldId);

  @override
  String get folderFieldIdHelperFixed => _plain('folderFieldIdHelperFixed', mapFallback.folderFieldIdHelperFixed);

  @override
  String get folderFieldIdHelperUnique => _plain('folderFieldIdHelperUnique', mapFallback.folderFieldIdHelperUnique);

  @override
  String get folderIdRegenerate => _plain('folderIdRegenerate', mapFallback.folderIdRegenerate);

  @override
  String get folderFieldLocationFixed => _plain('folderFieldLocationFixed', mapFallback.folderFieldLocationFixed);

  @override
  String get folderFieldLocationFixedHelper => _plain('folderFieldLocationFixedHelper', mapFallback.folderFieldLocationFixedHelper);

  @override
  String get folderFieldLocation => _plain('folderFieldLocation', mapFallback.folderFieldLocation);

  @override
  String get folderFieldLocationHelper => _plain('folderFieldLocationHelper', mapFallback.folderFieldLocationHelper);

  @override
  String folderAppStorageHelper(String dir) => _fmt('folderAppStorageHelper', mapFallback.folderAppStorageHelper(dir), {'dir': dir});

  @override
  String get folderPickButton => _plain('folderPickButton', mapFallback.folderPickButton);

  @override
  String get folderUseAppStorageButton => _plain('folderUseAppStorageButton', mapFallback.folderUseAppStorageButton);

  @override
  String get folderSegmentSendReceive => _plain('folderSegmentSendReceive', mapFallback.folderSegmentSendReceive);

  @override
  String get folderSegmentSendOnly => _plain('folderSegmentSendOnly', mapFallback.folderSegmentSendOnly);

  @override
  String get folderSegmentReceiveOnly => _plain('folderSegmentReceiveOnly', mapFallback.folderSegmentReceiveOnly);

  @override
  String get folderWatchTitle => _plain('folderWatchTitle', mapFallback.folderWatchTitle);

  @override
  String get folderWatchSubtitle => _plain('folderWatchSubtitle', mapFallback.folderWatchSubtitle);

  @override
  String get folderShareHeader => _plain('folderShareHeader', mapFallback.folderShareHeader);

  @override
  String get folderNoDevicesHint => _plain('folderNoDevicesHint', mapFallback.folderNoDevicesHint);

  @override
  String get folderFormSave => _plain('folderFormSave', mapFallback.folderFormSave);

  @override
  String get folderFormCreate => _plain('folderFormCreate', mapFallback.folderFormCreate);

  @override
  String get folderErrorIdRequired => _plain('folderErrorIdRequired', mapFallback.folderErrorIdRequired);

  @override
  String get folderErrorPickLocation => _plain('folderErrorPickLocation', mapFallback.folderErrorPickLocation);

  @override
  String folderErrorIdInUse(String id) => _fmt('folderErrorIdInUse', mapFallback.folderErrorIdInUse(id), {'id': id});

  @override
  String get folderOpSaveFolder => _plain('folderOpSaveFolder', mapFallback.folderOpSaveFolder);

  @override
  String get folderOpCreateFolder => _plain('folderOpCreateFolder', mapFallback.folderOpCreateFolder);

  @override
  String get ignoreTitle => _plain('ignoreTitle', mapFallback.ignoreTitle);

  @override
  String get ignoreSaveTooltip => _plain('ignoreSaveTooltip', mapFallback.ignoreSaveTooltip);

  @override
  String get ignoreIntro => _plain('ignoreIntro', mapFallback.ignoreIntro);

  @override
  String ignoreAppendTooltip(String pattern) => _fmt('ignoreAppendTooltip', mapFallback.ignoreAppendTooltip(pattern), {'pattern': pattern});

  @override
  String get ignoreReadFailed => _plain('ignoreReadFailed', mapFallback.ignoreReadFailed);

  @override
  String get ignoreRetry => _plain('ignoreRetry', mapFallback.ignoreRetry);

  @override
  String get ignoreEmptyHint => _plain('ignoreEmptyHint', mapFallback.ignoreEmptyHint);

  @override
  String get ignorePatternsLabel => _plain('ignorePatternsLabel', mapFallback.ignorePatternsLabel);

  @override
  String get ignoreSave => _plain('ignoreSave', mapFallback.ignoreSave);

  @override
  String ignoreExpandedToggle(int count) => _fmt('ignoreExpandedToggle', mapFallback.ignoreExpandedToggle(count), {'count': count.toString()});

  @override
  String ignoreEngineError(String error) => _fmt('ignoreEngineError', mapFallback.ignoreEngineError(error), {'error': error});

  @override
  String get ignoreExpandedExplainer => _plain('ignoreExpandedExplainer', mapFallback.ignoreExpandedExplainer);

  @override
  String get ignoreOperationSave => _plain('ignoreOperationSave', mapFallback.ignoreOperationSave);

  @override
  String ignoreSavedWithEngineError(String error) => _fmt('ignoreSavedWithEngineError', mapFallback.ignoreSavedWithEngineError(error), {'error': error});

  @override
  String get ignoreSaved => _plain('ignoreSaved', mapFallback.ignoreSaved);

  @override
  String get qrScreenTitle => _plain('qrScreenTitle', mapFallback.qrScreenTitle);

  @override
  String get qrToggleTorchTooltip => _plain('qrToggleTorchTooltip', mapFallback.qrToggleTorchTooltip);

  @override
  String get qrScanHint => _plain('qrScanHint', mapFallback.qrScanHint);

  @override
  String get qrPermissionDenied => _plain('qrPermissionDenied', mapFallback.qrPermissionDenied);

  @override
  String qrScannerFailed(String error, String detail) => _fmt('qrScannerFailed', mapFallback.qrScannerFailed(error, detail), {'error': error, 'detail': detail});

  @override
  String get qrNoFurtherDetail => _plain('qrNoFurtherDetail', mapFallback.qrNoFurtherDetail);

  @override
  String get qrTryAgain => _plain('qrTryAgain', mapFallback.qrTryAgain);

  @override
  String get qrClose => _plain('qrClose', mapFallback.qrClose);

  @override
  String get settingsTitle => _plain('settingsTitle', mapFallback.settingsTitle);

  @override
  String get settingsSyncthingSectionTitle => _plain('settingsSyncthingSectionTitle', mapFallback.settingsSyncthingSectionTitle);

  @override
  String get settingsSyncthingSectionBody => _plain('settingsSyncthingSectionBody', mapFallback.settingsSyncthingSectionBody);

  @override
  String get settingsOpenSyncthingSettings => _plain('settingsOpenSyncthingSettings', mapFallback.settingsOpenSyncthingSettings);

  @override
  String get settingsHelpSectionTitle => _plain('settingsHelpSectionTitle', mapFallback.settingsHelpSectionTitle);

  @override
  String get settingsTroubleshootButton => _plain('settingsTroubleshootButton', mapFallback.settingsTroubleshootButton);

  @override
  String get settingsDiagnosticsButton => _plain('settingsDiagnosticsButton', mapFallback.settingsDiagnosticsButton);

  @override
  String get settingsBuildIdentityTitle => _plain('settingsBuildIdentityTitle', mapFallback.settingsBuildIdentityTitle);

  @override
  String get settingsUiBuildLabel => _plain('settingsUiBuildLabel', mapFallback.settingsUiBuildLabel);

  @override
  String get settingsApkBuildLabel => _plain('settingsApkBuildLabel', mapFallback.settingsApkBuildLabel);

  @override
  String settingsApkBuildValue(String version, int build) => _fmt('settingsApkBuildValue', mapFallback.settingsApkBuildValue(version, build), {'version': version, 'build': build.toString()});

  @override
  String get settingsApkBuildMismatch => _plain('settingsApkBuildMismatch', mapFallback.settingsApkBuildMismatch);

  @override
  String get settingsEngineSectionTitle => _plain('settingsEngineSectionTitle', mapFallback.settingsEngineSectionTitle);

  @override
  String get settingsVersionLabel => _plain('settingsVersionLabel', mapFallback.settingsVersionLabel);

  @override
  String get settingsReading => _plain('settingsReading', mapFallback.settingsReading);

  @override
  String get settingsStartEngineToRead => _plain('settingsStartEngineToRead', mapFallback.settingsStartEngineToRead);

  @override
  String settingsEngineVersionValue(String version, String codename) => _fmt('settingsEngineVersionValue', mapFallback.settingsEngineVersionValue(version, codename), {'version': version, 'codename': codename});

  @override
  String get settingsPinnedLabel => _plain('settingsPinnedLabel', mapFallback.settingsPinnedLabel);

  @override
  String get settingsAbiLabel => _plain('settingsAbiLabel', mapFallback.settingsAbiLabel);

  @override
  String get settingsBinaryLabel => _plain('settingsBinaryLabel', mapFallback.settingsBinaryLabel);

  @override
  String get settingsDataDirLabel => _plain('settingsDataDirLabel', mapFallback.settingsDataDirLabel);

  @override
  String get settingsThisDeviceTitle => _plain('settingsThisDeviceTitle', mapFallback.settingsThisDeviceTitle);

  @override
  String get settingsDeviceIdLabel => _plain('settingsDeviceIdLabel', mapFallback.settingsDeviceIdLabel);

  @override
  String get settingsSyncOverviewTitle => _plain('settingsSyncOverviewTitle', mapFallback.settingsSyncOverviewTitle);

  @override
  String get settingsStartEngineToReadConfig => _plain('settingsStartEngineToReadConfig', mapFallback.settingsStartEngineToReadConfig);

  @override
  String get settingsFoldersLabel => _plain('settingsFoldersLabel', mapFallback.settingsFoldersLabel);

  @override
  String get settingsRemoteDevicesLabel => _plain('settingsRemoteDevicesLabel', mapFallback.settingsRemoteDevicesLabel);

  @override
  String get settingsSyncReadErrors => _plain('settingsSyncReadErrors', mapFallback.settingsSyncReadErrors);

  @override
  String get settingsBackgroundTitle => _plain('settingsBackgroundTitle', mapFallback.settingsBackgroundTitle);

  @override
  String get settingsBackgroundExplainer => _plain('settingsBackgroundExplainer', mapFallback.settingsBackgroundExplainer);

  @override
  String get settingsWebGuiTitle => _plain('settingsWebGuiTitle', mapFallback.settingsWebGuiTitle);

  @override
  String settingsWebGuiStateError(String error) => _fmt('settingsWebGuiStateError', mapFallback.settingsWebGuiStateError(error), {'error': error});

  @override
  String get settingsWebGuiExplainer => _plain('settingsWebGuiExplainer', mapFallback.settingsWebGuiExplainer);

  @override
  String get settingsAddressLabel => _plain('settingsAddressLabel', mapFallback.settingsAddressLabel);

  @override
  String get settingsOpenInBrowser => _plain('settingsOpenInBrowser', mapFallback.settingsOpenInBrowser);

  @override
  String get settingsStartEngineFirst => _plain('settingsStartEngineFirst', mapFallback.settingsStartEngineFirst);

  @override
  String get settingsBackupRestoreTitle => _plain('settingsBackupRestoreTitle', mapFallback.settingsBackupRestoreTitle);

  @override
  String get settingsBackupExplainer => _plain('settingsBackupExplainer', mapFallback.settingsBackupExplainer);

  @override
  String get settingsWorking => _plain('settingsWorking', mapFallback.settingsWorking);

  @override
  String get settingsExportButton => _plain('settingsExportButton', mapFallback.settingsExportButton);

  @override
  String get settingsImportButton => _plain('settingsImportButton', mapFallback.settingsImportButton);

  @override
  String get settingsNothingToExport => _plain('settingsNothingToExport', mapFallback.settingsNothingToExport);

  @override
  String get settingsNotificationsTitle => _plain('settingsNotificationsTitle', mapFallback.settingsNotificationsTitle);

  @override
  String settingsPermissionStateError(String error) => _fmt('settingsPermissionStateError', mapFallback.settingsPermissionStateError(error), {'error': error});

  @override
  String settingsPermissionGrantedPre33(int sdkInt) => _fmt('settingsPermissionGrantedPre33', mapFallback.settingsPermissionGrantedPre33(sdkInt), {'sdkInt': sdkInt.toString()});

  @override
  String get settingsPermissionGranted => _plain('settingsPermissionGranted', mapFallback.settingsPermissionGranted);

  @override
  String get settingsPermissionDenied => _plain('settingsPermissionDenied', mapFallback.settingsPermissionDenied);

  @override
  String settingsPermissionAskFailed(String error) => _fmt('settingsPermissionAskFailed', mapFallback.settingsPermissionAskFailed(error), {'error': error});

  @override
  String get settingsPermissionNotAsked => _plain('settingsPermissionNotAsked', mapFallback.settingsPermissionNotAsked);

  @override
  String get settingsAsking => _plain('settingsAsking', mapFallback.settingsAsking);

  @override
  String get settingsAskForPermission => _plain('settingsAskForPermission', mapFallback.settingsAskForPermission);

  @override
  String get settingsStorageTitle => _plain('settingsStorageTitle', mapFallback.settingsStorageTitle);

  @override
  String settingsStorageStateError(String error) => _fmt('settingsStorageStateError', mapFallback.settingsStorageStateError(error), {'error': error});

  @override
  String get settingsStorageGranted => _plain('settingsStorageGranted', mapFallback.settingsStorageGranted);

  @override
  String get settingsStorageNotGranted => _plain('settingsStorageNotGranted', mapFallback.settingsStorageNotGranted);

  @override
  String get settingsAppStorageLabel => _plain('settingsAppStorageLabel', mapFallback.settingsAppStorageLabel);

  @override
  String get settingsGrantStorage => _plain('settingsGrantStorage', mapFallback.settingsGrantStorage);

  @override
  String get settingsRetry => _plain('settingsRetry', mapFallback.settingsRetry);

  @override
  String get settingsAboutTitle => _plain('settingsAboutTitle', mapFallback.settingsAboutTitle);

  @override
  String get settingsAboutTagline => _plain('settingsAboutTagline', mapFallback.settingsAboutTagline);

  @override
  String settingsAboutEngineVersion(String version) => _fmt('settingsAboutEngineVersion', mapFallback.settingsAboutEngineVersion(version), {'version': version});

  @override
  String get settingsChangelogButton => _plain('settingsChangelogButton', mapFallback.settingsChangelogButton);

  @override
  String get settingsGitHubButton => _plain('settingsGitHubButton', mapFallback.settingsGitHubButton);

  @override
  String get settingsMackeosButton => _plain('settingsMackeosButton', mapFallback.settingsMackeosButton);

  @override
  String settingsLicenseAppVersion(String version, String build) => _fmt('settingsLicenseAppVersion', mapFallback.settingsLicenseAppVersion(version, build), {'version': version, 'build': build});

  @override
  String get settingsLicensesButton => _plain('settingsLicensesButton', mapFallback.settingsLicensesButton);

  @override
  String settingsAboutLegal(String engine) => _fmt('settingsAboutLegal', mapFallback.settingsAboutLegal(engine), {'engine': engine});

  @override
  String get settingsOperationBattery => _plain('settingsOperationBattery', mapFallback.settingsOperationBattery);

  @override
  String settingsBatteryStateError(String error) => _fmt('settingsBatteryStateError', mapFallback.settingsBatteryStateError(error), {'error': error});

  @override
  String get settingsBatteryExempted => _plain('settingsBatteryExempted', mapFallback.settingsBatteryExempted);

  @override
  String get settingsBatteryOptimized => _plain('settingsBatteryOptimized', mapFallback.settingsBatteryOptimized);

  @override
  String get settingsOpenBatterySettings => _plain('settingsOpenBatterySettings', mapFallback.settingsOpenBatterySettings);

  @override
  String get settingsRequestExemption => _plain('settingsRequestExemption', mapFallback.settingsRequestExemption);

  @override
  String get settingsWebGuiConfirmTitle => _plain('settingsWebGuiConfirmTitle', mapFallback.settingsWebGuiConfirmTitle);

  @override
  String settingsWebGuiConfirmMessage(String url) => _fmt('settingsWebGuiConfirmMessage', mapFallback.settingsWebGuiConfirmMessage(url), {'url': url});

  @override
  String get settingsWebGuiConfirmOpen => _plain('settingsWebGuiConfirmOpen', mapFallback.settingsWebGuiConfirmOpen);

  @override
  String get settingsOperationOpenWebGui => _plain('settingsOperationOpenWebGui', mapFallback.settingsOperationOpenWebGui);

  @override
  String get settingsWebGuiNotOpened => _plain('settingsWebGuiNotOpened', mapFallback.settingsWebGuiNotOpened);

  @override
  String get settingsExportConfirmTitle => _plain('settingsExportConfirmTitle', mapFallback.settingsExportConfirmTitle);

  @override
  String get settingsExportConfirmMessage => _plain('settingsExportConfirmMessage', mapFallback.settingsExportConfirmMessage);

  @override
  String get settingsExportConfirmAction => _plain('settingsExportConfirmAction', mapFallback.settingsExportConfirmAction);

  @override
  String settingsBackupWritten(int count, String size) => _fmt('settingsBackupWritten', mapFallback.settingsBackupWritten(count, size), {'count': count.toString(), 'size': size});

  @override
  String get settingsOperationExportConfig => _plain('settingsOperationExportConfig', mapFallback.settingsOperationExportConfig);

  @override
  String get settingsOperationImportConfig => _plain('settingsOperationImportConfig', mapFallback.settingsOperationImportConfig);

  @override
  String get settingsImportNotABackup => _plain('settingsImportNotABackup', mapFallback.settingsImportNotABackup);

  @override
  String get settingsImportConfirmTitle => _plain('settingsImportConfirmTitle', mapFallback.settingsImportConfirmTitle);

  @override
  String settingsImportConfirmMessage(int deviceCount, int folderCount, String runningWarning) => _fmt('settingsImportConfirmMessage', mapFallback.settingsImportConfirmMessage(deviceCount, folderCount, runningWarning), {'deviceCount': deviceCount.toString(), 'folderCount': folderCount.toString(), 'runningWarning': runningWarning});

  @override
  String get settingsImportEngineRunningWarning => _plain('settingsImportEngineRunningWarning', mapFallback.settingsImportEngineRunningWarning);

  @override
  String get settingsImportConfirmAction => _plain('settingsImportConfirmAction', mapFallback.settingsImportConfirmAction);

  @override
  String get settingsStopToImportTitle => _plain('settingsStopToImportTitle', mapFallback.settingsStopToImportTitle);

  @override
  String get settingsStopToImportMessage => _plain('settingsStopToImportMessage', mapFallback.settingsStopToImportMessage);

  @override
  String get settingsStopToImportAction => _plain('settingsStopToImportAction', mapFallback.settingsStopToImportAction);

  @override
  String get settingsImportTimeoutError => _plain('settingsImportTimeoutError', mapFallback.settingsImportTimeoutError);

  @override
  String get settingsImportedTitle => _plain('settingsImportedTitle', mapFallback.settingsImportedTitle);

  @override
  String get settingsImportedBody => _plain('settingsImportedBody', mapFallback.settingsImportedBody);

  @override
  String get settingsUnderstood => _plain('settingsUnderstood', mapFallback.settingsUnderstood);

  @override
  String get settingsOperationOpenLink => _plain('settingsOperationOpenLink', mapFallback.settingsOperationOpenLink);

  @override
  String settingsOpenLinkError(String uri) => _fmt('settingsOpenLinkError', mapFallback.settingsOpenLinkError(uri), {'uri': uri});

  @override
  String settingsCopyTooltip(String label) => _fmt('settingsCopyTooltip', mapFallback.settingsCopyTooltip(label), {'label': label});

  @override
  String settingsCopied(String label) => _fmt('settingsCopied', mapFallback.settingsCopied(label), {'label': label});

  @override
  String get settingsAppearanceTitle => _plain('settingsAppearanceTitle', mapFallback.settingsAppearanceTitle);

  @override
  String get settingsThemeLabel => _plain('settingsThemeLabel', mapFallback.settingsThemeLabel);

  @override
  String get settingsThemeFollowSystem => _plain('settingsThemeFollowSystem', mapFallback.settingsThemeFollowSystem);

  @override
  String get settingsThemeLight => _plain('settingsThemeLight', mapFallback.settingsThemeLight);

  @override
  String get settingsThemeDark => _plain('settingsThemeDark', mapFallback.settingsThemeDark);

  @override
  String get settingsColorsDark => _plain('settingsColorsDark', mapFallback.settingsColorsDark);

  @override
  String get settingsColorsLight => _plain('settingsColorsLight', mapFallback.settingsColorsLight);

  @override
  String get settingsColorsHelperDark => _plain('settingsColorsHelperDark', mapFallback.settingsColorsHelperDark);

  @override
  String get settingsColorsHelperLight => _plain('settingsColorsHelperLight', mapFallback.settingsColorsHelperLight);

  @override
  String get settingsLauncherLabel => _plain('settingsLauncherLabel', mapFallback.settingsLauncherLabel);

  @override
  String get settingsLauncherHelper => _plain('settingsLauncherHelper', mapFallback.settingsLauncherHelper);

  @override
  String get settingsAppearanceNote => _plain('settingsAppearanceNote', mapFallback.settingsAppearanceNote);

  @override
  String get homeStartEngineToReadDeviceId => _plain('homeStartEngineToReadDeviceId', mapFallback.homeStartEngineToReadDeviceId);

  @override
  String get homeStartEngineToRescan => _plain('homeStartEngineToRescan', mapFallback.homeStartEngineToRescan);

  @override
  String homeRescanRequested(int count) => _fmt('homeRescanRequested', mapFallback.homeRescanRequested(count), {'count': count.toString()});

  @override
  String get homeTooltipMyDeviceId => _plain('homeTooltipMyDeviceId', mapFallback.homeTooltipMyDeviceId);

  @override
  String get homeRecentActivity => _plain('homeRecentActivity', mapFallback.homeRecentActivity);

  @override
  String get homeTooltipConnectionDetails => _plain('homeTooltipConnectionDetails', mapFallback.homeTooltipConnectionDetails);

  @override
  String get homeTooltipRescanAll => _plain('homeTooltipRescanAll', mapFallback.homeTooltipRescanAll);

  @override
  String get homeStartupFailed => _plain('homeStartupFailed', mapFallback.homeStartupFailed);

  @override
  String homeEngineStatusSemantics(String status) => _fmt('homeEngineStatusSemantics', mapFallback.homeEngineStatusSemantics(status), {'status': status});

  @override
  String get homeSemanticsOpenConnections => _plain('homeSemanticsOpenConnections', mapFallback.homeSemanticsOpenConnections);

  @override
  String get homeDownloadLabel => _plain('homeDownloadLabel', mapFallback.homeDownloadLabel);

  @override
  String get homeUploadLabel => _plain('homeUploadLabel', mapFallback.homeUploadLabel);

  @override
  String homeRateSemantics(String label, String rate, String total) => _fmt('homeRateSemantics', mapFallback.homeRateSemantics(label, rate, total), {'label': label, 'rate': rate, 'total': total});

  @override
  String get homeUnknown => _plain('homeUnknown', mapFallback.homeUnknown);

  @override
  String get homeTotalMissing => _plain('homeTotalMissing', mapFallback.homeTotalMissing);

  @override
  String homeTotalBytes(String total) => _fmt('homeTotalBytes', mapFallback.homeTotalBytes(total), {'total': total});

  @override
  String get homeUptimeLabel => _plain('homeUptimeLabel', mapFallback.homeUptimeLabel);

  @override
  String get homeSinceEngineStart => _plain('homeSinceEngineStart', mapFallback.homeSinceEngineStart);

  @override
  String get homeUptimeUnknownTooltip => _plain('homeUptimeUnknownTooltip', mapFallback.homeUptimeUnknownTooltip);

  @override
  String homeUptimeStartedTooltip(String startTime, String uptime) => _fmt('homeUptimeStartedTooltip', mapFallback.homeUptimeStartedTooltip(startTime, uptime), {'startTime': startTime, 'uptime': uptime});

  @override
  String homeUptimeSemantics(String value) => _fmt('homeUptimeSemantics', mapFallback.homeUptimeSemantics(value), {'value': value});

  @override
  String get homeSemanticsStartEngine => _plain('homeSemanticsStartEngine', mapFallback.homeSemanticsStartEngine);

  @override
  String get homeStart => _plain('homeStart', mapFallback.homeStart);

  @override
  String get homeSemanticsStopEngine => _plain('homeSemanticsStopEngine', mapFallback.homeSemanticsStopEngine);

  @override
  String get homeStop => _plain('homeStop', mapFallback.homeStop);

  @override
  String get homeSemanticsRestartEngine => _plain('homeSemanticsRestartEngine', mapFallback.homeSemanticsRestartEngine);

  @override
  String get homeRestart => _plain('homeRestart', mapFallback.homeRestart);

  @override
  String get homeStartEngineForActivity => _plain('homeStartEngineForActivity', mapFallback.homeStartEngineForActivity);

  @override
  String get homeWaitingForEvents => _plain('homeWaitingForEvents', mapFallback.homeWaitingForEvents);

  @override
  String get homeDeviceIdTitle => _plain('homeDeviceIdTitle', mapFallback.homeDeviceIdTitle);

  @override
  String get homeQrHint => _plain('homeQrHint', mapFallback.homeQrHint);

  @override
  String get homeDeviceIdCopied => _plain('homeDeviceIdCopied', mapFallback.homeDeviceIdCopied);

  @override
  String get homeCopy => _plain('homeCopy', mapFallback.homeCopy);

  @override
  String homeShareMyDeviceId(String id) => _fmt('homeShareMyDeviceId', mapFallback.homeShareMyDeviceId(id), {'id': id});

  @override
  String get homeOpSharingDeviceId => _plain('homeOpSharingDeviceId', mapFallback.homeOpSharingDeviceId);

  @override
  String get homeShare => _plain('homeShare', mapFallback.homeShare);

  @override
  String homeRunningVersion(String version) => _fmt('homeRunningVersion', mapFallback.homeRunningVersion(version), {'version': version});

  @override
  String homeErrorOccurredOn(String version) => _fmt('homeErrorOccurredOn', mapFallback.homeErrorOccurredOn(version), {'version': version});

  @override
  String get homeHideDetails => _plain('homeHideDetails', mapFallback.homeHideDetails);

  @override
  String get homeViewDetails => _plain('homeViewDetails', mapFallback.homeViewDetails);

  @override
  String get homeRetry => _plain('homeRetry', mapFallback.homeRetry);

  @override
  String get homeOnboardingWelcome => _plain('homeOnboardingWelcome', mapFallback.homeOnboardingWelcome);

  @override
  String get homeOnboardingIntro => _plain('homeOnboardingIntro', mapFallback.homeOnboardingIntro);

  @override
  String get homeOnboardingNotifications => _plain('homeOnboardingNotifications', mapFallback.homeOnboardingNotifications);

  @override
  String get homeOnboardingIdentityNote => _plain('homeOnboardingIdentityNote', mapFallback.homeOnboardingIdentityNote);

  @override
  String get homeOnboardingCreating => _plain('homeOnboardingCreating', mapFallback.homeOnboardingCreating);

  @override
  String get homeOnboardingCreate => _plain('homeOnboardingCreate', mapFallback.homeOnboardingCreate);

  @override
  String get homeStateWaitingRest => _plain('homeStateWaitingRest', mapFallback.homeStateWaitingRest);

  @override
  String homeStateStoppedExitCode(int exitCode) => _fmt('homeStateStoppedExitCode', mapFallback.homeStateStoppedExitCode(exitCode), {'exitCode': exitCode.toString()});

  @override
  String get homeStateStopped => _plain('homeStateStopped', mapFallback.homeStateStopped);

  @override
  String get homeStateUnknownError => _plain('homeStateUnknownError', mapFallback.homeStateUnknownError);

  @override
  String get homeStateInitializing => _plain('homeStateInitializing', mapFallback.homeStateInitializing);

  @override
  String get syncsetTitle => _plain('syncsetTitle', mapFallback.syncsetTitle);

  @override
  String get syncsetThisDeviceTitle => _plain('syncsetThisDeviceTitle', mapFallback.syncsetThisDeviceTitle);

  @override
  String get syncsetDeviceNameLabel => _plain('syncsetDeviceNameLabel', mapFallback.syncsetDeviceNameLabel);

  @override
  String get syncsetDeviceNameHelper => _plain('syncsetDeviceNameHelper', mapFallback.syncsetDeviceNameHelper);

  @override
  String get syncsetSaving => _plain('syncsetSaving', mapFallback.syncsetSaving);

  @override
  String get syncsetSaveName => _plain('syncsetSaveName', mapFallback.syncsetSaveName);

  @override
  String get syncsetDiscoveryTitle => _plain('syncsetDiscoveryTitle', mapFallback.syncsetDiscoveryTitle);

  @override
  String get syncsetGlobalDiscoveryLabel => _plain('syncsetGlobalDiscoveryLabel', mapFallback.syncsetGlobalDiscoveryLabel);

  @override
  String get syncsetGlobalDiscoveryHint => _plain('syncsetGlobalDiscoveryHint', mapFallback.syncsetGlobalDiscoveryHint);

  @override
  String get syncsetLocalDiscoveryLabel => _plain('syncsetLocalDiscoveryLabel', mapFallback.syncsetLocalDiscoveryLabel);

  @override
  String get syncsetLocalDiscoveryHint => _plain('syncsetLocalDiscoveryHint', mapFallback.syncsetLocalDiscoveryHint);

  @override
  String get syncsetRelaysLabel => _plain('syncsetRelaysLabel', mapFallback.syncsetRelaysLabel);

  @override
  String get syncsetRelaysHint => _plain('syncsetRelaysHint', mapFallback.syncsetRelaysHint);

  @override
  String get syncsetNatLabel => _plain('syncsetNatLabel', mapFallback.syncsetNatLabel);

  @override
  String get syncsetNatHint => _plain('syncsetNatHint', mapFallback.syncsetNatHint);

  @override
  String get syncsetLimitLanLabel => _plain('syncsetLimitLanLabel', mapFallback.syncsetLimitLanLabel);

  @override
  String get syncsetLimitLanHint => _plain('syncsetLimitLanHint', mapFallback.syncsetLimitLanHint);

  @override
  String get syncsetListenLabel => _plain('syncsetListenLabel', mapFallback.syncsetListenLabel);

  @override
  String get syncsetBandwidthTitle => _plain('syncsetBandwidthTitle', mapFallback.syncsetBandwidthTitle);

  @override
  String get syncsetMaxSendLabel => _plain('syncsetMaxSendLabel', mapFallback.syncsetMaxSendLabel);

  @override
  String get syncsetMaxRecvLabel => _plain('syncsetMaxRecvLabel', mapFallback.syncsetMaxRecvLabel);

  @override
  String get syncsetUnlimitedHelper => _plain('syncsetUnlimitedHelper', mapFallback.syncsetUnlimitedHelper);

  @override
  String get syncsetFolderOffersTitle => _plain('syncsetFolderOffersTitle', mapFallback.syncsetFolderOffersTitle);

  @override
  String get syncsetShareBackLabel => _plain('syncsetShareBackLabel', mapFallback.syncsetShareBackLabel);

  @override
  String get syncsetShareBackHint => _plain('syncsetShareBackHint', mapFallback.syncsetShareBackHint);

  @override
  String get syncsetApplying => _plain('syncsetApplying', mapFallback.syncsetApplying);

  @override
  String get syncsetApplyConnectionSettings => _plain('syncsetApplyConnectionSettings', mapFallback.syncsetApplyConnectionSettings);

  @override
  String get syncsetOperationSaveDeviceName => _plain('syncsetOperationSaveDeviceName', mapFallback.syncsetOperationSaveDeviceName);

  @override
  String get syncsetNameEmptyError => _plain('syncsetNameEmptyError', mapFallback.syncsetNameEmptyError);

  @override
  String get syncsetNameSaved => _plain('syncsetNameSaved', mapFallback.syncsetNameSaved);

  @override
  String get syncsetOperationApplySettings => _plain('syncsetOperationApplySettings', mapFallback.syncsetOperationApplySettings);

  @override
  String get syncsetSavedRestartRequired => _plain('syncsetSavedRestartRequired', mapFallback.syncsetSavedRestartRequired);

  @override
  String get syncsetSavedApplied => _plain('syncsetSavedApplied', mapFallback.syncsetSavedApplied);

  @override
  String syncsetInvalidJson(String message) => _fmt('syncsetInvalidJson', mapFallback.syncsetInvalidJson(message), {'message': message});

  @override
  String get syncsetRawMustBeObject => _plain('syncsetRawMustBeObject', mapFallback.syncsetRawMustBeObject);

  @override
  String get syncsetOperationSaveRaw => _plain('syncsetOperationSaveRaw', mapFallback.syncsetOperationSaveRaw);

  @override
  String get syncsetRawSavedRestartRequired => _plain('syncsetRawSavedRestartRequired', mapFallback.syncsetRawSavedRestartRequired);

  @override
  String get syncsetRawSavedApplied => _plain('syncsetRawSavedApplied', mapFallback.syncsetRawSavedApplied);

  @override
  String get syncsetRestartConfirmTitle => _plain('syncsetRestartConfirmTitle', mapFallback.syncsetRestartConfirmTitle);

  @override
  String get syncsetRestartConfirmMessage => _plain('syncsetRestartConfirmMessage', mapFallback.syncsetRestartConfirmMessage);

  @override
  String get syncsetRestart => _plain('syncsetRestart', mapFallback.syncsetRestart);

  @override
  String get syncsetOperationRestartEngine => _plain('syncsetOperationRestartEngine', mapFallback.syncsetOperationRestartEngine);

  @override
  String get syncsetRestartRequiredBanner => _plain('syncsetRestartRequiredBanner', mapFallback.syncsetRestartRequiredBanner);

  @override
  String get syncsetRetry => _plain('syncsetRetry', mapFallback.syncsetRetry);

  @override
  String get syncsetRawTitle => _plain('syncsetRawTitle', mapFallback.syncsetRawTitle);

  @override
  String get syncsetEdited => _plain('syncsetEdited', mapFallback.syncsetEdited);

  @override
  String get syncsetRawExplainer => _plain('syncsetRawExplainer', mapFallback.syncsetRawExplainer);

  @override
  String get syncsetSaveRaw => _plain('syncsetSaveRaw', mapFallback.syncsetSaveRaw);

  @override
  String get troubleTitle => _plain('troubleTitle', mapFallback.troubleTitle);

  @override
  String get troubleTagline => _plain('troubleTagline', mapFallback.troubleTagline);

  @override
  String get troubleDeviceMissingSymptom => _plain('troubleDeviceMissingSymptom', mapFallback.troubleDeviceMissingSymptom);

  @override
  String get troubleDeviceMissingSolution => _plain('troubleDeviceMissingSolution', mapFallback.troubleDeviceMissingSolution);

  @override
  String get troubleWaitingToConnectSymptom => _plain('troubleWaitingToConnectSymptom', mapFallback.troubleWaitingToConnectSymptom);

  @override
  String get troubleWaitingToConnectSolution => _plain('troubleWaitingToConnectSolution', mapFallback.troubleWaitingToConnectSolution);

  @override
  String get troubleBackgroundSyncSymptom => _plain('troubleBackgroundSyncSymptom', mapFallback.troubleBackgroundSyncSymptom);

  @override
  String get troubleBackgroundSyncSolution => _plain('troubleBackgroundSyncSolution', mapFallback.troubleBackgroundSyncSolution);

  @override
  String get troublePermissionSymptom => _plain('troublePermissionSymptom', mapFallback.troublePermissionSymptom);

  @override
  String get troublePermissionSolution => _plain('troublePermissionSolution', mapFallback.troublePermissionSolution);

  @override
  String get troubleConflictSymptom => _plain('troubleConflictSymptom', mapFallback.troubleConflictSymptom);

  @override
  String get troubleConflictSolution => _plain('troubleConflictSolution', mapFallback.troubleConflictSolution);

  @override
  String get troubleCertSymptom => _plain('troubleCertSymptom', mapFallback.troubleCertSymptom);

  @override
  String get troubleCertSolution => _plain('troubleCertSolution', mapFallback.troubleCertSolution);

  @override
  String get settingsLayoutDirectionLabel => _plain('settingsLayoutDirectionLabel', mapFallback.settingsLayoutDirectionLabel);

  @override
  String get settingsLayoutDirectionHelper => _plain('settingsLayoutDirectionHelper', mapFallback.settingsLayoutDirectionHelper);

  @override
  String get settingsLayoutDirectionSystem => _plain('settingsLayoutDirectionSystem', mapFallback.settingsLayoutDirectionSystem);

  @override
  String get settingsLayoutDirectionLtr => _plain('settingsLayoutDirectionLtr', mapFallback.settingsLayoutDirectionLtr);

  @override
  String get settingsLayoutDirectionRtl => _plain('settingsLayoutDirectionRtl', mapFallback.settingsLayoutDirectionRtl);

  @override
  String get settingsLanguageSectionTitle => _plain('settingsLanguageSectionTitle', mapFallback.settingsLanguageSectionTitle);

  @override
  String get settingsLanguageLabel => _plain('settingsLanguageLabel', mapFallback.settingsLanguageLabel);

  @override
  String get settingsLanguageHelper => _plain('settingsLanguageHelper', mapFallback.settingsLanguageHelper);

  @override
  String get settingsLanguageSystem => _plain('settingsLanguageSystem', mapFallback.settingsLanguageSystem);

  @override
  String get settingsLanguageEnglish => _plain('settingsLanguageEnglish', mapFallback.settingsLanguageEnglish);

  @override
  String get settingsLanguagePersian => _plain('settingsLanguagePersian', mapFallback.settingsLanguagePersian);

  @override
  String get settingsLanguageMapsRow => _plain('settingsLanguageMapsRow', mapFallback.settingsLanguageMapsRow);

  @override
  String get settingsLanguageMapsHelper => _plain('settingsLanguageMapsHelper', mapFallback.settingsLanguageMapsHelper);

  @override
  String get lmapTitle => _plain('lmapTitle', mapFallback.lmapTitle);

  @override
  String lmapIntro(String version) => _fmt('lmapIntro', mapFallback.lmapIntro(version), {'version': version});

  @override
  String get lmapExportTemplateAction => _plain('lmapExportTemplateAction', mapFallback.lmapExportTemplateAction);

  @override
  String get lmapImportAction => _plain('lmapImportAction', mapFallback.lmapImportAction);

  @override
  String get lmapEmpty => _plain('lmapEmpty', mapFallback.lmapEmpty);

  @override
  String lmapCoveragePercent(String percent) => _fmt('lmapCoveragePercent', mapFallback.lmapCoveragePercent(percent), {'percent': percent});

  @override
  String lmapEntryCount(int count) => _fmt('lmapEntryCount', mapFallback.lmapEntryCount(count), {'count': count.toString()});

  @override
  String lmapWarningsCount(int count) => _fmt('lmapWarningsCount', mapFallback.lmapWarningsCount(count), {'count': count.toString()});

  @override
  String get lmapRemoveTooltip => _plain('lmapRemoveTooltip', mapFallback.lmapRemoveTooltip);

  @override
  String get lmapRemoveConfirmTitle => _plain('lmapRemoveConfirmTitle', mapFallback.lmapRemoveConfirmTitle);

  @override
  String lmapRemoveConfirmMessage(String name, String code) => _fmt('lmapRemoveConfirmMessage', mapFallback.lmapRemoveConfirmMessage(name, code), {'name': name, 'code': code});

  @override
  String get lmapRemoveConfirmAction => _plain('lmapRemoveConfirmAction', mapFallback.lmapRemoveConfirmAction);

  @override
  String get lmapImportSuccessTitle => _plain('lmapImportSuccessTitle', mapFallback.lmapImportSuccessTitle);

  @override
  String lmapImportSuccessBody(String name, String code, String percent, int notes) => _fmt('lmapImportSuccessBody', mapFallback.lmapImportSuccessBody(name, code, percent, notes), {'name': name, 'code': code, 'percent': percent, 'notes': notes.toString()});

  @override
  String get lmapExportSuccess => _plain('lmapExportSuccess', mapFallback.lmapExportSuccess);

  @override
  String get lmapOperationImport => _plain('lmapOperationImport', mapFallback.lmapOperationImport);

  @override
  String get lmapOperationExport => _plain('lmapOperationExport', mapFallback.lmapOperationExport);

  @override
  String get settingsWifiOnlyLabel => _plain('settingsWifiOnlyLabel', mapFallback.settingsWifiOnlyLabel);

  @override
  String get settingsWifiOnlyHint => _plain('settingsWifiOnlyHint', mapFallback.settingsWifiOnlyHint);

  @override
  String get settingsChargingOnlyLabel => _plain('settingsChargingOnlyLabel', mapFallback.settingsChargingOnlyLabel);

  @override
  String get settingsChargingOnlyHint => _plain('settingsChargingOnlyHint', mapFallback.settingsChargingOnlyHint);

  @override
  String get settingsResumeAfterBootLabel => _plain('settingsResumeAfterBootLabel', mapFallback.settingsResumeAfterBootLabel);

  @override
  String get settingsResumeAfterBootHint => _plain('settingsResumeAfterBootHint', mapFallback.settingsResumeAfterBootHint);

  @override
  String get settingsEventsLabel => _plain('settingsEventsLabel', mapFallback.settingsEventsLabel);

  @override
  String get settingsEventsHint => _plain('settingsEventsHint', mapFallback.settingsEventsHint);

  @override
  String get settingsSuspendedWifi => _plain('settingsSuspendedWifi', mapFallback.settingsSuspendedWifi);

  @override
  String get settingsSuspendedCharging => _plain('settingsSuspendedCharging', mapFallback.settingsSuspendedCharging);

  @override
  String get settingsSuspendedBoth => _plain('settingsSuspendedBoth', mapFallback.settingsSuspendedBoth);

  @override
  String get settingsSuspendedManual => _plain('settingsSuspendedManual', mapFallback.settingsSuspendedManual);

  @override
  String get settingsSuspendedGeneric => _plain('settingsSuspendedGeneric', mapFallback.settingsSuspendedGeneric);

  @override
  String get settingsOemCardTitle => _plain('settingsOemCardTitle', mapFallback.settingsOemCardTitle);

  @override
  String get settingsOemCardBody => _plain('settingsOemCardBody', mapFallback.settingsOemCardBody);

  @override
  String get settingsOemOpenButton => _plain('settingsOemOpenButton', mapFallback.settingsOemOpenButton);

  @override
  String get settingsOemNotOpened => _plain('settingsOemNotOpened', mapFallback.settingsOemNotOpened);

  @override
  String get settingsUpdatesTitle => _plain('settingsUpdatesTitle', mapFallback.settingsUpdatesTitle);

  @override
  String get settingsUpdatesCheckNow => _plain('settingsUpdatesCheckNow', mapFallback.settingsUpdatesCheckNow);

  @override
  String get settingsUpdatesChecking => _plain('settingsUpdatesChecking', mapFallback.settingsUpdatesChecking);

  @override
  String get settingsUpdatesAutoLabel => _plain('settingsUpdatesAutoLabel', mapFallback.settingsUpdatesAutoLabel);

  @override
  String get settingsUpdatesAutoHint => _plain('settingsUpdatesAutoHint', mapFallback.settingsUpdatesAutoHint);

  @override
  String get settingsUpdatesNeverChecked => _plain('settingsUpdatesNeverChecked', mapFallback.settingsUpdatesNeverChecked);

  @override
  String settingsUpdatesLastChecked(String when) => _fmt('settingsUpdatesLastChecked', mapFallback.settingsUpdatesLastChecked(when), {'when': when});

  @override
  String settingsUpdatesUpToDate(String version) => _fmt('settingsUpdatesUpToDate', mapFallback.settingsUpdatesUpToDate(version), {'version': version});

  @override
  String settingsUpdatesAvailable(String version) => _fmt('settingsUpdatesAvailable', mapFallback.settingsUpdatesAvailable(version), {'version': version});

  @override
  String get settingsUpdatesCheckFailedShort => _plain('settingsUpdatesCheckFailedShort', mapFallback.settingsUpdatesCheckFailedShort);

  @override
  String get settingsUpdatesOperation => _plain('settingsUpdatesOperation', mapFallback.settingsUpdatesOperation);

  @override
  String get settingsUpdatesCurrentTitle => _plain('settingsUpdatesCurrentTitle', mapFallback.settingsUpdatesCurrentTitle);

  @override
  String get settingsUpdatesAvailableTitle => _plain('settingsUpdatesAvailableTitle', mapFallback.settingsUpdatesAvailableTitle);

  @override
  String settingsUpdatesReleased(String when) => _fmt('settingsUpdatesReleased', mapFallback.settingsUpdatesReleased(when), {'when': when});

  @override
  String get settingsUpdatesExpectedSha => _plain('settingsUpdatesExpectedSha', mapFallback.settingsUpdatesExpectedSha);

  @override
  String get settingsUpdatesDownload => _plain('settingsUpdatesDownload', mapFallback.settingsUpdatesDownload);

  @override
  String get settingsUpdatesButton => _plain('settingsUpdatesButton', mapFallback.settingsUpdatesButton);

  @override
  String settingsUpdatesFoundShort(String version) => _fmt('settingsUpdatesFoundShort', mapFallback.settingsUpdatesFoundShort(version), {'version': version});

  @override
  String get settingsOpenWebGuiButton => _plain('settingsOpenWebGuiButton', mapFallback.settingsOpenWebGuiButton);

  @override
  String get shareInboundTitle => _plain('shareInboundTitle', mapFallback.shareInboundTitle);

  @override
  String get shareInboundExplainer => _plain('shareInboundExplainer', mapFallback.shareInboundExplainer);

  @override
  String get shareInboundSharedText => _plain('shareInboundSharedText', mapFallback.shareInboundSharedText);

  @override
  String get shareInboundChooseFolder => _plain('shareInboundChooseFolder', mapFallback.shareInboundChooseFolder);

  @override
  String get shareInboundImport => _plain('shareInboundImport', mapFallback.shareInboundImport);

  @override
  String get shareInboundImporting => _plain('shareInboundImporting', mapFallback.shareInboundImporting);

  @override
  String get shareInboundDiscard => _plain('shareInboundDiscard', mapFallback.shareInboundDiscard);

  @override
  String get shareInboundEmpty => _plain('shareInboundEmpty', mapFallback.shareInboundEmpty);

  @override
  String get shareInboundNoFolders => _plain('shareInboundNoFolders', mapFallback.shareInboundNoFolders);

  @override
  String shareInboundImportSummary(int count) => _fmt('shareInboundImportSummary', mapFallback.shareInboundImportSummary(count), {'count': count.toString()});

  @override
  String get shareInboundEngineOffTitle => _plain('shareInboundEngineOffTitle', mapFallback.shareInboundEngineOffTitle);

  @override
  String get shareInboundEngineOffBody => _plain('shareInboundEngineOffBody', mapFallback.shareInboundEngineOffBody);

  @override
  String get shareInboundCachedListNote => _plain('shareInboundCachedListNote', mapFallback.shareInboundCachedListNote);

  @override
  String get shareInboundStartEngine => _plain('shareInboundStartEngine', mapFallback.shareInboundStartEngine);

  @override
  String get shareInboundEngineOffNoList => _plain('shareInboundEngineOffNoList', mapFallback.shareInboundEngineOffNoList);

  @override
  String get folderVersioningTitle => _plain('folderVersioningTitle', mapFallback.folderVersioningTitle);

  @override
  String get folderVersioningHelper => _plain('folderVersioningHelper', mapFallback.folderVersioningHelper);

  @override
  String get folderVersioningKind => _plain('folderVersioningKind', mapFallback.folderVersioningKind);

  @override
  String get folderVersioningNone => _plain('folderVersioningNone', mapFallback.folderVersioningNone);

  @override
  String get folderVersioningSimple => _plain('folderVersioningSimple', mapFallback.folderVersioningSimple);

  @override
  String get folderVersioningTrashcan => _plain('folderVersioningTrashcan', mapFallback.folderVersioningTrashcan);

  @override
  String get folderVersioningStaggered => _plain('folderVersioningStaggered', mapFallback.folderVersioningStaggered);

  @override
  String get folderVersioningExternal => _plain('folderVersioningExternal', mapFallback.folderVersioningExternal);

  @override
  String get folderVersioningParamKeep => _plain('folderVersioningParamKeep', mapFallback.folderVersioningParamKeep);

  @override
  String get folderVersioningParamCleanout => _plain('folderVersioningParamCleanout', mapFallback.folderVersioningParamCleanout);

  @override
  String get folderVersioningParamMaxAge => _plain('folderVersioningParamMaxAge', mapFallback.folderVersioningParamMaxAge);

  @override
  String get folderVersioningParamMaxAgeSeconds => _plain('folderVersioningParamMaxAgeSeconds', mapFallback.folderVersioningParamMaxAgeSeconds);

  @override
  String get folderVersioningParamCommand => _plain('folderVersioningParamCommand', mapFallback.folderVersioningParamCommand);

  @override
  String get folderVersioningParamDefaultNote => _plain('folderVersioningParamDefaultNote', mapFallback.folderVersioningParamDefaultNote);

  @override
  String get folderVersioningParamInvalid => _plain('folderVersioningParamInvalid', mapFallback.folderVersioningParamInvalid);

  @override
  String detailConflictsDeleteAll(int count) => _fmt('detailConflictsDeleteAll', mapFallback.detailConflictsDeleteAll(count), {'count': count.toString()});

  @override
  String get detailConflictsDeleteAllTitle => _plain('detailConflictsDeleteAllTitle', mapFallback.detailConflictsDeleteAllTitle);

  @override
  String detailConflictsDeleteAllBody(int count) => _fmt('detailConflictsDeleteAllBody', mapFallback.detailConflictsDeleteAllBody(count), {'count': count.toString()});

  @override
  String get detailConflictsDeleteAllConfirm => _plain('detailConflictsDeleteAllConfirm', mapFallback.detailConflictsDeleteAllConfirm);

  @override
  String get detailConflictsDeleteAllOp => _plain('detailConflictsDeleteAllOp', mapFallback.detailConflictsDeleteAllOp);

  @override
  String get detailConflictsResolveOp => _plain('detailConflictsResolveOp', mapFallback.detailConflictsResolveOp);

  @override
  String get detailConflictsResolveTooltip => _plain('detailConflictsResolveTooltip', mapFallback.detailConflictsResolveTooltip);

  @override
  String get detailConflictsRestoreTitle => _plain('detailConflictsRestoreTitle', mapFallback.detailConflictsRestoreTitle);

  @override
  String detailConflictsRestoreBody(String name) => _fmt('detailConflictsRestoreBody', mapFallback.detailConflictsRestoreBody(name), {'name': name});

  @override
  String get detailConflictsRestoreConfirm => _plain('detailConflictsRestoreConfirm', mapFallback.detailConflictsRestoreConfirm);

  @override
  String get detailConflictsRestoreItem => _plain('detailConflictsRestoreItem', mapFallback.detailConflictsRestoreItem);

  @override
  String get detailConflictsDeleteTitle => _plain('detailConflictsDeleteTitle', mapFallback.detailConflictsDeleteTitle);

  @override
  String detailConflictsDeleteBody(String name) => _fmt('detailConflictsDeleteBody', mapFallback.detailConflictsDeleteBody(name), {'name': name});

  @override
  String get detailConflictsDeleteConfirm => _plain('detailConflictsDeleteConfirm', mapFallback.detailConflictsDeleteConfirm);

  @override
  String get detailConflictsDeleteItem => _plain('detailConflictsDeleteItem', mapFallback.detailConflictsDeleteItem);

  @override
  String get diagTitle => _plain('diagTitle', mapFallback.diagTitle);

  @override
  String get diagThisDeviceTitle => _plain('diagThisDeviceTitle', mapFallback.diagThisDeviceTitle);

  @override
  String get diagDeviceIdHint => _plain('diagDeviceIdHint', mapFallback.diagDeviceIdHint);

  @override
  String get diagCopyDeviceIdTooltip => _plain('diagCopyDeviceIdTooltip', mapFallback.diagCopyDeviceIdTooltip);

  @override
  String get diagDeviceIdCopied => _plain('diagDeviceIdCopied', mapFallback.diagDeviceIdCopied);

  @override
  String diagRunningLine(String app, String engine) => _fmt('diagRunningLine', mapFallback.diagRunningLine(app, engine), {'app': app, 'engine': engine});

  @override
  String get diagRestNotChecked => _plain('diagRestNotChecked', mapFallback.diagRestNotChecked);

  @override
  String get diagRestAuthenticated => _plain('diagRestAuthenticated', mapFallback.diagRestAuthenticated);

  @override
  String get diagRestRejected => _plain('diagRestRejected', mapFallback.diagRestRejected);

  @override
  String get diagRestUnreachable => _plain('diagRestUnreachable', mapFallback.diagRestUnreachable);

  @override
  String get diagRestRetryTooltip => _plain('diagRestRetryTooltip', mapFallback.diagRestRetryTooltip);

  @override
  String get diagEndpointLabel => _plain('diagEndpointLabel', mapFallback.diagEndpointLabel);

  @override
  String diagEndpointValue(String address) => _fmt('diagEndpointValue', mapFallback.diagEndpointValue(address), {'address': address});

  @override
  String get diagEngineLabel => _plain('diagEngineLabel', mapFallback.diagEngineLabel);

  @override
  String get diagAppBuildLabel => _plain('diagAppBuildLabel', mapFallback.diagAppBuildLabel);

  @override
  String diagAppBuildValue(String version, int code) => _fmt('diagAppBuildValue', mapFallback.diagAppBuildValue(version, code), {'version': version, 'code': code.toString()});

  @override
  String get diagAppBuildMismatch => _plain('diagAppBuildMismatch', mapFallback.diagAppBuildMismatch);

  @override
  String get diagLogTitle => _plain('diagLogTitle', mapFallback.diagLogTitle);

  @override
  String diagLogLineCount(int count) => _fmt('diagLogLineCount', mapFallback.diagLogLineCount(count), {'count': count.toString()});

  @override
  String get diagLogEmpty => _plain('diagLogEmpty', mapFallback.diagLogEmpty);

  @override
  String get diagLogCopyButton => _plain('diagLogCopyButton', mapFallback.diagLogCopyButton);

  @override
  String get diagLogSaveButton => _plain('diagLogSaveButton', mapFallback.diagLogSaveButton);

  @override
  String get diagLogCopied => _plain('diagLogCopied', mapFallback.diagLogCopied);

  @override
  String get diagLogSaved => _plain('diagLogSaved', mapFallback.diagLogSaved);

  @override
  String diagLogCopyFailed(String error) => _fmt('diagLogCopyFailed', mapFallback.diagLogCopyFailed(error), {'error': error});

  @override
  String diagLogSaveFailed(String error) => _fmt('diagLogSaveFailed', mapFallback.diagLogSaveFailed(error), {'error': error});

  @override
  String get settingsSecurityTitle => _plain('settingsSecurityTitle', mapFallback.settingsSecurityTitle);

  @override
  String get settingsSecurityExplainer => _plain('settingsSecurityExplainer', mapFallback.settingsSecurityExplainer);

  @override
  String settingsSecurityStatusOn(String user) => _fmt('settingsSecurityStatusOn', mapFallback.settingsSecurityStatusOn(user), {'user': user});

  @override
  String get settingsSecurityStatusOff => _plain('settingsSecurityStatusOff', mapFallback.settingsSecurityStatusOff);

  @override
  String get settingsSecurityEngineOff => _plain('settingsSecurityEngineOff', mapFallback.settingsSecurityEngineOff);

  @override
  String get settingsSecurityUsername => _plain('settingsSecurityUsername', mapFallback.settingsSecurityUsername);

  @override
  String get settingsSecurityPassword => _plain('settingsSecurityPassword', mapFallback.settingsSecurityPassword);

  @override
  String get settingsSecurityPasswordKeep => _plain('settingsSecurityPasswordKeep', mapFallback.settingsSecurityPasswordKeep);

  @override
  String get settingsSecurityConfirm => _plain('settingsSecurityConfirm', mapFallback.settingsSecurityConfirm);

  @override
  String get settingsSecuritySave => _plain('settingsSecuritySave', mapFallback.settingsSecuritySave);

  @override
  String get settingsSecurityRemove => _plain('settingsSecurityRemove', mapFallback.settingsSecurityRemove);

  @override
  String get settingsSecurityRemoveTitle => _plain('settingsSecurityRemoveTitle', mapFallback.settingsSecurityRemoveTitle);

  @override
  String get settingsSecurityRemoveMessage => _plain('settingsSecurityRemoveMessage', mapFallback.settingsSecurityRemoveMessage);

  @override
  String get settingsSecurityRemoveConfirm => _plain('settingsSecurityRemoveConfirm', mapFallback.settingsSecurityRemoveConfirm);

  @override
  String get settingsSecuritySaved => _plain('settingsSecuritySaved', mapFallback.settingsSecuritySaved);

  @override
  String get settingsSecurityRemoved => _plain('settingsSecurityRemoved', mapFallback.settingsSecurityRemoved);

  @override
  String get settingsSecurityOpSave => _plain('settingsSecurityOpSave', mapFallback.settingsSecurityOpSave);

  @override
  String get settingsSecurityOpRemove => _plain('settingsSecurityOpRemove', mapFallback.settingsSecurityOpRemove);

  @override
  String get settingsSecurityIssueUser => _plain('settingsSecurityIssueUser', mapFallback.settingsSecurityIssueUser);

  @override
  String get settingsSecurityIssuePassword => _plain('settingsSecurityIssuePassword', mapFallback.settingsSecurityIssuePassword);

  @override
  String get settingsSecurityIssueConfirm => _plain('settingsSecurityIssueConfirm', mapFallback.settingsSecurityIssueConfirm);

  @override
  String settingsSecurityStateError(String error) => _fmt('settingsSecurityStateError', mapFallback.settingsSecurityStateError(error), {'error': error});

  @override
  String get folderAdvancedTitle => _plain('folderAdvancedTitle', mapFallback.folderAdvancedTitle);

  @override
  String get folderAdvancedPullOrder => _plain('folderAdvancedPullOrder', mapFallback.folderAdvancedPullOrder);

  @override
  String get folderAdvancedPullOrderHelper => _plain('folderAdvancedPullOrderHelper', mapFallback.folderAdvancedPullOrderHelper);

  @override
  String get folderOrderRandom => _plain('folderOrderRandom', mapFallback.folderOrderRandom);

  @override
  String get folderOrderAlphabetic => _plain('folderOrderAlphabetic', mapFallback.folderOrderAlphabetic);

  @override
  String get folderOrderNewestFirst => _plain('folderOrderNewestFirst', mapFallback.folderOrderNewestFirst);

  @override
  String get folderOrderOldestFirst => _plain('folderOrderOldestFirst', mapFallback.folderOrderOldestFirst);

  @override
  String get folderOrderSmallestFirst => _plain('folderOrderSmallestFirst', mapFallback.folderOrderSmallestFirst);

  @override
  String get folderOrderLargestFirst => _plain('folderOrderLargestFirst', mapFallback.folderOrderLargestFirst);

  @override
  String get folderAdvancedIgnorePerms => _plain('folderAdvancedIgnorePerms', mapFallback.folderAdvancedIgnorePerms);

  @override
  String get folderAdvancedIgnorePermsHelper => _plain('folderAdvancedIgnorePermsHelper', mapFallback.folderAdvancedIgnorePermsHelper);

  @override
  String get folderAdvancedMaxConflicts => _plain('folderAdvancedMaxConflicts', mapFallback.folderAdvancedMaxConflicts);

  @override
  String get folderAdvancedMaxConflictsHelper => _plain('folderAdvancedMaxConflictsHelper', mapFallback.folderAdvancedMaxConflictsHelper);

  @override
  String get folderAdvancedMaxConflictsInvalid => _plain('folderAdvancedMaxConflictsInvalid', mapFallback.folderAdvancedMaxConflictsInvalid);

  @override
  String folderAdvancedSummaryConflicts(int count) => _fmt('folderAdvancedSummaryConflicts', mapFallback.folderAdvancedSummaryConflicts(count), {'count': count.toString()});

  @override
  String get deviceConnRelayTag => _plain('deviceConnRelayTag', mapFallback.deviceConnRelayTag);

  @override
  String get deviceConnDirectTag => _plain('deviceConnDirectTag', mapFallback.deviceConnDirectTag);

  @override
  String get settingsAboutPoweredBy => _plain('settingsAboutPoweredBy', mapFallback.settingsAboutPoweredBy);

  @override
  String get licensesCoreTitle => _plain('licensesCoreTitle', mapFallback.licensesCoreTitle);

  @override
  String get licensesLibrariesTitle => _plain('licensesLibrariesTitle', mapFallback.licensesLibrariesTitle);

  @override
  String get licensesLibrariesButton => _plain('licensesLibrariesButton', mapFallback.licensesLibrariesButton);

  @override
  String get licensesViewLicense => _plain('licensesViewLicense', mapFallback.licensesViewLicense);

  @override
  String get licensesEngineRole => _plain('licensesEngineRole', mapFallback.licensesEngineRole);

  @override
  String get licensesFlutterRole => _plain('licensesFlutterRole', mapFallback.licensesFlutterRole);

  @override
  String get licensesGoRole => _plain('licensesGoRole', mapFallback.licensesGoRole);

  @override
  String get licensesLibrariesEmpty => _plain('licensesLibrariesEmpty', mapFallback.licensesLibrariesEmpty);

  @override
  String get ignorePresetGroupVcs => _plain('ignorePresetGroupVcs', mapFallback.ignorePresetGroupVcs);

  @override
  String get ignorePresetGroupTemp => _plain('ignorePresetGroupTemp', mapFallback.ignorePresetGroupTemp);

  @override
  String get ignorePresetGroupCaches => _plain('ignorePresetGroupCaches', mapFallback.ignorePresetGroupCaches);

  @override
  String ignorePresetAdded(int count) => _fmt('ignorePresetAdded', mapFallback.ignorePresetAdded(count), {'count': count.toString()});

  @override
  String get ignorePresetAlready => _plain('ignorePresetAlready', mapFallback.ignorePresetAlready);

  @override
  String get ignoreUndo => _plain('ignoreUndo', mapFallback.ignoreUndo);

  @override
  String folderBulkPausedAll(int count) => _fmt('folderBulkPausedAll', mapFallback.folderBulkPausedAll(count), {'count': count.toString()});

  @override
  String folderBulkResumedAll(int count) => _fmt('folderBulkResumedAll', mapFallback.folderBulkResumedAll(count), {'count': count.toString()});

  @override
  String folderBulkPausePartial(int done, int total, String error) => _fmt('folderBulkPausePartial', mapFallback.folderBulkPausePartial(done, total, error), {'done': done.toString(), 'total': total.toString(), 'error': error});

  @override
  String folderBulkResumePartial(int done, int total, String error) => _fmt('folderBulkResumePartial', mapFallback.folderBulkResumePartial(done, total, error), {'done': done.toString(), 'total': total.toString(), 'error': error});

  @override
  String get folderAdvancedWatchDelay => _plain('folderAdvancedWatchDelay', mapFallback.folderAdvancedWatchDelay);

  @override
  String get folderAdvancedWatchDelayHelper => _plain('folderAdvancedWatchDelayHelper', mapFallback.folderAdvancedWatchDelayHelper);

  @override
  String get folderAdvancedWatchDelayInvalid => _plain('folderAdvancedWatchDelayInvalid', mapFallback.folderAdvancedWatchDelayInvalid);

  @override
  String get folderAdvancedMinDiskFree => _plain('folderAdvancedMinDiskFree', mapFallback.folderAdvancedMinDiskFree);

  @override
  String get folderAdvancedMinDiskFreeHelper => _plain('folderAdvancedMinDiskFreeHelper', mapFallback.folderAdvancedMinDiskFreeHelper);

  @override
  String get folderAdvancedMinDiskFreeInvalid => _plain('folderAdvancedMinDiskFreeInvalid', mapFallback.folderAdvancedMinDiskFreeInvalid);

  @override
  String get folderAdvancedMinDiskFreeUnit => _plain('folderAdvancedMinDiskFreeUnit', mapFallback.folderAdvancedMinDiskFreeUnit);

  @override
  String folderAdvancedSummaryPullOrder(String order) => _fmt('folderAdvancedSummaryPullOrder', mapFallback.folderAdvancedSummaryPullOrder(order), {'order': order});

  @override
  String get folderAdvancedSummaryOrderRandom => _plain('folderAdvancedSummaryOrderRandom', mapFallback.folderAdvancedSummaryOrderRandom);

  @override
  String get folderAdvancedSummaryIgnorePermsOn => _plain('folderAdvancedSummaryIgnorePermsOn', mapFallback.folderAdvancedSummaryIgnorePermsOn);

  @override
  String get folderAdvancedSummaryIgnorePermsOff => _plain('folderAdvancedSummaryIgnorePermsOff', mapFallback.folderAdvancedSummaryIgnorePermsOff);

  @override
  String folderAdvancedSummaryWatchDelay(String seconds) => _fmt('folderAdvancedSummaryWatchDelay', mapFallback.folderAdvancedSummaryWatchDelay(seconds), {'seconds': seconds});

  @override
  String folderAdvancedSummaryMinDiskFree(String value, String unit) => _fmt('folderAdvancedSummaryMinDiskFree', mapFallback.folderAdvancedSummaryMinDiskFree(value, unit), {'value': value, 'unit': unit});

  @override
  String get deviceMaxRecvLabel => _plain('deviceMaxRecvLabel', mapFallback.deviceMaxRecvLabel);

  @override
  String get deviceMaxSendLabel => _plain('deviceMaxSendLabel', mapFallback.deviceMaxSendLabel);

  @override
  String get deviceBandwidthUnlimitedHelper => _plain('deviceBandwidthUnlimitedHelper', mapFallback.deviceBandwidthUnlimitedHelper);

  @override
  String get deviceBandwidthInvalid => _plain('deviceBandwidthInvalid', mapFallback.deviceBandwidthInvalid);

  @override
  String get appLockToggleTitle => _plain('appLockToggleTitle', mapFallback.appLockToggleTitle);

  @override
  String get appLockToggleHelper => _plain('appLockToggleHelper', mapFallback.appLockToggleHelper);

  @override
  String get appLockNoScreenLock => _plain('appLockNoScreenLock', mapFallback.appLockNoScreenLock);

  @override
  String get appLockUnlockButton => _plain('appLockUnlockButton', mapFallback.appLockUnlockButton);

  @override
  String get appLockAuthReason => _plain('appLockAuthReason', mapFallback.appLockAuthReason);

  @override
  String get appLockLockedLabel => _plain('appLockLockedLabel', mapFallback.appLockLockedLabel);

  @override
  String get settingsAboutPrivacy => _plain('settingsAboutPrivacy', mapFallback.settingsAboutPrivacy);

}
