// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navFolders => 'Folders';

  @override
  String get navDevices => 'Devices';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonNoDetailReported => 'No detail was reported.';

  @override
  String commonOperationFailed(String operation) {
    return '$operation failed';
  }

  @override
  String get statusConnectingToEngine => 'Connecting to engine…';

  @override
  String get statusStarting => 'Starting…';

  @override
  String get statusEngineDisabled => 'Engine disabled';

  @override
  String get statusEngineNeedsAttention => 'Engine needs attention';

  @override
  String get statusReadingEngineState => 'Reading engine state…';

  @override
  String get statusIndexingFolders => 'Indexing folders';

  @override
  String get statusSyncing => 'Syncing';

  @override
  String get statusWaitingForChanges => 'Waiting for changes';

  @override
  String get statusWaitingToConnect => 'Waiting to connect';

  @override
  String get statusNoFoldersYet => 'No folders yet';

  @override
  String get statusUpToDate => 'Up to date';

  @override
  String get devicePauseAllTitle => 'Pause all devices?';

  @override
  String get deviceResumeAllTitle => 'Resume all devices?';

  @override
  String get devicePauseAllMessage =>
      'Stops all transfer with every known device until resumed. Folder data on disk is untouched.';

  @override
  String get deviceResumeAllMessage =>
      'Resumes synchronization with every paused device.';

  @override
  String get devicePauseAllConfirm => 'Pause all';

  @override
  String get deviceResumeAllConfirm => 'Resume all';

  @override
  String get devicePausingOperation => 'Pausing devices';

  @override
  String get deviceResumingOperation => 'Resuming devices';

  @override
  String get deviceAllPaused => 'All devices paused.';

  @override
  String get deviceAllResumed => 'All devices resumed.';

  @override
  String get deviceManageDisabledHint =>
      'Start the engine (Status tab) and wait for the REST connection before managing devices.';

  @override
  String deviceRemoveTitle(String name) {
    return 'Remove device \"$name\"?';
  }

  @override
  String get deviceRemoveMessage =>
      'This device is removed from Syncthing on THIS device only: folders shared with it stop syncing to it. Files on either device are NOT deleted, and the other device keeps syncing with its other peers.';

  @override
  String get deviceRemoveAction => 'Remove device';

  @override
  String get deviceRemovingOperation => 'Removing device';

  @override
  String get deviceIgnorePairingTitle => 'Ignore pairing request?';

  @override
  String deviceIgnorePairingMessage(String name) {
    return 'Ignores the request from \"$name\". The device can try again later; ignoring does not notify it.';
  }

  @override
  String get deviceIgnoreAction => 'Ignore';

  @override
  String get deviceIgnoringOperation => 'Ignoring request';

  @override
  String get deviceUpdatingOperation => 'Updating device';

  @override
  String get deviceScreenTitle => 'Devices';

  @override
  String get deviceActionsTooltip => 'Device actions';

  @override
  String get devicePauseAllMenu => 'Pause all devices';

  @override
  String get deviceResumeAllMenu => 'Resume all devices';

  @override
  String get deviceAddAction => 'Add device';

  @override
  String get deviceLoadErrorTitle => 'Cannot read devices';

  @override
  String get deviceThisDeviceSection => 'This device';

  @override
  String get deviceIncomingRequestsSection => 'Incoming pairing requests';

  @override
  String get deviceKnownDevicesSection => 'Known devices';

  @override
  String get deviceEmptyState =>
      'No other devices yet. Add a device by its ID to pair, or wait for an incoming request after sharing this device ID.';

  @override
  String get deviceLocalCardTitle => 'Syncthing Flow on this phone';

  @override
  String get deviceIdCopied => 'Device ID copied.';

  @override
  String get deviceCopyAction => 'Copy';

  @override
  String get deviceHideQr => 'Hide QR';

  @override
  String get deviceShowQr => 'Show QR';

  @override
  String deviceShareText(String deviceId) {
    return 'My Syncthing device ID: $deviceId';
  }

  @override
  String get deviceSharingOperation => 'Sharing device ID';

  @override
  String get deviceShareAction => 'Share';

  @override
  String get deviceQrHint =>
      'Let the other device scan this (or share your ID).';

  @override
  String deviceQrFailed(String error) {
    return 'QR failed: $error';
  }

  @override
  String deviceFromAddress(String address) {
    return 'From $address';
  }

  @override
  String get devicePairAcceptAction => 'Accept';

  @override
  String get deviceStatusPaused => 'paused';

  @override
  String get deviceStatusConnected => 'connected';

  @override
  String get deviceStatusDisconnected => 'disconnected';

  @override
  String deviceViaAddress(String address) {
    return 'via $address';
  }

  @override
  String get deviceIntroducerTag => 'introducer';

  @override
  String get deviceResumeTooltip => 'Resume device';

  @override
  String get devicePauseTooltip => 'Pause device';

  @override
  String get deviceFormEditTitle => 'Edit device';

  @override
  String deviceFormAcceptingPairing(String name) {
    return 'Accepting the pairing request from \"$name\".';
  }

  @override
  String get deviceFormFieldId => 'Device ID';

  @override
  String get deviceFormFieldIdHelper => '56 characters, e.g. ABCDEFG-7 digits…';

  @override
  String get deviceIdRequired => 'Device ID is required.';

  @override
  String get deviceScanQrTooltip => 'Scan a QR code';

  @override
  String get deviceFormFieldName => 'Name';

  @override
  String get deviceFormFieldNameHint => 'e.g. Laptop';

  @override
  String get deviceFormFieldAddresses => 'Addresses';

  @override
  String get deviceFormFieldAddressesHelper =>
      'Comma separated. \"dynamic\" discovers automatically.';

  @override
  String get deviceFormFieldCompression => 'Compression';

  @override
  String get deviceCompressionMetadataOnly => 'Metadata only';

  @override
  String get deviceCompressionAll => 'All data';

  @override
  String get deviceCompressionOff => 'Off';

  @override
  String get deviceIntroducerTitle => 'Introducer';

  @override
  String get deviceIntroducerSubtitle =>
      'This device may introduce us to other devices it knows.';

  @override
  String get deviceAutoAcceptTitle => 'Always accept folders';

  @override
  String get deviceAutoAcceptSubtitle =>
      'Folders shared by this device are accepted automatically, without asking (engine autoAcceptFolders).';

  @override
  String get deviceAllowedNetworksLabel => 'Allowed networks';

  @override
  String get deviceAllowedNetworksHelper =>
      'Comma-separated CIDR list, e.g. 192.168.0.0/16. Empty = connect from any network (engine allowedNetworks).';

  @override
  String get deviceUntrustedTitle => 'Untrusted device';

  @override
  String get deviceUntrustedSubtitle =>
      'Mark this device as untrusted — its introductions and folder proposals require explicit approval (engine untrusted).';

  @override
  String get deviceFormSaveChanges => 'Save changes';

  @override
  String get deviceSavingOperation => 'Saving device';

  @override
  String get deviceAddingOperation => 'Adding device';

  @override
  String get detailResumingFolderOperation => 'Resuming folder';

  @override
  String get detailPausingFolderOperation => 'Pausing folder';

  @override
  String detailRemoveFolderTitle(String name) {
    return 'Remove folder \"$name\"?';
  }

  @override
  String detailRemoveFolderMessage(String path) {
    return 'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in \"$path\" are NOT deleted.';
  }

  @override
  String get detailRemoveFolderAction => 'Remove folder';

  @override
  String get detailRemovingFolderOperation => 'Removing folder';

  @override
  String get detailFolderRemovedTitle => 'Folder removed';

  @override
  String get detailFolderRemovedMessage =>
      'This folder is no longer part of the configuration.';

  @override
  String get detailResumeFolderTooltip => 'Resume folder';

  @override
  String get detailPauseFolderTooltip => 'Pause folder';

  @override
  String get detailEditFolderTooltip => 'Edit folder';

  @override
  String get detailEngineInactiveTitle => 'Engine not active';

  @override
  String get detailEngineInactiveMessage =>
      'Start the engine on the Status tab to browse this folder, inspect conflicts, and run sync operations.';

  @override
  String get detailFilesReportedLabel =>
      'Files reported by the engine for this directory:';

  @override
  String get detailTypeSendOnly => 'send only';

  @override
  String get detailTypeReceiveOnly => 'receive only';

  @override
  String get detailTypeSendReceive => 'send & receive';

  @override
  String get detailPausedTag => 'paused';

  @override
  String get detailNotSharedTag => 'not shared';

  @override
  String detailSharedWithCount(int count) {
    return 'shared with $count device(s)';
  }

  @override
  String detailSyncStateLabel(String state) {
    return 'Sync state: $state';
  }

  @override
  String get detailStateNotRead => 'not read yet';

  @override
  String get detailPausedChip => 'PAUSED';

  @override
  String detailFilesCount(String inSync, String total) {
    return '$inSync / $total files';
  }

  @override
  String get detailWaitingForRead => 'Waiting for the next dashboard read…';

  @override
  String detailSyncProgressSemantics(int percent) {
    return 'Folder sync progress $percent percent';
  }

  @override
  String detailProgressInSync(String done, String total) {
    return '$done of $total in sync with the global set';
  }

  @override
  String detailProgressRemaining(String bytes) {
    return ' · $bytes remaining';
  }

  @override
  String detailPullErrors(int count) {
    return '$count file(s) failed to pull — see Folder errors.';
  }

  @override
  String detailReceiveOnlyNote(int count, String bytes) {
    return 'This receive-only folder has $count locally changed file(s) ($bytes). Revert discards them.';
  }

  @override
  String get detailSendOnlyNote =>
      'Send-only: this device never applies remote changes. Use Override to publish local changes to peers.';

  @override
  String get detailRescanAction => 'Rescan';

  @override
  String get detailIgnorePatternsButton => 'Ignore patterns';

  @override
  String get detailFolderErrorsTitle => 'Folder errors';

  @override
  String get detailOverrideAction => 'Override';

  @override
  String get detailOverrideDialogTitle => 'Override this folder?';

  @override
  String get detailOverrideDialogMessage =>
      'This folder is send-only. Override publishes THIS device\'\'s current local state as the global state: peers will adopt these files and versions, and remote changes that were never overridden are superseded. The engine performs the override after you confirm.';

  @override
  String get detailRevertAction => 'Revert';

  @override
  String get detailRevertDialogTitle => 'Revert this folder?';

  @override
  String detailRevertDialogMessage(int count) {
    return 'This receive-only folder has $count locally changed file(s). Revert discards the local changes and restores the global state — locally edited content that was never synced elsewhere is lost. The engine performs the revert after you confirm.';
  }

  @override
  String get detailRescanAccepted =>
      'Rescan accepted by the engine — the index updates as the scan completes.';

  @override
  String get detailOverrideRequested =>
      'Override requested — the engine is publishing the local state; dashboard counters update as it completes.';

  @override
  String get detailRevertCompleted =>
      'Revert completed — the folder reports no local changes anymore.';

  @override
  String get detailNoFileErrors =>
      'The engine reports no per-file errors for this folder. (Errors also clear when the affected file syncs successfully.)';

  @override
  String get detailReadFailed => 'Read failed.';

  @override
  String get detailBreadcrumbRoot => 'Root';

  @override
  String detailConflictsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conflict copies in this directory',
      one: '$count conflict copy in this directory',
    );
    return '$_temp0';
  }

  @override
  String get detailConflictsSubtitle =>
      'Conflict copies appear when the same file changed on two devices. Both versions are kept — merge manually, then remove the copies.';

  @override
  String get detailOnlyConflictsChip => 'Only conflicts';

  @override
  String get detailOpeningRoot => 'Opening the folder root…';

  @override
  String get detailListingErrorFallback => 'The listing could not be read.';

  @override
  String get detailRetryAction => 'Retry';

  @override
  String get detailNoConflictsInListing =>
      'No conflict copies in the current listing.';

  @override
  String get detailEngineNoEntries =>
      'The engine reports no entries for this directory yet. The global index can take a few seconds to catch up with recent changes — or the directory is genuinely empty.';

  @override
  String get detailRefreshAction => 'Refresh';

  @override
  String get detailEntryFolderSemantics => 'Folder';

  @override
  String get detailEntryFileSemantics => 'File';

  @override
  String get detailSymlinkTag => 'symlink (not synced)';

  @override
  String get detailSymlinkOperation => 'Symlink entry';

  @override
  String get detailSymlinkMessage =>
      'Symlinks are not synchronized by Syncthing — only the link itself would (optionally) be recorded. There is no file content to inspect.';

  @override
  String detailModifiedAt(String time) {
    return 'modified $time';
  }

  @override
  String get detailConflictCopyNote =>
      'This is a conflict copy: the same file changed on two devices before they could sync. Keep the version you need and remove the other — both are normal files in the folder.';

  @override
  String get detailGlobalVersionLabel => 'Global version';

  @override
  String get detailLocalVersionLabel => 'Local version';

  @override
  String get detailSyncStateRowLabel => 'Sync state';

  @override
  String get detailSyncStateInSync => 'Local matches the global version';

  @override
  String get detailSyncStateDiffers => 'Local differs from the global version';

  @override
  String get detailSyncStateNotGlobal =>
      'Not part of the global set (or deleted)';

  @override
  String get detailAvailableFromLabel => 'Available from';

  @override
  String get detailNoAvailability =>
      'no other device can currently serve this file';

  @override
  String get detailVersionDeleted => 'deleted';

  @override
  String get detailVersionIgnored => 'ignored';

  @override
  String get detailVersionInvalid => 'invalid';

  @override
  String detailVersionInfo(String size, String time) {
    return '$size, modified $time';
  }

  @override
  String detailVersionModifiedBy(String by) {
    return ' by $by';
  }

  @override
  String get detailUnknownTime => 'unknown time';

  @override
  String get fvisReadError => 'READ ERROR';

  @override
  String get fvisPaused => 'PAUSED';

  @override
  String get fvisNoData => 'NO DATA';

  @override
  String get fvisInvalid => 'INVALID';

  @override
  String get fvisError => 'ERROR';

  @override
  String get fvisUpToDate => 'UP TO DATE';

  @override
  String get fvisSyncing => 'SYNCING';

  @override
  String get fvisScanning => 'SCANNING';

  @override
  String get folderStartEngineHint =>
      'Start the engine (Status tab) and wait for the REST connection before managing folders.';

  @override
  String get folderOpGrantStorageAccess => 'Granting storage access';

  @override
  String get folderAllFilesAccessHint =>
      'Enable \"All files access\" for Syncthing Flow in the system page, then come back and pick the folder again.';

  @override
  String get folderStorageDialogTitle => 'Storage access needed';

  @override
  String get folderStorageDialogMessage =>
      'The sync engine needs read/write access to the folder you pick. Android requires \"All files access\" for Syncthing Flow. Grant it now?';

  @override
  String get folderOpenSettings => 'Open settings';

  @override
  String folderRemoveConfirmTitle(String label) {
    return 'Remove folder \"$label\"?';
  }

  @override
  String folderRemoveConfirmMessage(String path) {
    return 'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in \"$path\" are NOT deleted.';
  }

  @override
  String get folderConfirmRemove => 'Remove folder';

  @override
  String get folderOpRemove => 'Removing folder';

  @override
  String get folderOpUpdate => 'Updating folder';

  @override
  String get folderIgnoreOfferTitle => 'Ignore folder offer?';

  @override
  String folderIgnoreOfferMessage(String label) {
    return 'Ignores the \"$label\" folder shared by this device. The offering device is notified and will not re-offer it; you can still accept a new offer later.';
  }

  @override
  String get folderIgnore => 'Ignore';

  @override
  String get folderOpIgnoreOffer => 'Ignoring offer';

  @override
  String get folderTitle => 'Folders';

  @override
  String get folderAddButton => 'Add folder';

  @override
  String get folderLoadErrorTitle => 'Cannot read folders';

  @override
  String get folderEmptyHintManage =>
      'Add a folder to start syncing. You will pick its location with the system picker.';

  @override
  String get folderEmptyHintStartEngine =>
      'The engine is not managing folders yet — start it first.';

  @override
  String get folderOffersHeader => 'Incoming folder offers';

  @override
  String get folderSyncingHeader => 'Syncing folders';

  @override
  String get folderNoneConfigured => 'No folders configured yet.';

  @override
  String get folderEmptyTitle => 'No folders yet';

  @override
  String folderOfferCardTitle(String id, String title) {
    return '\"$title\" (id: $id)';
  }

  @override
  String folderOfferedBy(String device) {
    return 'Offered by $device…';
  }

  @override
  String get folderAccept => 'Accept';

  @override
  String get folderTypeSendOnly => 'send only';

  @override
  String get folderTypeReceiveOnly => 'receive only';

  @override
  String get folderTypeSendReceive => 'send & receive';

  @override
  String folderPullErrorsBadge(int count) {
    return '$count errors';
  }

  @override
  String folderBytesOf(String done, String total) {
    return '$done of $total';
  }

  @override
  String folderFilesCount(int count, String done, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return '$done / $total $_temp0';
  }

  @override
  String get folderPausedLabel => 'paused';

  @override
  String get folderNotShared => 'not shared';

  @override
  String folderSharedWith(String devices) {
    return 'shared with $devices';
  }

  @override
  String get folderTooltipEdit => 'Edit folder';

  @override
  String get folderTooltipResume => 'Resume folder';

  @override
  String get folderTooltipPause => 'Pause folder';

  @override
  String get folderTooltipRemove => 'Remove folder';

  @override
  String get folderFormEditTitle => 'Edit folder';

  @override
  String get folderFormAddTitle => 'Add folder';

  @override
  String folderAcceptOfferNote(String device, String name) {
    return 'Accepting the folder offer \"$name\" from $device… — the folder ID is fixed by the offer.';
  }

  @override
  String get folderFieldLabel => 'Label';

  @override
  String get folderFieldLabelHint => 'e.g. Photos';

  @override
  String get folderFieldId => 'Folder ID';

  @override
  String get folderFieldIdHelperFixed => 'Fixed for existing folders';

  @override
  String get folderFieldIdHelperUnique =>
      'Unique, lowercase letters/digits/dashes';

  @override
  String get folderIdRegenerate => 'Generate a new random folder ID';

  @override
  String get folderFieldLocationFixed => 'Location (fixed)';

  @override
  String get folderFieldLocationFixedHelper =>
      'The path of an existing folder cannot be changed here.';

  @override
  String get folderFieldLocation => 'Location on this device';

  @override
  String get folderFieldLocationHelper =>
      'Pick a directory via the button or type an absolute path.';

  @override
  String folderAppStorageHelper(String dir) {
    return 'App storage (no permissions needed): $dir';
  }

  @override
  String get folderPickButton => 'Choose location…';

  @override
  String get folderUseAppStorageButton => 'Use app storage';

  @override
  String get folderSegmentSendReceive => 'Send & receive';

  @override
  String get folderSegmentSendOnly => 'Send only';

  @override
  String get folderSegmentReceiveOnly => 'Receive only';

  @override
  String get folderWatchTitle => 'Watch for changes';

  @override
  String get folderWatchSubtitle =>
      'Near-realtime syncing via filesystem watching';

  @override
  String get folderShareHeader => 'Share with devices';

  @override
  String get folderNoDevicesHint =>
      'No other devices configured yet. Add one on the Devices tab to sync this folder with it.';

  @override
  String get folderFormSave => 'Save changes';

  @override
  String get folderFormCreate => 'Create folder';

  @override
  String get folderErrorIdRequired => 'Folder ID is required.';

  @override
  String get folderErrorPickLocation => 'Pick a location for the folder.';

  @override
  String folderErrorIdInUse(String id) {
    return 'Folder ID \"$id\" is already in use.';
  }

  @override
  String get folderOpSaveFolder => 'Saving folder';

  @override
  String get folderOpCreateFolder => 'Creating folder';

  @override
  String get ignoreTitle => 'Ignore patterns';

  @override
  String get ignoreSaveTooltip => 'Save patterns';

  @override
  String get ignoreIntro =>
      'One pattern per line, saved to the folder\'\'s .stignore. Patterns are shared between devices. Examples:';

  @override
  String ignoreAppendTooltip(String pattern) {
    return 'Append $pattern to the patterns';
  }

  @override
  String get ignoreReadFailed => 'Read failed.';

  @override
  String get ignoreRetry => 'Retry';

  @override
  String get ignoreEmptyHint =>
      'No .stignore exists yet — enter patterns to create one';

  @override
  String get ignorePatternsLabel => 'Patterns (one per line)';

  @override
  String get ignoreSave => 'Save';

  @override
  String ignoreExpandedToggle(int count) {
    return 'Engine-expanded ($count patterns)';
  }

  @override
  String ignoreEngineError(String error) {
    return 'Engine pattern error: $error';
  }

  @override
  String get ignoreExpandedExplainer =>
      'What the engine expands your patterns to (read-only, from the engine):';

  @override
  String get ignoreOperationSave => 'Saving ignore patterns';

  @override
  String ignoreSavedWithEngineError(String error) {
    return 'Saved — the engine reports a pattern problem: $error';
  }

  @override
  String get ignoreSaved =>
      'Ignore patterns saved. New patterns apply on the next scan (use Rescan to apply immediately).';

  @override
  String get qrScreenTitle => 'Scan device QR';

  @override
  String get qrToggleTorchTooltip => 'Toggle torch';

  @override
  String get qrScanHint =>
      'Point the camera at the other device\'\'s QR code (Status tab → device card, or the Web GUI).';

  @override
  String get qrPermissionDenied =>
      'Camera access was denied. The scanner needs the camera to read QR codes — nothing is recorded or uploaded. You can grant access below, or type the device ID manually instead.';

  @override
  String qrScannerFailed(String error, String detail) {
    return 'The scanner could not start: $error ($detail).';
  }

  @override
  String get qrNoFurtherDetail => 'no further detail';

  @override
  String get qrTryAgain => 'Try again';

  @override
  String get qrClose => 'Close';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSyncthingSectionTitle => 'Syncthing settings';

  @override
  String get settingsSyncthingSectionBody =>
      'Device name, discovery, relays, NAT traversal and transfer limits — configured natively, saved straight to the engine. A raw JSON editor covers every option Syncthing has.';

  @override
  String get settingsOpenSyncthingSettings => 'Open Syncthing settings';

  @override
  String get settingsHelpSectionTitle => 'Help & technical';

  @override
  String get settingsTroubleshootButton => 'Troubleshoot';

  @override
  String get settingsDiagnosticsButton => 'Diagnostics';

  @override
  String get settingsBuildIdentityTitle => 'Build identity';

  @override
  String get settingsUiBuildLabel => 'UI build';

  @override
  String get settingsApkBuildLabel => 'APK build';

  @override
  String settingsApkBuildValue(String version, int build) {
    return 'v$version (build $build)';
  }

  @override
  String get settingsApkBuildMismatch => '  — MISMATCH: stale APK';

  @override
  String get settingsEngineSectionTitle => 'Engine';

  @override
  String get settingsVersionLabel => 'Version';

  @override
  String get settingsReading => 'reading…';

  @override
  String get settingsStartEngineToRead => 'start the engine to read';

  @override
  String settingsEngineVersionValue(String version, String codename) {
    return '$version \"$codename\"';
  }

  @override
  String get settingsPinnedLabel => 'Pinned';

  @override
  String get settingsAbiLabel => 'ABI';

  @override
  String get settingsBinaryLabel => 'Binary';

  @override
  String get settingsDataDirLabel => 'Data dir';

  @override
  String get settingsThisDeviceTitle => 'This device';

  @override
  String get settingsDeviceIdLabel => 'Device ID';

  @override
  String get settingsSyncOverviewTitle => 'Sync overview';

  @override
  String get settingsStartEngineToReadConfig =>
      'Start the engine to read the live configuration.';

  @override
  String get settingsFoldersLabel => 'Folders';

  @override
  String get settingsRemoteDevicesLabel => 'Remote devices';

  @override
  String get settingsSyncReadErrors =>
      'Some live reads failed — see the dashboard for details.';

  @override
  String get settingsBackgroundTitle => 'Background';

  @override
  String get settingsBackgroundExplainer =>
      'While the engine runs, a persistent foreground service keeps it alive and its notification truthful. The engine restarts itself if it stops responding (bounded retries), and resumes after a reboot or app update when it was running before. If the system still stops it, exempting the app from battery optimizations (next row) tells Android to leave the synchronization alone.';

  @override
  String get settingsWebGuiTitle => 'Web GUI';

  @override
  String settingsWebGuiStateError(String error) {
    return 'Web GUI unavailable: $error';
  }

  @override
  String get settingsWebGuiExplainer =>
      'The engine ships its own web interface on this device. This opens it in your EXTERNAL browser — the app itself stays native, and your API key is never placed in the link. The browser will show the engine\'\'s self-signed-certificate warning (expected).';

  @override
  String get settingsAddressLabel => 'Address';

  @override
  String get settingsOpenInBrowser => 'Open in browser';

  @override
  String get settingsStartEngineFirst => 'Start the engine first';

  @override
  String get settingsBackupRestoreTitle => 'Backup & restore';

  @override
  String get settingsBackupExplainer =>
      'A backup contains the engine configuration AND this device\'\'s identity (config.xml, certificates, private key). Restoring one replaces the whole configuration — always confirmed first, with a safety copy of the current files kept before anything is overwritten.';

  @override
  String get settingsWorking => 'Working…';

  @override
  String get settingsExportButton => 'Export configuration';

  @override
  String get settingsImportButton => 'Import a backup';

  @override
  String get settingsNothingToExport =>
      'Nothing to export yet: the engine configuration is created on first start.';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String settingsPermissionStateError(String error) {
    return 'Permission state unavailable: $error';
  }

  @override
  String settingsPermissionGrantedPre33(int sdkInt) {
    return 'Granted (Android $sdkInt — no runtime permission needed)';
  }

  @override
  String get settingsPermissionGranted => 'Granted';

  @override
  String get settingsPermissionDenied =>
      'Denied — background notifications are hidden; the engine still runs';

  @override
  String settingsPermissionAskFailed(String error) {
    return 'Could not ask: $error';
  }

  @override
  String get settingsPermissionNotAsked => 'Not asked yet';

  @override
  String get settingsAsking => 'Asking…';

  @override
  String get settingsAskForPermission => 'Ask for permission';

  @override
  String get settingsStorageTitle => 'Storage';

  @override
  String settingsStorageStateError(String error) {
    return 'Storage state unavailable: $error';
  }

  @override
  String get settingsStorageGranted =>
      'Granted — the engine can sync shared folders anywhere';

  @override
  String get settingsStorageNotGranted =>
      'Not granted — pick folders in app storage, or grant access';

  @override
  String get settingsAppStorageLabel => 'App storage';

  @override
  String get settingsGrantStorage => 'Grant storage access';

  @override
  String get settingsRetry => 'Retry';

  @override
  String get settingsAboutTitle => 'About';

  @override
  String get settingsAboutTagline =>
      'An independent Syncthing client for Android';

  @override
  String settingsAboutEngineVersion(String version) {
    return 'Engine: Syncthing $version';
  }

  @override
  String get settingsChangelogButton => 'Changelog';

  @override
  String get settingsGitHubButton => 'GitHub';

  @override
  String get settingsMackeosButton => 'mackeos.com';

  @override
  String settingsLicenseAppVersion(String version, String build) {
    return '$version (build $build)';
  }

  @override
  String get settingsLicensesButton => 'Licenses';

  @override
  String settingsAboutLegal(String engine) {
    return '© 2026 mackeos — Syncthing Flow is an independent client for the Syncthing engine. It is not affiliated with or endorsed by the Syncthing project. The embedded engine is unmodified Syncthing v$engine, licensed under MPL-2.0.';
  }

  @override
  String get settingsOperationBattery => 'Battery optimization';

  @override
  String settingsBatteryStateError(String error) {
    return 'Battery-optimization state unavailable: $error';
  }

  @override
  String get settingsBatteryExempted =>
      'Exempted — Android will not aggressively stop synchronization';

  @override
  String get settingsBatteryOptimized =>
      'Optimized — Android MAY stop the engine under battery pressure';

  @override
  String get settingsOpenBatterySettings => 'Open battery settings';

  @override
  String get settingsRequestExemption => 'Request exemption';

  @override
  String get settingsWebGuiConfirmTitle => 'Open the Web GUI in your browser?';

  @override
  String settingsWebGuiConfirmMessage(String url) {
    return 'Opens $url in your device browser (the engine\'\'s own web interface — not part of this app).\n\nThe browser will warn about an untrusted certificate: the engine uses a self-signed HTTPS certificate that this app pins. This is expected for a local address; accept it in the browser to continue. The API key is never placed in the link.';
  }

  @override
  String get settingsWebGuiConfirmOpen => 'Open browser';

  @override
  String get settingsOperationOpenWebGui => 'Opening the Web GUI';

  @override
  String get settingsWebGuiNotOpened => 'The browser did not open.';

  @override
  String get settingsExportConfirmTitle => 'Export the engine configuration?';

  @override
  String get settingsExportConfirmMessage =>
      'Writes the engine\'\'s configuration and identity (config.xml, certificates, private key) to a file you choose.\n\nThe file contains the engine\'\'s API key and private identity key — keep it private. Do not share it like you share a device ID.';

  @override
  String get settingsExportConfirmAction => 'Choose location';

  @override
  String settingsBackupWritten(int count, String size) {
    return 'Backup written: $count entries, $size KB.';
  }

  @override
  String get settingsOperationExportConfig => 'Exporting configuration';

  @override
  String get settingsOperationImportConfig => 'Importing configuration';

  @override
  String get settingsImportNotABackup =>
      'The selected file is not a Syncthing Flow configuration backup (no config.xml inside).';

  @override
  String get settingsImportConfirmTitle => 'Replace the engine configuration?';

  @override
  String settingsImportConfirmMessage(
    int deviceCount,
    int folderCount,
    String runningWarning,
  ) {
    return 'This backup holds $deviceCount device(s) and $folderCount folder(s).\n\nImporting REPLACES the entire engine configuration AND this device\'\'s identity: the device ID changes, existing peers must re-approve this device, and folder paths must exist on this device. Your current configuration is kept as a safety copy first. This cannot be applied while the engine is running.$runningWarning';
  }

  @override
  String get settingsImportEngineRunningWarning =>
      '\n\nThe engine is currently RUNNING — you will be asked to stop it first.';

  @override
  String get settingsImportConfirmAction => 'Import and replace';

  @override
  String get settingsStopToImportTitle => 'Stop the engine to import?';

  @override
  String get settingsStopToImportMessage =>
      'The configuration can only be replaced while the engine is stopped. Stop the engine now and import? (After the import the engine stays stopped until you start it again.)';

  @override
  String get settingsStopToImportAction => 'Stop engine and import';

  @override
  String get settingsImportTimeoutError =>
      'The engine did not reach a stopped state in time; nothing was imported. Try again once the engine shows stopped.';

  @override
  String get settingsImportedTitle => 'Configuration imported';

  @override
  String get settingsImportedBody =>
      'The engine configuration was replaced. The previous files are kept in a pre-import-backup folder inside the app\'\'s data directory.\n\nThe engine is stopped — start it from the Status tab. If it was synced with other devices, they need to re-approve this device\'\'s new ID (shown on the Status tab).';

  @override
  String get settingsUnderstood => 'Understood';

  @override
  String get settingsOperationOpenLink => 'Opening the link';

  @override
  String settingsOpenLinkError(String uri) {
    return 'No app could open $uri.';
  }

  @override
  String settingsCopyTooltip(String label) {
    return 'Copy $label';
  }

  @override
  String settingsCopied(String label) {
    return '$label copied';
  }

  @override
  String get settingsAppearanceTitle => 'Appearance';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeFollowSystem => 'Follow system';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsColorsDark => 'Colors (dark theme)';

  @override
  String get settingsColorsLight => 'Colors (light theme)';

  @override
  String get settingsColorsHelperDark => 'Used when the dark theme is active';

  @override
  String get settingsColorsHelperLight => 'Used when the light theme is active';

  @override
  String get settingsLauncherLabel => 'Launcher icon';

  @override
  String get settingsLauncherHelper =>
      'Node Ring finish on your home screen; some launchers refresh after a short delay';

  @override
  String get settingsAppearanceNote =>
      'Colors apply instantly; the launcher icon switch may take a moment to appear on some devices.';

  @override
  String get homeStartEngineToReadDeviceId =>
      'Start the engine to read this device ID.';

  @override
  String get homeStartEngineToRescan =>
      'Start the engine and wait for the folder list to rescan.';

  @override
  String homeRescanRequested(int count) {
    return 'Rescan requested for $count folder(s).';
  }

  @override
  String get homeTooltipMyDeviceId => 'My device ID (QR)';

  @override
  String get homeRecentActivity => 'Recent activity';

  @override
  String get homeTooltipConnectionDetails => 'Connection details';

  @override
  String get homeTooltipRescanAll => 'Rescan all folders';

  @override
  String get homeStartupFailed => 'Startup failed';

  @override
  String homeEngineStatusSemantics(String status) {
    return 'Engine status: $status';
  }

  @override
  String get homeSemanticsOpenConnections => 'Open connection details';

  @override
  String get homeDownloadLabel => 'DOWNLOAD';

  @override
  String get homeUploadLabel => 'UPLOAD';

  @override
  String homeRateSemantics(String label, String rate, String total) {
    return '$label rate $rate, total $total';
  }

  @override
  String get homeUnknown => 'unknown';

  @override
  String get homeTotalMissing => 'total —';

  @override
  String homeTotalBytes(String total) {
    return 'total $total';
  }

  @override
  String get homeUptimeLabel => 'UPTIME';

  @override
  String get homeSinceEngineStart => 'since engine start';

  @override
  String get homeUptimeUnknownTooltip => 'Uptime unknown — start the engine.';

  @override
  String homeUptimeStartedTooltip(String startTime, String uptime) {
    return 'Engine started $startTime · up $uptime';
  }

  @override
  String homeUptimeSemantics(String value) {
    return 'Engine uptime $value';
  }

  @override
  String get homeSemanticsStartEngine => 'Start engine';

  @override
  String get homeStart => 'Start';

  @override
  String get homeSemanticsStopEngine => 'Stop engine';

  @override
  String get homeStop => 'Stop';

  @override
  String get homeSemanticsRestartEngine => 'Restart engine';

  @override
  String get homeRestart => 'Restart';

  @override
  String get homeStartEngineForActivity =>
      'Start the engine to see live activity.';

  @override
  String get homeWaitingForEvents => 'Waiting for engine events…';

  @override
  String get homeDeviceIdTitle => 'Device ID';

  @override
  String get homeQrHint => 'Let the other device scan this (or share your ID).';

  @override
  String get homeDeviceIdCopied => 'Device ID copied.';

  @override
  String get homeCopy => 'Copy';

  @override
  String homeShareMyDeviceId(String id) {
    return 'My Syncthing device ID: $id';
  }

  @override
  String get homeOpSharingDeviceId => 'Sharing device ID';

  @override
  String get homeShare => 'Share';

  @override
  String homeRunningVersion(String version) {
    return 'Running $version';
  }

  @override
  String homeErrorOccurredOn(String version) {
    return 'Error occurred on $version';
  }

  @override
  String get homeHideDetails => 'Hide details';

  @override
  String get homeViewDetails => 'View details';

  @override
  String get homeRetry => 'Retry';

  @override
  String get homeOnboardingWelcome => 'Welcome to Syncthing Flow';

  @override
  String get homeOnboardingIntro =>
      'This app runs the real Syncthing synchronization engine on your device. On first start it creates a unique engine identity (device ID) and a private configuration in this app\'\'s storage. Nothing is uploaded anywhere: synchronization only happens with devices you explicitly pair later.';

  @override
  String get homeOnboardingNotifications =>
      'On Android 13+ the app will ask whether to allow notifications. The engine runs either way — the notification keeps the synchronization visible and protected in the background.';

  @override
  String get homeOnboardingIdentityNote =>
      'The identity is generated only when you press the button below — nothing is created until then.';

  @override
  String get homeOnboardingCreating => 'Creating configuration…';

  @override
  String get homeOnboardingCreate => 'Create engine configuration';

  @override
  String get homeStateWaitingRest =>
      'Waiting for the engine REST API to answer…';

  @override
  String homeStateStoppedExitCode(int exitCode) {
    return 'Engine stopped (exit code $exitCode). Configuration preserved.';
  }

  @override
  String get homeStateStopped => 'Engine stopped. Configuration preserved.';

  @override
  String get homeStateUnknownError => 'Unknown engine error.';

  @override
  String get homeStateInitializing => 'Initializing…';

  @override
  String get syncsetTitle => 'Syncthing settings';

  @override
  String get syncsetThisDeviceTitle => 'This device';

  @override
  String get syncsetDeviceNameLabel => 'Device name';

  @override
  String get syncsetDeviceNameHelper =>
      'Shown to other devices you sync with. Saved separately and broadcast to all peers.';

  @override
  String get syncsetSaving => 'Saving…';

  @override
  String get syncsetSaveName => 'Save name';

  @override
  String get syncsetDiscoveryTitle => 'Discovery & connections';

  @override
  String get syncsetGlobalDiscoveryLabel => 'Global discovery';

  @override
  String get syncsetGlobalDiscoveryHint =>
      'Announce this device to Syncthing\'\'s global discovery network so peers can find it behind NAT.';

  @override
  String get syncsetLocalDiscoveryLabel => 'Local discovery';

  @override
  String get syncsetLocalDiscoveryHint =>
      'Broadcast on the local network to find nearby devices without any infrastructure.';

  @override
  String get syncsetRelaysLabel => 'Relays';

  @override
  String get syncsetRelaysHint =>
      'Allow connecting through relay servers when a direct connection is impossible.';

  @override
  String get syncsetNatLabel => 'NAT traversal (UPnP)';

  @override
  String get syncsetNatHint =>
      'Ask the router to open a port automatically (UPnP / NAT-PMP).';

  @override
  String get syncsetLimitLanLabel => 'Limit bandwidth in LAN';

  @override
  String get syncsetLimitLanHint =>
      'Apply the transfer limits below to local-network devices too (they are exempt by default).';

  @override
  String get syncsetListenLabel => 'Listen addresses';

  @override
  String get syncsetBandwidthTitle => 'Bandwidth';

  @override
  String get syncsetMaxSendLabel => 'Max send KiB/s';

  @override
  String get syncsetMaxRecvLabel => 'Max receive KiB/s';

  @override
  String get syncsetUnlimitedHelper => '0 = unlimited';

  @override
  String get syncsetFolderOffersTitle => 'Folder offers';

  @override
  String get syncsetShareBackLabel => 'Share back with folder owner';

  @override
  String get syncsetShareBackHint =>
      'When you accept a folder offer, the offering device is pre-checked in the share list — the folder is shared back automatically, like the official Syncthing client.';

  @override
  String get syncsetApplying => 'Applying…';

  @override
  String get syncsetApplyConnectionSettings => 'Apply connection settings';

  @override
  String get syncsetOperationSaveDeviceName => 'Saving the device name';

  @override
  String get syncsetNameEmptyError => 'The device name cannot be empty.';

  @override
  String get syncsetNameSaved => 'Device name saved — visible to all peers.';

  @override
  String get syncsetOperationApplySettings => 'Applying settings';

  @override
  String get syncsetSavedRestartRequired =>
      'Saved. The engine needs a restart to apply everything.';

  @override
  String get syncsetSavedApplied => 'Settings saved and applied.';

  @override
  String syncsetInvalidJson(String message) {
    return 'Invalid JSON: $message';
  }

  @override
  String get syncsetRawMustBeObject =>
      'The options document must be a JSON object.';

  @override
  String get syncsetOperationSaveRaw => 'Saving raw options';

  @override
  String get syncsetRawSavedRestartRequired =>
      'Raw options saved. The engine needs a restart to apply everything.';

  @override
  String get syncsetRawSavedApplied => 'Raw options saved and applied.';

  @override
  String get syncsetRestartConfirmTitle => 'Restart the engine?';

  @override
  String get syncsetRestartConfirmMessage =>
      'The engine restarts to apply the pending configuration. Active transfers pause and resume afterwards; nothing is lost.';

  @override
  String get syncsetRestart => 'Restart';

  @override
  String get syncsetOperationRestartEngine => 'Restarting the engine';

  @override
  String get syncsetRestartRequiredBanner =>
      'A restart is required to fully apply configuration changes.';

  @override
  String get syncsetRetry => 'Retry';

  @override
  String get syncsetRawTitle => 'Raw options (JSON)';

  @override
  String get syncsetEdited => 'edited';

  @override
  String get syncsetRawExplainer =>
      'The complete engine options object. Everything here is documented in the Syncthing configuration reference. Saved with REPLACE semantics — removed keys are removed. The engine validates the schema and rejects invalid values verbatim.';

  @override
  String get syncsetSaveRaw => 'Save raw options';

  @override
  String get troubleTitle => 'Troubleshoot';

  @override
  String get troubleTagline => 'Common problems, in plain words.';

  @override
  String get troubleDeviceMissingSymptom => 'My other device doesn’t appear';

  @override
  String get troubleDeviceMissingSolution =>
      'Both devices must be on the same network and running Syncthing with the engine started. If the other device is a phone on mobile data, it cannot be discovered — connect it to the same Wi-Fi, or add it manually by device ID.';

  @override
  String get troubleWaitingToConnectSymptom =>
      'Folders stay “Waiting to connect”';

  @override
  String get troubleWaitingToConnectSolution =>
      'The folder is shared, but the peer holding the data is not connected. Check that the peer is online and has accepted the folder share on their side.';

  @override
  String get troubleBackgroundSyncSymptom =>
      'Syncing stops when the app is in the background';

  @override
  String get troubleBackgroundSyncSolution =>
      'Android may be putting the app to sleep. Settings ▸ Background asks Android to exempt the engine from battery optimizations — that is the single most effective fix on most phones.';

  @override
  String get troublePermissionSymptom =>
      'Folder errors mention permissions or missing paths';

  @override
  String get troublePermissionSolution =>
      'The folder’s location must exist and be readable. If storage access was revoked, Settings ▸ Storage has the grant button; folders stored in app storage never lose access.';

  @override
  String get troubleConflictSymptom => 'A sync conflict file appeared';

  @override
  String get troubleConflictSolution =>
      'Conflicts are safe: the file was changed on two devices at once, so Syncthing kept both versions. The conflicted copy is marked “conflict” — compare them and delete the one you don’t want.';

  @override
  String get troubleCertSymptom =>
      'The browser warns about the Web GUI certificate';

  @override
  String get troubleCertSolution =>
      'Expected: the GUI uses the engine’s own locally-generated certificate instead of a paid one. It is safe on this device; the connection never leaves your phone.';

  @override
  String get settingsLayoutDirectionLabel => 'Layout direction';

  @override
  String get settingsLayoutDirectionHelper =>
      'Force the whole app left-to-right or right-to-left; system follows the app language.';

  @override
  String get settingsLayoutDirectionSystem => 'System';

  @override
  String get settingsLayoutDirectionLtr => 'Left to right';

  @override
  String get settingsLayoutDirectionRtl => 'Right to left';

  @override
  String get settingsLanguageSectionTitle => 'Language';

  @override
  String get settingsLanguageLabel => 'App language';

  @override
  String get settingsLanguageHelper => 'System follows the device language.';

  @override
  String get settingsLanguageSystem => 'System language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguagePersian => 'Persian';

  @override
  String get settingsLanguageMapsRow => 'Custom language maps';

  @override
  String get settingsLanguageMapsHelper =>
      'Run the app in any language: export the example map, edit the values, import it back. Missing keys fall back to English.';

  @override
  String get lmapTitle => 'Language maps';

  @override
  String lmapIntro(String version) {
    return 'Custom translations ride on top of the built-in languages. Export the example map (every app string in English), edit any values offline, then import the file back. Missing keys fall back to English; the app never needs a server. Maps are written for app version $version but keep working after minor updates.';
  }

  @override
  String get lmapExportTemplateAction => 'Export example map';

  @override
  String get lmapImportAction => 'Import map';

  @override
  String get lmapEmpty =>
      'No custom maps installed yet. Export the example map, translate what you need, then import it.';

  @override
  String lmapCoveragePercent(String percent) {
    return '$percent% translated';
  }

  @override
  String lmapEntryCount(int count) {
    return '$count strings';
  }

  @override
  String lmapWarningsCount(int count) {
    return '$count notes';
  }

  @override
  String get lmapRemoveTooltip => 'Remove this map';

  @override
  String get lmapRemoveConfirmTitle => 'Remove language map?';

  @override
  String lmapRemoveConfirmMessage(String name, String code) {
    return 'The app stops using $name ($code) immediately. The file on your storage is not touched.';
  }

  @override
  String get lmapRemoveConfirmAction => 'Remove map';

  @override
  String get lmapImportSuccessTitle => 'Map installed';

  @override
  String lmapImportSuccessBody(
    String name,
    String code,
    String percent,
    int notes,
  ) {
    return '$name ($code) is active: $percent of the app strings translated, $notes notes from validation.';
  }

  @override
  String get lmapExportSuccess =>
      'Example map saved. Edit meta.targetLanguage and the values, then import the file back.';

  @override
  String get lmapOperationImport => 'Importing the language map';

  @override
  String get lmapOperationExport => 'Exporting the example map';

  @override
  String get settingsWifiOnlyLabel => 'Sync only on Wi-Fi';

  @override
  String get settingsWifiOnlyHint =>
      'Pauses all folders automatically while the device has no Wi-Fi (Ethernet counts too). Resumes the moment Wi-Fi is back. Default off.';

  @override
  String get settingsChargingOnlyLabel => 'Sync only while charging';

  @override
  String get settingsChargingOnlyHint =>
      'Pauses all folders automatically while the device is unplugged. Resumes as soon as power is connected. Default off.';

  @override
  String get settingsResumeAfterBootLabel => 'Resume after device restart';

  @override
  String get settingsResumeAfterBootHint =>
      'When the phone reboots or the app updates, the engine starts again if it was running before. Default on.';

  @override
  String get settingsEventsLabel => 'Sync event notifications';

  @override
  String get settingsEventsHint =>
      'Notifies when a folder finishes syncing, when the engine had to restart itself, and when a new device asks to connect.';

  @override
  String get settingsSuspendedWifi =>
      'Paused by Wi-Fi-only condition — waiting for Wi-Fi';

  @override
  String get settingsSuspendedCharging =>
      'Paused by charging condition — waiting for power';

  @override
  String get settingsSuspendedBoth =>
      'Paused by run conditions — waiting for Wi-Fi or power';

  @override
  String get settingsSuspendedManual =>
      'Paused from the notification (Stop All) — Resume All starts it again';

  @override
  String get settingsSuspendedGeneric =>
      'Folders are paused by a background rule';

  @override
  String get settingsOemCardTitle => 'Manufacturer background restrictions';

  @override
  String get settingsOemCardBody =>
      'Some manufacturers (Xiaomi, Huawei, Oppo, Vivo, Samsung…) force-stop background apps regardless of battery optimization. If synchronization stops while the app is closed, allow autostart and remove battery restrictions for Syncthing Flow in the manufacturer\'s own settings.';

  @override
  String get settingsOemOpenButton => 'Open manufacturer settings';

  @override
  String get settingsOemNotOpened =>
      'No manufacturer settings page could be opened on this device.';

  @override
  String get settingsUpdatesTitle => 'Updates';

  @override
  String get settingsUpdatesCheckNow => 'Check now';

  @override
  String get settingsUpdatesChecking => 'Checking…';

  @override
  String get settingsUpdatesAutoLabel => 'Check for updates weekly';

  @override
  String get settingsUpdatesAutoHint =>
      'Contacts the release feed at most once a week. Off by default — the app never contacts anything unless you turn this on.';

  @override
  String get settingsUpdatesNeverChecked => 'Not checked yet';

  @override
  String settingsUpdatesLastChecked(String when) {
    return 'Last checked $when';
  }

  @override
  String settingsUpdatesUpToDate(String version) {
    return 'You are on the latest version ($version)';
  }

  @override
  String settingsUpdatesAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String get settingsUpdatesCheckFailedShort => 'The check did not go through';

  @override
  String get settingsUpdatesOperation => 'Update check';

  @override
  String get settingsUpdatesCurrentTitle => 'Up to date';

  @override
  String get settingsUpdatesAvailableTitle => 'Update available';

  @override
  String settingsUpdatesReleased(String when) {
    return 'Released $when';
  }

  @override
  String get settingsUpdatesExpectedSha => 'Expected SHA-256';

  @override
  String get settingsUpdatesDownload => 'Download APK';

  @override
  String get settingsUpdatesButton => 'Check for update';

  @override
  String settingsUpdatesFoundShort(String version) {
    return 'v$version available';
  }

  @override
  String get settingsOpenWebGuiButton => 'Open Web GUI';

  @override
  String get shareInboundTitle => 'Shared items';

  @override
  String get shareInboundExplainer =>
      'These items were shared from another app. Pick a sync folder to copy them into.';

  @override
  String get shareInboundSharedText => 'Shared text';

  @override
  String get shareInboundChooseFolder => 'Destination folder';

  @override
  String get shareInboundImport => 'Copy into folder';

  @override
  String get shareInboundImporting => 'Copying…';

  @override
  String get shareInboundDiscard => 'Discard';

  @override
  String get shareInboundEmpty => 'Nothing was shared.';

  @override
  String get shareInboundNoFolders => 'No sync folders yet — add one first.';

  @override
  String shareInboundImportSummary(int count) {
    return '$count item(s) copied';
  }

  @override
  String get shareInboundEngineOffTitle => 'The sync engine isn\'t running';

  @override
  String get shareInboundEngineOffBody =>
      'Files are copied into the folder now; syncing starts once the engine runs.';

  @override
  String get shareInboundCachedListNote =>
      'Showing your folders from the last run.';

  @override
  String get shareInboundStartEngine => 'Start engine';

  @override
  String get shareInboundEngineOffNoList =>
      'Your sync folders will appear here once the engine is running.';

  @override
  String get folderVersioningTitle => 'File versioning';

  @override
  String get folderVersioningHelper =>
      'Keeps safe copies when files are overwritten or deleted by syncing. Applies to changes arriving from other devices.';

  @override
  String get folderVersioningKind => 'Versioning';

  @override
  String get folderVersioningNone => 'Off';

  @override
  String get folderVersioningSimple => 'Simple (keep N versions)';

  @override
  String get folderVersioningTrashcan => 'Trash can (deleted files)';

  @override
  String get folderVersioningStaggered => 'Staggered';

  @override
  String get folderVersioningExternal => 'External command';

  @override
  String get folderVersioningParamKeep => 'Versions to keep';

  @override
  String get folderVersioningParamCleanout => 'Days to keep deleted files';

  @override
  String get folderVersioningParamMaxAge => 'Days to keep old versions';

  @override
  String get folderVersioningParamMaxAgeSeconds => 'Max age (seconds)';

  @override
  String get folderVersioningParamCommand => 'Command';

  @override
  String get folderVersioningParamDefaultNote =>
      'Leave empty for the engine default.';

  @override
  String get folderVersioningParamInvalid => 'Enter a whole number.';

  @override
  String detailConflictsDeleteAll(int count) {
    return 'Delete all $count conflict copies';
  }

  @override
  String get detailConflictsDeleteAllTitle => 'Delete all conflict copies?';

  @override
  String detailConflictsDeleteAllBody(int count) {
    return 'The $count conflict copies in this listing will be removed from disk. The original files stay untouched.';
  }

  @override
  String get detailConflictsDeleteAllConfirm => 'Delete all copies';

  @override
  String get detailConflictsDeleteAllOp => 'Delete all conflict copies';

  @override
  String get detailConflictsResolveOp => 'Resolve conflict copy';

  @override
  String get detailConflictsResolveTooltip => 'Conflict copy actions';

  @override
  String get detailConflictsRestoreTitle => 'Restore this copy?';

  @override
  String detailConflictsRestoreBody(String name) {
    return 'The content of this conflict copy replaces \"$name\". The copy is removed afterwards.';
  }

  @override
  String get detailConflictsRestoreConfirm => 'Restore copy';

  @override
  String get detailConflictsRestoreItem => 'Restore over original';

  @override
  String get detailConflictsDeleteTitle => 'Delete this conflict copy?';

  @override
  String detailConflictsDeleteBody(String name) {
    return '\"$name\" will be removed from disk. The original file stays untouched.';
  }

  @override
  String get detailConflictsDeleteConfirm => 'Delete copy';

  @override
  String get detailConflictsDeleteItem => 'Delete copy';

  @override
  String get diagTitle => 'Diagnostics';

  @override
  String get diagThisDeviceTitle => 'This device';

  @override
  String get diagDeviceIdHint =>
      'Device identity appears after the engine has started once.';

  @override
  String get diagCopyDeviceIdTooltip => 'Copy device ID';

  @override
  String get diagDeviceIdCopied => 'Device ID copied';

  @override
  String diagRunningLine(String app, String engine) {
    return 'Running $app · engine v$engine';
  }

  @override
  String get diagRestNotChecked => 'REST not checked yet';

  @override
  String get diagRestAuthenticated => 'REST authenticated (X-API-Key accepted)';

  @override
  String get diagRestRejected => 'REST rejected the API key';

  @override
  String get diagRestUnreachable => 'REST unreachable';

  @override
  String get diagRestRetryTooltip => 'Retry REST read';

  @override
  String get diagEndpointLabel => 'Endpoint';

  @override
  String diagEndpointValue(String address) {
    return 'https://$address · TLS-pinned to engine cert';
  }

  @override
  String get diagEngineLabel => 'Engine';

  @override
  String get diagAppBuildLabel => 'App build';

  @override
  String diagAppBuildValue(String version, int code) {
    return 'v$version (build $code)';
  }

  @override
  String get diagAppBuildMismatch =>
      '  — MISMATCH: APK is older than the UI expects';

  @override
  String get diagLogTitle => 'Engine log';

  @override
  String diagLogLineCount(int count) {
    return '$count lines';
  }

  @override
  String get diagLogEmpty =>
      'No engine output yet. Start the engine to see its live log.';

  @override
  String get diagLogCopyButton => 'Copy';

  @override
  String get diagLogSaveButton => 'Save';

  @override
  String get diagLogCopied => 'Engine log copied';

  @override
  String get diagLogSaved => 'Engine log saved';

  @override
  String diagLogCopyFailed(String error) {
    return 'Could not copy the engine log: $error';
  }

  @override
  String diagLogSaveFailed(String error) {
    return 'Could not save the engine log: $error';
  }

  @override
  String get settingsSecurityTitle => 'Security';

  @override
  String get settingsSecurityExplainer =>
      'Protect the web interface of the engine with a username and password. Anyone on your Wi-Fi network can open the Web GUI in a browser — credentials keep them out. The in-app Web GUI asks for them once and then stays signed in.';

  @override
  String settingsSecurityStatusOn(String user) {
    return 'GUI protection is on — user $user';
  }

  @override
  String get settingsSecurityStatusOff => 'GUI protection is off';

  @override
  String get settingsSecurityEngineOff =>
      'Start the engine to manage GUI access';

  @override
  String get settingsSecurityUsername => 'Username';

  @override
  String get settingsSecurityPassword => 'Password';

  @override
  String get settingsSecurityPasswordKeep =>
      'New password (leave blank to keep the current one)';

  @override
  String get settingsSecurityConfirm => 'Confirm password';

  @override
  String get settingsSecuritySave => 'Save credentials';

  @override
  String get settingsSecurityRemove => 'Remove';

  @override
  String get settingsSecurityRemoveTitle => 'Remove GUI protection?';

  @override
  String get settingsSecurityRemoveMessage =>
      'After this, anyone who can reach this device on the network can open the Web GUI without signing in.';

  @override
  String get settingsSecurityRemoveConfirm => 'Remove';

  @override
  String get settingsSecuritySaved => 'GUI credentials saved';

  @override
  String get settingsSecurityRemoved => 'GUI protection removed';

  @override
  String get settingsSecurityOpSave => 'Save GUI credentials';

  @override
  String get settingsSecurityOpRemove => 'Remove GUI protection';

  @override
  String get settingsSecurityIssueUser => 'Enter a username';

  @override
  String get settingsSecurityIssuePassword => 'Enter a password';

  @override
  String get settingsSecurityIssueConfirm => 'Passwords do not match';

  @override
  String settingsSecurityStateError(String error) {
    return 'Could not read GUI access state: $error';
  }

  @override
  String get folderAdvancedTitle => 'Advanced';

  @override
  String get folderAdvancedPullOrder => 'Pull order';

  @override
  String get folderAdvancedPullOrderHelper =>
      'Order in which out-of-date files are copied from other devices';

  @override
  String get folderOrderRandom => 'Random (default)';

  @override
  String get folderOrderAlphabetic => 'Alphabetic';

  @override
  String get folderOrderNewestFirst => 'Newest first';

  @override
  String get folderOrderOldestFirst => 'Oldest first';

  @override
  String get folderOrderSmallestFirst => 'Smallest first';

  @override
  String get folderOrderLargestFirst => 'Largest first';

  @override
  String get folderAdvancedIgnorePerms => 'Ignore permissions';

  @override
  String get folderAdvancedIgnorePermsHelper =>
      'Do not apply permission bits from other devices (recommended on Android storage)';

  @override
  String get folderAdvancedMaxConflicts => 'Max conflict copies';

  @override
  String get folderAdvancedMaxConflictsHelper =>
      'Copies kept per conflicting file. 0 disables conflict copies, -1 means unlimited, default 10';

  @override
  String get folderAdvancedMaxConflictsInvalid =>
      'Enter a whole number of -1 or more';

  @override
  String folderAdvancedSummaryConflicts(int count) {
    return 'Max conflicts ($count)';
  }

  @override
  String get deviceConnRelayTag => 'relay';

  @override
  String get deviceConnDirectTag => 'direct';

  @override
  String get settingsAboutPoweredBy =>
      'Powered by Syncthing · Built with Flutter';

  @override
  String get licensesCoreTitle => 'Core';

  @override
  String get licensesLibrariesTitle => 'Libraries';

  @override
  String get licensesLibrariesButton => 'View all library licenses';

  @override
  String get licensesViewLicense => 'View license';

  @override
  String get licensesEngineRole =>
      'The sync engine, embedded as a child process — unmodified, pinned, and checksummed. Provenance: native/PROVENANCE.md.';

  @override
  String get licensesFlutterRole => 'The UI framework this app is built with.';

  @override
  String get licensesGoRole => 'The language runtime inside the engine binary.';

  @override
  String get licensesLibrariesEmpty => 'No package licenses are registered.';

  @override
  String get ignorePresetGroupVcs => 'Version control';

  @override
  String get ignorePresetGroupTemp => 'Temp & lock files';

  @override
  String get ignorePresetGroupCaches => 'Caches';

  @override
  String ignorePresetAdded(int count) {
    return 'Added $count.';
  }

  @override
  String get ignorePresetAlready => 'Already in the list.';

  @override
  String get ignoreUndo => 'Undo';

  @override
  String folderBulkPausedAll(int count) {
    return 'All $count folders paused.';
  }

  @override
  String folderBulkResumedAll(int count) {
    return 'All $count folders resumed.';
  }

  @override
  String folderBulkPausePartial(int done, int total, String error) {
    return 'Paused $done of $total folders — $error';
  }

  @override
  String folderBulkResumePartial(int done, int total, String error) {
    return 'Resumed $done of $total folders — $error';
  }

  @override
  String get folderAdvancedWatchDelay => 'Watch delay (seconds)';

  @override
  String get folderAdvancedWatchDelayHelper =>
      'Seconds between a detected change and a rescan. Default 10.';

  @override
  String get folderAdvancedWatchDelayInvalid =>
      'Enter a number of seconds of 0 or more';

  @override
  String get folderAdvancedMinDiskFree => 'Min free disk';

  @override
  String get folderAdvancedMinDiskFreeHelper =>
      'Pause syncing when free space falls below this. Default 1%.';

  @override
  String get folderAdvancedMinDiskFreeInvalid => 'Enter a value of 0 or more';

  @override
  String get folderAdvancedMinDiskFreeUnit => 'Unit';

  @override
  String folderAdvancedSummaryPullOrder(String order) {
    return 'Pull order: $order';
  }

  @override
  String get folderAdvancedSummaryOrderRandom => 'Random';

  @override
  String get folderAdvancedSummaryIgnorePermsOn => 'Ignore permission (on)';

  @override
  String get folderAdvancedSummaryIgnorePermsOff => 'Ignore permission (off)';

  @override
  String folderAdvancedSummaryWatchDelay(String seconds) {
    return 'Watch delay ($seconds s)';
  }

  @override
  String folderAdvancedSummaryMinDiskFree(String value, String unit) {
    return 'Min free disk ($value $unit)';
  }

  @override
  String get deviceMaxRecvLabel => 'Max receive (KiB/s)';

  @override
  String get deviceMaxSendLabel => 'Max send (KiB/s)';

  @override
  String get deviceBandwidthUnlimitedHelper => '0 = unlimited';

  @override
  String get deviceBandwidthInvalid => 'Enter a whole number of 0 or more';

  @override
  String get appLockToggleTitle => 'Require screen unlock';

  @override
  String get appLockToggleHelper =>
      'Lock the app behind the device\'s screen lock (biometric or PIN). The engine keeps syncing while the app is locked.';

  @override
  String get appLockNoScreenLock =>
      'No device screen lock found — set one in Android settings to use this.';

  @override
  String get appLockUnlockButton => 'Unlock';

  @override
  String get appLockAuthReason => 'Unlock Syncthing Flow';

  @override
  String get appLockLockedLabel => 'Locked';

  @override
  String get settingsAboutPrivacy =>
      'No analytics, no telemetry. The app contacts api.github.com only when you check for updates; sync traffic follows your Syncthing configuration.';
}
