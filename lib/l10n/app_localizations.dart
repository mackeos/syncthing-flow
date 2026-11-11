import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get navFolders;

  /// No description provided for @navDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get navDevices;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonNoDetailReported.
  ///
  /// In en, this message translates to:
  /// **'No detail was reported.'**
  String get commonNoDetailReported;

  /// No description provided for @commonOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'{operation} failed'**
  String commonOperationFailed(String operation);

  /// No description provided for @statusConnectingToEngine.
  ///
  /// In en, this message translates to:
  /// **'Connecting to engine…'**
  String get statusConnectingToEngine;

  /// No description provided for @statusStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get statusStarting;

  /// No description provided for @statusEngineDisabled.
  ///
  /// In en, this message translates to:
  /// **'Engine disabled'**
  String get statusEngineDisabled;

  /// No description provided for @statusEngineNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Engine needs attention'**
  String get statusEngineNeedsAttention;

  /// No description provided for @statusReadingEngineState.
  ///
  /// In en, this message translates to:
  /// **'Reading engine state…'**
  String get statusReadingEngineState;

  /// No description provided for @statusIndexingFolders.
  ///
  /// In en, this message translates to:
  /// **'Indexing folders'**
  String get statusIndexingFolders;

  /// No description provided for @statusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get statusSyncing;

  /// No description provided for @statusWaitingForChanges.
  ///
  /// In en, this message translates to:
  /// **'Waiting for changes'**
  String get statusWaitingForChanges;

  /// No description provided for @statusWaitingToConnect.
  ///
  /// In en, this message translates to:
  /// **'Waiting to connect'**
  String get statusWaitingToConnect;

  /// No description provided for @statusNoFoldersYet.
  ///
  /// In en, this message translates to:
  /// **'No folders yet'**
  String get statusNoFoldersYet;

  /// No description provided for @statusUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get statusUpToDate;

  /// No description provided for @devicePauseAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Pause all devices?'**
  String get devicePauseAllTitle;

  /// No description provided for @deviceResumeAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Resume all devices?'**
  String get deviceResumeAllTitle;

  /// No description provided for @devicePauseAllMessage.
  ///
  /// In en, this message translates to:
  /// **'Stops all transfer with every known device until resumed. Folder data on disk is untouched.'**
  String get devicePauseAllMessage;

  /// No description provided for @deviceResumeAllMessage.
  ///
  /// In en, this message translates to:
  /// **'Resumes synchronization with every paused device.'**
  String get deviceResumeAllMessage;

  /// No description provided for @devicePauseAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Pause all'**
  String get devicePauseAllConfirm;

  /// No description provided for @deviceResumeAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Resume all'**
  String get deviceResumeAllConfirm;

  /// No description provided for @devicePausingOperation.
  ///
  /// In en, this message translates to:
  /// **'Pausing devices'**
  String get devicePausingOperation;

  /// No description provided for @deviceResumingOperation.
  ///
  /// In en, this message translates to:
  /// **'Resuming devices'**
  String get deviceResumingOperation;

  /// No description provided for @deviceAllPaused.
  ///
  /// In en, this message translates to:
  /// **'All devices paused.'**
  String get deviceAllPaused;

  /// No description provided for @deviceAllResumed.
  ///
  /// In en, this message translates to:
  /// **'All devices resumed.'**
  String get deviceAllResumed;

  /// No description provided for @deviceManageDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Start the engine (Status tab) and wait for the REST connection before managing devices.'**
  String get deviceManageDisabledHint;

  /// No description provided for @deviceRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove device \"{name}\"?'**
  String deviceRemoveTitle(String name);

  /// No description provided for @deviceRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'This device is removed from Syncthing on THIS device only: folders shared with it stop syncing to it. Files on either device are NOT deleted, and the other device keeps syncing with its other peers.'**
  String get deviceRemoveMessage;

  /// No description provided for @deviceRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get deviceRemoveAction;

  /// No description provided for @deviceRemovingOperation.
  ///
  /// In en, this message translates to:
  /// **'Removing device'**
  String get deviceRemovingOperation;

  /// No description provided for @deviceIgnorePairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Ignore pairing request?'**
  String get deviceIgnorePairingTitle;

  /// No description provided for @deviceIgnorePairingMessage.
  ///
  /// In en, this message translates to:
  /// **'Ignores the request from \"{name}\". The device can try again later; ignoring does not notify it.'**
  String deviceIgnorePairingMessage(String name);

  /// No description provided for @deviceIgnoreAction.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get deviceIgnoreAction;

  /// No description provided for @deviceIgnoringOperation.
  ///
  /// In en, this message translates to:
  /// **'Ignoring request'**
  String get deviceIgnoringOperation;

  /// No description provided for @deviceUpdatingOperation.
  ///
  /// In en, this message translates to:
  /// **'Updating device'**
  String get deviceUpdatingOperation;

  /// No description provided for @deviceScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get deviceScreenTitle;

  /// No description provided for @deviceActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Device actions'**
  String get deviceActionsTooltip;

  /// No description provided for @devicePauseAllMenu.
  ///
  /// In en, this message translates to:
  /// **'Pause all devices'**
  String get devicePauseAllMenu;

  /// No description provided for @deviceResumeAllMenu.
  ///
  /// In en, this message translates to:
  /// **'Resume all devices'**
  String get deviceResumeAllMenu;

  /// No description provided for @deviceAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get deviceAddAction;

  /// No description provided for @deviceLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot read devices'**
  String get deviceLoadErrorTitle;

  /// No description provided for @deviceThisDeviceSection.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get deviceThisDeviceSection;

  /// No description provided for @deviceIncomingRequestsSection.
  ///
  /// In en, this message translates to:
  /// **'Incoming pairing requests'**
  String get deviceIncomingRequestsSection;

  /// No description provided for @deviceKnownDevicesSection.
  ///
  /// In en, this message translates to:
  /// **'Known devices'**
  String get deviceKnownDevicesSection;

  /// No description provided for @deviceEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No other devices yet. Add a device by its ID to pair, or wait for an incoming request after sharing this device ID.'**
  String get deviceEmptyState;

  /// No description provided for @deviceLocalCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Syncthing Flow on this phone'**
  String get deviceLocalCardTitle;

  /// No description provided for @deviceIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied.'**
  String get deviceIdCopied;

  /// No description provided for @deviceCopyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get deviceCopyAction;

  /// No description provided for @deviceHideQr.
  ///
  /// In en, this message translates to:
  /// **'Hide QR'**
  String get deviceHideQr;

  /// No description provided for @deviceShowQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get deviceShowQr;

  /// No description provided for @deviceShareText.
  ///
  /// In en, this message translates to:
  /// **'My Syncthing device ID: {deviceId}'**
  String deviceShareText(String deviceId);

  /// No description provided for @deviceSharingOperation.
  ///
  /// In en, this message translates to:
  /// **'Sharing device ID'**
  String get deviceSharingOperation;

  /// No description provided for @deviceShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get deviceShareAction;

  /// No description provided for @deviceQrHint.
  ///
  /// In en, this message translates to:
  /// **'Let the other device scan this (or share your ID).'**
  String get deviceQrHint;

  /// No description provided for @deviceQrFailed.
  ///
  /// In en, this message translates to:
  /// **'QR failed: {error}'**
  String deviceQrFailed(String error);

  /// No description provided for @deviceFromAddress.
  ///
  /// In en, this message translates to:
  /// **'From {address}'**
  String deviceFromAddress(String address);

  /// No description provided for @devicePairAcceptAction.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get devicePairAcceptAction;

  /// No description provided for @deviceStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get deviceStatusPaused;

  /// No description provided for @deviceStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'connected'**
  String get deviceStatusConnected;

  /// No description provided for @deviceStatusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'disconnected'**
  String get deviceStatusDisconnected;

  /// No description provided for @deviceViaAddress.
  ///
  /// In en, this message translates to:
  /// **'via {address}'**
  String deviceViaAddress(String address);

  /// No description provided for @deviceIntroducerTag.
  ///
  /// In en, this message translates to:
  /// **'introducer'**
  String get deviceIntroducerTag;

  /// No description provided for @deviceResumeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resume device'**
  String get deviceResumeTooltip;

  /// No description provided for @devicePauseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause device'**
  String get devicePauseTooltip;

  /// No description provided for @deviceFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit device'**
  String get deviceFormEditTitle;

  /// No description provided for @deviceFormAcceptingPairing.
  ///
  /// In en, this message translates to:
  /// **'Accepting the pairing request from \"{name}\".'**
  String deviceFormAcceptingPairing(String name);

  /// No description provided for @deviceFormFieldId.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get deviceFormFieldId;

  /// No description provided for @deviceFormFieldIdHelper.
  ///
  /// In en, this message translates to:
  /// **'56 characters, e.g. ABCDEFG-7 digits…'**
  String get deviceFormFieldIdHelper;

  /// No description provided for @deviceIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Device ID is required.'**
  String get deviceIdRequired;

  /// No description provided for @deviceScanQrTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code'**
  String get deviceScanQrTooltip;

  /// No description provided for @deviceFormFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get deviceFormFieldName;

  /// No description provided for @deviceFormFieldNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Laptop'**
  String get deviceFormFieldNameHint;

  /// No description provided for @deviceFormFieldAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get deviceFormFieldAddresses;

  /// No description provided for @deviceFormFieldAddressesHelper.
  ///
  /// In en, this message translates to:
  /// **'Comma separated. \"dynamic\" discovers automatically.'**
  String get deviceFormFieldAddressesHelper;

  /// No description provided for @deviceFormFieldCompression.
  ///
  /// In en, this message translates to:
  /// **'Compression'**
  String get deviceFormFieldCompression;

  /// No description provided for @deviceCompressionMetadataOnly.
  ///
  /// In en, this message translates to:
  /// **'Metadata only'**
  String get deviceCompressionMetadataOnly;

  /// No description provided for @deviceCompressionAll.
  ///
  /// In en, this message translates to:
  /// **'All data'**
  String get deviceCompressionAll;

  /// No description provided for @deviceCompressionOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get deviceCompressionOff;

  /// No description provided for @deviceIntroducerTitle.
  ///
  /// In en, this message translates to:
  /// **'Introducer'**
  String get deviceIntroducerTitle;

  /// No description provided for @deviceIntroducerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This device may introduce us to other devices it knows.'**
  String get deviceIntroducerSubtitle;

  /// No description provided for @deviceAutoAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Always accept folders'**
  String get deviceAutoAcceptTitle;

  /// No description provided for @deviceAutoAcceptSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Folders shared by this device are accepted automatically, without asking (engine autoAcceptFolders).'**
  String get deviceAutoAcceptSubtitle;

  /// No description provided for @deviceAllowedNetworksLabel.
  ///
  /// In en, this message translates to:
  /// **'Allowed networks'**
  String get deviceAllowedNetworksLabel;

  /// No description provided for @deviceAllowedNetworksHelper.
  ///
  /// In en, this message translates to:
  /// **'Comma-separated CIDR list, e.g. 192.168.0.0/16. Empty = connect from any network (engine allowedNetworks).'**
  String get deviceAllowedNetworksHelper;

  /// No description provided for @deviceUntrustedTitle.
  ///
  /// In en, this message translates to:
  /// **'Untrusted device'**
  String get deviceUntrustedTitle;

  /// No description provided for @deviceUntrustedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark this device as untrusted — its introductions and folder proposals require explicit approval (engine untrusted).'**
  String get deviceUntrustedSubtitle;

  /// No description provided for @deviceFormSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get deviceFormSaveChanges;

  /// No description provided for @deviceSavingOperation.
  ///
  /// In en, this message translates to:
  /// **'Saving device'**
  String get deviceSavingOperation;

  /// No description provided for @deviceAddingOperation.
  ///
  /// In en, this message translates to:
  /// **'Adding device'**
  String get deviceAddingOperation;

  /// No description provided for @detailResumingFolderOperation.
  ///
  /// In en, this message translates to:
  /// **'Resuming folder'**
  String get detailResumingFolderOperation;

  /// No description provided for @detailPausingFolderOperation.
  ///
  /// In en, this message translates to:
  /// **'Pausing folder'**
  String get detailPausingFolderOperation;

  /// No description provided for @detailRemoveFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove folder \"{name}\"?'**
  String detailRemoveFolderTitle(String name);

  /// No description provided for @detailRemoveFolderMessage.
  ///
  /// In en, this message translates to:
  /// **'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in \"{path}\" are NOT deleted.'**
  String detailRemoveFolderMessage(String path);

  /// No description provided for @detailRemoveFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get detailRemoveFolderAction;

  /// No description provided for @detailRemovingFolderOperation.
  ///
  /// In en, this message translates to:
  /// **'Removing folder'**
  String get detailRemovingFolderOperation;

  /// No description provided for @detailFolderRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Folder removed'**
  String get detailFolderRemovedTitle;

  /// No description provided for @detailFolderRemovedMessage.
  ///
  /// In en, this message translates to:
  /// **'This folder is no longer part of the configuration.'**
  String get detailFolderRemovedMessage;

  /// No description provided for @detailResumeFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resume folder'**
  String get detailResumeFolderTooltip;

  /// No description provided for @detailPauseFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause folder'**
  String get detailPauseFolderTooltip;

  /// No description provided for @detailEditFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get detailEditFolderTooltip;

  /// No description provided for @detailEngineInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Engine not active'**
  String get detailEngineInactiveTitle;

  /// No description provided for @detailEngineInactiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Start the engine on the Status tab to browse this folder, inspect conflicts, and run sync operations.'**
  String get detailEngineInactiveMessage;

  /// No description provided for @detailFilesReportedLabel.
  ///
  /// In en, this message translates to:
  /// **'Files reported by the engine for this directory:'**
  String get detailFilesReportedLabel;

  /// No description provided for @detailTypeSendOnly.
  ///
  /// In en, this message translates to:
  /// **'send only'**
  String get detailTypeSendOnly;

  /// No description provided for @detailTypeReceiveOnly.
  ///
  /// In en, this message translates to:
  /// **'receive only'**
  String get detailTypeReceiveOnly;

  /// No description provided for @detailTypeSendReceive.
  ///
  /// In en, this message translates to:
  /// **'send & receive'**
  String get detailTypeSendReceive;

  /// No description provided for @detailPausedTag.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get detailPausedTag;

  /// No description provided for @detailNotSharedTag.
  ///
  /// In en, this message translates to:
  /// **'not shared'**
  String get detailNotSharedTag;

  /// No description provided for @detailSharedWithCount.
  ///
  /// In en, this message translates to:
  /// **'shared with {count} device(s)'**
  String detailSharedWithCount(int count);

  /// No description provided for @detailSyncStateLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync state: {state}'**
  String detailSyncStateLabel(String state);

  /// No description provided for @detailStateNotRead.
  ///
  /// In en, this message translates to:
  /// **'not read yet'**
  String get detailStateNotRead;

  /// No description provided for @detailPausedChip.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get detailPausedChip;

  /// No description provided for @detailFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{inSync} / {total} files'**
  String detailFilesCount(String inSync, String total);

  /// No description provided for @detailWaitingForRead.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the next dashboard read…'**
  String get detailWaitingForRead;

  /// No description provided for @detailSyncProgressSemantics.
  ///
  /// In en, this message translates to:
  /// **'Folder sync progress {percent} percent'**
  String detailSyncProgressSemantics(int percent);

  /// No description provided for @detailProgressInSync.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} in sync with the global set'**
  String detailProgressInSync(String done, String total);

  /// No description provided for @detailProgressRemaining.
  ///
  /// In en, this message translates to:
  /// **' · {bytes} remaining'**
  String detailProgressRemaining(String bytes);

  /// No description provided for @detailPullErrors.
  ///
  /// In en, this message translates to:
  /// **'{count} file(s) failed to pull — see Folder errors.'**
  String detailPullErrors(int count);

  /// No description provided for @detailReceiveOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'This receive-only folder has {count} locally changed file(s) ({bytes}). Revert discards them.'**
  String detailReceiveOnlyNote(int count, String bytes);

  /// No description provided for @detailSendOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Send-only: this device never applies remote changes. Use Override to publish local changes to peers.'**
  String get detailSendOnlyNote;

  /// No description provided for @detailRescanAction.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get detailRescanAction;

  /// No description provided for @detailIgnorePatternsButton.
  ///
  /// In en, this message translates to:
  /// **'Ignore patterns'**
  String get detailIgnorePatternsButton;

  /// No description provided for @detailFolderErrorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Folder errors'**
  String get detailFolderErrorsTitle;

  /// No description provided for @detailOverrideAction.
  ///
  /// In en, this message translates to:
  /// **'Override'**
  String get detailOverrideAction;

  /// No description provided for @detailOverrideDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Override this folder?'**
  String get detailOverrideDialogTitle;

  /// No description provided for @detailOverrideDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This folder is send-only. Override publishes THIS device\'\'s current local state as the global state: peers will adopt these files and versions, and remote changes that were never overridden are superseded. The engine performs the override after you confirm.'**
  String get detailOverrideDialogMessage;

  /// No description provided for @detailRevertAction.
  ///
  /// In en, this message translates to:
  /// **'Revert'**
  String get detailRevertAction;

  /// No description provided for @detailRevertDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Revert this folder?'**
  String get detailRevertDialogTitle;

  /// No description provided for @detailRevertDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This receive-only folder has {count} locally changed file(s). Revert discards the local changes and restores the global state — locally edited content that was never synced elsewhere is lost. The engine performs the revert after you confirm.'**
  String detailRevertDialogMessage(int count);

  /// No description provided for @detailRescanAccepted.
  ///
  /// In en, this message translates to:
  /// **'Rescan accepted by the engine — the index updates as the scan completes.'**
  String get detailRescanAccepted;

  /// No description provided for @detailOverrideRequested.
  ///
  /// In en, this message translates to:
  /// **'Override requested — the engine is publishing the local state; dashboard counters update as it completes.'**
  String get detailOverrideRequested;

  /// No description provided for @detailRevertCompleted.
  ///
  /// In en, this message translates to:
  /// **'Revert completed — the folder reports no local changes anymore.'**
  String get detailRevertCompleted;

  /// No description provided for @detailNoFileErrors.
  ///
  /// In en, this message translates to:
  /// **'The engine reports no per-file errors for this folder. (Errors also clear when the affected file syncs successfully.)'**
  String get detailNoFileErrors;

  /// No description provided for @detailReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Read failed.'**
  String get detailReadFailed;

  /// No description provided for @detailBreadcrumbRoot.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get detailBreadcrumbRoot;

  /// No description provided for @detailConflictsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} conflict copy in this directory} other{{count} conflict copies in this directory}}'**
  String detailConflictsBanner(int count);

  /// No description provided for @detailConflictsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Conflict copies appear when the same file changed on two devices. Both versions are kept — merge manually, then remove the copies.'**
  String get detailConflictsSubtitle;

  /// No description provided for @detailOnlyConflictsChip.
  ///
  /// In en, this message translates to:
  /// **'Only conflicts'**
  String get detailOnlyConflictsChip;

  /// No description provided for @detailOpeningRoot.
  ///
  /// In en, this message translates to:
  /// **'Opening the folder root…'**
  String get detailOpeningRoot;

  /// No description provided for @detailListingErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'The listing could not be read.'**
  String get detailListingErrorFallback;

  /// No description provided for @detailRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get detailRetryAction;

  /// No description provided for @detailNoConflictsInListing.
  ///
  /// In en, this message translates to:
  /// **'No conflict copies in the current listing.'**
  String get detailNoConflictsInListing;

  /// No description provided for @detailEngineNoEntries.
  ///
  /// In en, this message translates to:
  /// **'The engine reports no entries for this directory yet. The global index can take a few seconds to catch up with recent changes — or the directory is genuinely empty.'**
  String get detailEngineNoEntries;

  /// No description provided for @detailRefreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get detailRefreshAction;

  /// No description provided for @detailEntryFolderSemantics.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get detailEntryFolderSemantics;

  /// No description provided for @detailEntryFileSemantics.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get detailEntryFileSemantics;

  /// No description provided for @detailSymlinkTag.
  ///
  /// In en, this message translates to:
  /// **'symlink (not synced)'**
  String get detailSymlinkTag;

  /// No description provided for @detailSymlinkOperation.
  ///
  /// In en, this message translates to:
  /// **'Symlink entry'**
  String get detailSymlinkOperation;

  /// No description provided for @detailSymlinkMessage.
  ///
  /// In en, this message translates to:
  /// **'Symlinks are not synchronized by Syncthing — only the link itself would (optionally) be recorded. There is no file content to inspect.'**
  String get detailSymlinkMessage;

  /// No description provided for @detailModifiedAt.
  ///
  /// In en, this message translates to:
  /// **'modified {time}'**
  String detailModifiedAt(String time);

  /// No description provided for @detailConflictCopyNote.
  ///
  /// In en, this message translates to:
  /// **'This is a conflict copy: the same file changed on two devices before they could sync. Keep the version you need and remove the other — both are normal files in the folder.'**
  String get detailConflictCopyNote;

  /// No description provided for @detailGlobalVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Global version'**
  String get detailGlobalVersionLabel;

  /// No description provided for @detailLocalVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Local version'**
  String get detailLocalVersionLabel;

  /// No description provided for @detailSyncStateRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync state'**
  String get detailSyncStateRowLabel;

  /// No description provided for @detailSyncStateInSync.
  ///
  /// In en, this message translates to:
  /// **'Local matches the global version'**
  String get detailSyncStateInSync;

  /// No description provided for @detailSyncStateDiffers.
  ///
  /// In en, this message translates to:
  /// **'Local differs from the global version'**
  String get detailSyncStateDiffers;

  /// No description provided for @detailSyncStateNotGlobal.
  ///
  /// In en, this message translates to:
  /// **'Not part of the global set (or deleted)'**
  String get detailSyncStateNotGlobal;

  /// No description provided for @detailAvailableFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Available from'**
  String get detailAvailableFromLabel;

  /// No description provided for @detailNoAvailability.
  ///
  /// In en, this message translates to:
  /// **'no other device can currently serve this file'**
  String get detailNoAvailability;

  /// No description provided for @detailVersionDeleted.
  ///
  /// In en, this message translates to:
  /// **'deleted'**
  String get detailVersionDeleted;

  /// No description provided for @detailVersionIgnored.
  ///
  /// In en, this message translates to:
  /// **'ignored'**
  String get detailVersionIgnored;

  /// No description provided for @detailVersionInvalid.
  ///
  /// In en, this message translates to:
  /// **'invalid'**
  String get detailVersionInvalid;

  /// No description provided for @detailVersionInfo.
  ///
  /// In en, this message translates to:
  /// **'{size}, modified {time}'**
  String detailVersionInfo(String size, String time);

  /// No description provided for @detailVersionModifiedBy.
  ///
  /// In en, this message translates to:
  /// **' by {by}'**
  String detailVersionModifiedBy(String by);

  /// No description provided for @detailUnknownTime.
  ///
  /// In en, this message translates to:
  /// **'unknown time'**
  String get detailUnknownTime;

  /// No description provided for @fvisReadError.
  ///
  /// In en, this message translates to:
  /// **'READ ERROR'**
  String get fvisReadError;

  /// No description provided for @fvisPaused.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get fvisPaused;

  /// No description provided for @fvisNoData.
  ///
  /// In en, this message translates to:
  /// **'NO DATA'**
  String get fvisNoData;

  /// No description provided for @fvisInvalid.
  ///
  /// In en, this message translates to:
  /// **'INVALID'**
  String get fvisInvalid;

  /// No description provided for @fvisError.
  ///
  /// In en, this message translates to:
  /// **'ERROR'**
  String get fvisError;

  /// No description provided for @fvisUpToDate.
  ///
  /// In en, this message translates to:
  /// **'UP TO DATE'**
  String get fvisUpToDate;

  /// No description provided for @fvisSyncing.
  ///
  /// In en, this message translates to:
  /// **'SYNCING'**
  String get fvisSyncing;

  /// No description provided for @fvisScanning.
  ///
  /// In en, this message translates to:
  /// **'SCANNING'**
  String get fvisScanning;

  /// No description provided for @folderStartEngineHint.
  ///
  /// In en, this message translates to:
  /// **'Start the engine (Status tab) and wait for the REST connection before managing folders.'**
  String get folderStartEngineHint;

  /// No description provided for @folderOpGrantStorageAccess.
  ///
  /// In en, this message translates to:
  /// **'Granting storage access'**
  String get folderOpGrantStorageAccess;

  /// No description provided for @folderAllFilesAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Enable \"All files access\" for Syncthing Flow in the system page, then come back and pick the folder again.'**
  String get folderAllFilesAccessHint;

  /// No description provided for @folderStorageDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage access needed'**
  String get folderStorageDialogTitle;

  /// No description provided for @folderStorageDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'The sync engine needs read/write access to the folder you pick. Android requires \"All files access\" for Syncthing Flow. Grant it now?'**
  String get folderStorageDialogMessage;

  /// No description provided for @folderOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get folderOpenSettings;

  /// No description provided for @folderRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove folder \"{label}\"?'**
  String folderRemoveConfirmTitle(String label);

  /// No description provided for @folderRemoveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The folder is removed from Syncthing on THIS device only: this device stops sharing and syncing it, and other devices keep their copies. The files currently in \"{path}\" are NOT deleted.'**
  String folderRemoveConfirmMessage(String path);

  /// No description provided for @folderConfirmRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get folderConfirmRemove;

  /// No description provided for @folderOpRemove.
  ///
  /// In en, this message translates to:
  /// **'Removing folder'**
  String get folderOpRemove;

  /// No description provided for @folderOpUpdate.
  ///
  /// In en, this message translates to:
  /// **'Updating folder'**
  String get folderOpUpdate;

  /// No description provided for @folderIgnoreOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Ignore folder offer?'**
  String get folderIgnoreOfferTitle;

  /// No description provided for @folderIgnoreOfferMessage.
  ///
  /// In en, this message translates to:
  /// **'Ignores the \"{label}\" folder shared by this device. The offering device is notified and will not re-offer it; you can still accept a new offer later.'**
  String folderIgnoreOfferMessage(String label);

  /// No description provided for @folderIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get folderIgnore;

  /// No description provided for @folderOpIgnoreOffer.
  ///
  /// In en, this message translates to:
  /// **'Ignoring offer'**
  String get folderOpIgnoreOffer;

  /// No description provided for @folderTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get folderTitle;

  /// No description provided for @folderAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get folderAddButton;

  /// No description provided for @folderLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot read folders'**
  String get folderLoadErrorTitle;

  /// No description provided for @folderEmptyHintManage.
  ///
  /// In en, this message translates to:
  /// **'Add a folder to start syncing. You will pick its location with the system picker.'**
  String get folderEmptyHintManage;

  /// No description provided for @folderEmptyHintStartEngine.
  ///
  /// In en, this message translates to:
  /// **'The engine is not managing folders yet — start it first.'**
  String get folderEmptyHintStartEngine;

  /// No description provided for @folderOffersHeader.
  ///
  /// In en, this message translates to:
  /// **'Incoming folder offers'**
  String get folderOffersHeader;

  /// No description provided for @folderSyncingHeader.
  ///
  /// In en, this message translates to:
  /// **'Syncing folders'**
  String get folderSyncingHeader;

  /// No description provided for @folderNoneConfigured.
  ///
  /// In en, this message translates to:
  /// **'No folders configured yet.'**
  String get folderNoneConfigured;

  /// No description provided for @folderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No folders yet'**
  String get folderEmptyTitle;

  /// No description provided for @folderOfferCardTitle.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" (id: {id})'**
  String folderOfferCardTitle(String id, String title);

  /// No description provided for @folderOfferedBy.
  ///
  /// In en, this message translates to:
  /// **'Offered by {device}…'**
  String folderOfferedBy(String device);

  /// No description provided for @folderAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get folderAccept;

  /// No description provided for @folderTypeSendOnly.
  ///
  /// In en, this message translates to:
  /// **'send only'**
  String get folderTypeSendOnly;

  /// No description provided for @folderTypeReceiveOnly.
  ///
  /// In en, this message translates to:
  /// **'receive only'**
  String get folderTypeReceiveOnly;

  /// No description provided for @folderTypeSendReceive.
  ///
  /// In en, this message translates to:
  /// **'send & receive'**
  String get folderTypeSendReceive;

  /// No description provided for @folderPullErrorsBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} errors'**
  String folderPullErrorsBadge(int count);

  /// No description provided for @folderBytesOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String folderBytesOf(String done, String total);

  /// No description provided for @folderFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} {count, plural, one{file} other{files}}'**
  String folderFilesCount(int count, String done, String total);

  /// No description provided for @folderPausedLabel.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get folderPausedLabel;

  /// No description provided for @folderNotShared.
  ///
  /// In en, this message translates to:
  /// **'not shared'**
  String get folderNotShared;

  /// No description provided for @folderSharedWith.
  ///
  /// In en, this message translates to:
  /// **'shared with {devices}'**
  String folderSharedWith(String devices);

  /// No description provided for @folderTooltipEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get folderTooltipEdit;

  /// No description provided for @folderTooltipResume.
  ///
  /// In en, this message translates to:
  /// **'Resume folder'**
  String get folderTooltipResume;

  /// No description provided for @folderTooltipPause.
  ///
  /// In en, this message translates to:
  /// **'Pause folder'**
  String get folderTooltipPause;

  /// No description provided for @folderTooltipRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get folderTooltipRemove;

  /// No description provided for @folderFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get folderFormEditTitle;

  /// No description provided for @folderFormAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get folderFormAddTitle;

  /// No description provided for @folderAcceptOfferNote.
  ///
  /// In en, this message translates to:
  /// **'Accepting the folder offer \"{name}\" from {device}… — the folder ID is fixed by the offer.'**
  String folderAcceptOfferNote(String device, String name);

  /// No description provided for @folderFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get folderFieldLabel;

  /// No description provided for @folderFieldLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Photos'**
  String get folderFieldLabelHint;

  /// No description provided for @folderFieldId.
  ///
  /// In en, this message translates to:
  /// **'Folder ID'**
  String get folderFieldId;

  /// No description provided for @folderFieldIdHelperFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed for existing folders'**
  String get folderFieldIdHelperFixed;

  /// No description provided for @folderFieldIdHelperUnique.
  ///
  /// In en, this message translates to:
  /// **'Unique, lowercase letters/digits/dashes'**
  String get folderFieldIdHelperUnique;

  /// No description provided for @folderIdRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate a new random folder ID'**
  String get folderIdRegenerate;

  /// No description provided for @folderFieldLocationFixed.
  ///
  /// In en, this message translates to:
  /// **'Location (fixed)'**
  String get folderFieldLocationFixed;

  /// No description provided for @folderFieldLocationFixedHelper.
  ///
  /// In en, this message translates to:
  /// **'The path of an existing folder cannot be changed here.'**
  String get folderFieldLocationFixedHelper;

  /// No description provided for @folderFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location on this device'**
  String get folderFieldLocation;

  /// No description provided for @folderFieldLocationHelper.
  ///
  /// In en, this message translates to:
  /// **'Pick a directory via the button or type an absolute path.'**
  String get folderFieldLocationHelper;

  /// No description provided for @folderAppStorageHelper.
  ///
  /// In en, this message translates to:
  /// **'App storage (no permissions needed): {dir}'**
  String folderAppStorageHelper(String dir);

  /// No description provided for @folderPickButton.
  ///
  /// In en, this message translates to:
  /// **'Choose location…'**
  String get folderPickButton;

  /// No description provided for @folderUseAppStorageButton.
  ///
  /// In en, this message translates to:
  /// **'Use app storage'**
  String get folderUseAppStorageButton;

  /// No description provided for @folderSegmentSendReceive.
  ///
  /// In en, this message translates to:
  /// **'Send & receive'**
  String get folderSegmentSendReceive;

  /// No description provided for @folderSegmentSendOnly.
  ///
  /// In en, this message translates to:
  /// **'Send only'**
  String get folderSegmentSendOnly;

  /// No description provided for @folderSegmentReceiveOnly.
  ///
  /// In en, this message translates to:
  /// **'Receive only'**
  String get folderSegmentReceiveOnly;

  /// No description provided for @folderWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch for changes'**
  String get folderWatchTitle;

  /// No description provided for @folderWatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Near-realtime syncing via filesystem watching'**
  String get folderWatchSubtitle;

  /// No description provided for @folderShareHeader.
  ///
  /// In en, this message translates to:
  /// **'Share with devices'**
  String get folderShareHeader;

  /// No description provided for @folderNoDevicesHint.
  ///
  /// In en, this message translates to:
  /// **'No other devices configured yet. Add one on the Devices tab to sync this folder with it.'**
  String get folderNoDevicesHint;

  /// No description provided for @folderFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get folderFormSave;

  /// No description provided for @folderFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create folder'**
  String get folderFormCreate;

  /// No description provided for @folderErrorIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Folder ID is required.'**
  String get folderErrorIdRequired;

  /// No description provided for @folderErrorPickLocation.
  ///
  /// In en, this message translates to:
  /// **'Pick a location for the folder.'**
  String get folderErrorPickLocation;

  /// No description provided for @folderErrorIdInUse.
  ///
  /// In en, this message translates to:
  /// **'Folder ID \"{id}\" is already in use.'**
  String folderErrorIdInUse(String id);

  /// No description provided for @folderOpSaveFolder.
  ///
  /// In en, this message translates to:
  /// **'Saving folder'**
  String get folderOpSaveFolder;

  /// No description provided for @folderOpCreateFolder.
  ///
  /// In en, this message translates to:
  /// **'Creating folder'**
  String get folderOpCreateFolder;

  /// No description provided for @ignoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Ignore patterns'**
  String get ignoreTitle;

  /// No description provided for @ignoreSaveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save patterns'**
  String get ignoreSaveTooltip;

  /// No description provided for @ignoreIntro.
  ///
  /// In en, this message translates to:
  /// **'One pattern per line, saved to the folder\'\'s .stignore. Patterns are shared between devices. Examples:'**
  String get ignoreIntro;

  /// No description provided for @ignoreAppendTooltip.
  ///
  /// In en, this message translates to:
  /// **'Append {pattern} to the patterns'**
  String ignoreAppendTooltip(String pattern);

  /// No description provided for @ignoreReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Read failed.'**
  String get ignoreReadFailed;

  /// No description provided for @ignoreRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get ignoreRetry;

  /// No description provided for @ignoreEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No .stignore exists yet — enter patterns to create one'**
  String get ignoreEmptyHint;

  /// No description provided for @ignorePatternsLabel.
  ///
  /// In en, this message translates to:
  /// **'Patterns (one per line)'**
  String get ignorePatternsLabel;

  /// No description provided for @ignoreSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ignoreSave;

  /// No description provided for @ignoreExpandedToggle.
  ///
  /// In en, this message translates to:
  /// **'Engine-expanded ({count} patterns)'**
  String ignoreExpandedToggle(int count);

  /// No description provided for @ignoreEngineError.
  ///
  /// In en, this message translates to:
  /// **'Engine pattern error: {error}'**
  String ignoreEngineError(String error);

  /// No description provided for @ignoreExpandedExplainer.
  ///
  /// In en, this message translates to:
  /// **'What the engine expands your patterns to (read-only, from the engine):'**
  String get ignoreExpandedExplainer;

  /// No description provided for @ignoreOperationSave.
  ///
  /// In en, this message translates to:
  /// **'Saving ignore patterns'**
  String get ignoreOperationSave;

  /// No description provided for @ignoreSavedWithEngineError.
  ///
  /// In en, this message translates to:
  /// **'Saved — the engine reports a pattern problem: {error}'**
  String ignoreSavedWithEngineError(String error);

  /// No description provided for @ignoreSaved.
  ///
  /// In en, this message translates to:
  /// **'Ignore patterns saved. New patterns apply on the next scan (use Rescan to apply immediately).'**
  String get ignoreSaved;

  /// No description provided for @qrScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan device QR'**
  String get qrScreenTitle;

  /// No description provided for @qrToggleTorchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle torch'**
  String get qrToggleTorchTooltip;

  /// No description provided for @qrScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the other device\'\'s QR code (Status tab → device card, or the Web GUI).'**
  String get qrScanHint;

  /// No description provided for @qrPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access was denied. The scanner needs the camera to read QR codes — nothing is recorded or uploaded. You can grant access below, or type the device ID manually instead.'**
  String get qrPermissionDenied;

  /// No description provided for @qrScannerFailed.
  ///
  /// In en, this message translates to:
  /// **'The scanner could not start: {error} ({detail}).'**
  String qrScannerFailed(String error, String detail);

  /// No description provided for @qrNoFurtherDetail.
  ///
  /// In en, this message translates to:
  /// **'no further detail'**
  String get qrNoFurtherDetail;

  /// No description provided for @qrTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get qrTryAgain;

  /// No description provided for @qrClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get qrClose;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSyncthingSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Syncthing settings'**
  String get settingsSyncthingSectionTitle;

  /// No description provided for @settingsSyncthingSectionBody.
  ///
  /// In en, this message translates to:
  /// **'Device name, discovery, relays, NAT traversal and transfer limits — configured natively, saved straight to the engine. A raw JSON editor covers every option Syncthing has.'**
  String get settingsSyncthingSectionBody;

  /// No description provided for @settingsOpenSyncthingSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Syncthing settings'**
  String get settingsOpenSyncthingSettings;

  /// No description provided for @settingsHelpSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & technical'**
  String get settingsHelpSectionTitle;

  /// No description provided for @settingsTroubleshootButton.
  ///
  /// In en, this message translates to:
  /// **'Troubleshoot'**
  String get settingsTroubleshootButton;

  /// No description provided for @settingsDiagnosticsButton.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnosticsButton;

  /// No description provided for @settingsBuildIdentityTitle.
  ///
  /// In en, this message translates to:
  /// **'Build identity'**
  String get settingsBuildIdentityTitle;

  /// No description provided for @settingsUiBuildLabel.
  ///
  /// In en, this message translates to:
  /// **'UI build'**
  String get settingsUiBuildLabel;

  /// No description provided for @settingsApkBuildLabel.
  ///
  /// In en, this message translates to:
  /// **'APK build'**
  String get settingsApkBuildLabel;

  /// No description provided for @settingsApkBuildValue.
  ///
  /// In en, this message translates to:
  /// **'v{version} (build {build})'**
  String settingsApkBuildValue(String version, int build);

  /// No description provided for @settingsApkBuildMismatch.
  ///
  /// In en, this message translates to:
  /// **'  — MISMATCH: stale APK'**
  String get settingsApkBuildMismatch;

  /// No description provided for @settingsEngineSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get settingsEngineSectionTitle;

  /// No description provided for @settingsVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersionLabel;

  /// No description provided for @settingsReading.
  ///
  /// In en, this message translates to:
  /// **'reading…'**
  String get settingsReading;

  /// No description provided for @settingsStartEngineToRead.
  ///
  /// In en, this message translates to:
  /// **'start the engine to read'**
  String get settingsStartEngineToRead;

  /// No description provided for @settingsEngineVersionValue.
  ///
  /// In en, this message translates to:
  /// **'{version} \"{codename}\"'**
  String settingsEngineVersionValue(String version, String codename);

  /// No description provided for @settingsPinnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get settingsPinnedLabel;

  /// No description provided for @settingsAbiLabel.
  ///
  /// In en, this message translates to:
  /// **'ABI'**
  String get settingsAbiLabel;

  /// No description provided for @settingsBinaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Binary'**
  String get settingsBinaryLabel;

  /// No description provided for @settingsDataDirLabel.
  ///
  /// In en, this message translates to:
  /// **'Data dir'**
  String get settingsDataDirLabel;

  /// No description provided for @settingsThisDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get settingsThisDeviceTitle;

  /// No description provided for @settingsDeviceIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get settingsDeviceIdLabel;

  /// No description provided for @settingsSyncOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync overview'**
  String get settingsSyncOverviewTitle;

  /// No description provided for @settingsStartEngineToReadConfig.
  ///
  /// In en, this message translates to:
  /// **'Start the engine to read the live configuration.'**
  String get settingsStartEngineToReadConfig;

  /// No description provided for @settingsFoldersLabel.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get settingsFoldersLabel;

  /// No description provided for @settingsRemoteDevicesLabel.
  ///
  /// In en, this message translates to:
  /// **'Remote devices'**
  String get settingsRemoteDevicesLabel;

  /// No description provided for @settingsSyncReadErrors.
  ///
  /// In en, this message translates to:
  /// **'Some live reads failed — see the dashboard for details.'**
  String get settingsSyncReadErrors;

  /// No description provided for @settingsBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get settingsBackgroundTitle;

  /// No description provided for @settingsBackgroundExplainer.
  ///
  /// In en, this message translates to:
  /// **'While the engine runs, a persistent foreground service keeps it alive and its notification truthful. The engine restarts itself if it stops responding (bounded retries), and resumes after a reboot or app update when it was running before. If the system still stops it, exempting the app from battery optimizations (next row) tells Android to leave the synchronization alone.'**
  String get settingsBackgroundExplainer;

  /// No description provided for @settingsWebGuiTitle.
  ///
  /// In en, this message translates to:
  /// **'Web GUI'**
  String get settingsWebGuiTitle;

  /// No description provided for @settingsWebGuiStateError.
  ///
  /// In en, this message translates to:
  /// **'Web GUI unavailable: {error}'**
  String settingsWebGuiStateError(String error);

  /// No description provided for @settingsWebGuiExplainer.
  ///
  /// In en, this message translates to:
  /// **'The engine ships its own web interface on this device. This opens it in your EXTERNAL browser — the app itself stays native, and your API key is never placed in the link. The browser will show the engine\'\'s self-signed-certificate warning (expected).'**
  String get settingsWebGuiExplainer;

  /// No description provided for @settingsAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get settingsAddressLabel;

  /// No description provided for @settingsOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get settingsOpenInBrowser;

  /// No description provided for @settingsStartEngineFirst.
  ///
  /// In en, this message translates to:
  /// **'Start the engine first'**
  String get settingsStartEngineFirst;

  /// No description provided for @settingsBackupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get settingsBackupRestoreTitle;

  /// No description provided for @settingsBackupExplainer.
  ///
  /// In en, this message translates to:
  /// **'A backup contains the engine configuration AND this device\'\'s identity (config.xml, certificates, private key). Restoring one replaces the whole configuration — always confirmed first, with a safety copy of the current files kept before anything is overwritten.'**
  String get settingsBackupExplainer;

  /// No description provided for @settingsWorking.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get settingsWorking;

  /// No description provided for @settingsExportButton.
  ///
  /// In en, this message translates to:
  /// **'Export configuration'**
  String get settingsExportButton;

  /// No description provided for @settingsImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import a backup'**
  String get settingsImportButton;

  /// No description provided for @settingsNothingToExport.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet: the engine configuration is created on first start.'**
  String get settingsNothingToExport;

  /// No description provided for @settingsNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsTitle;

  /// No description provided for @settingsPermissionStateError.
  ///
  /// In en, this message translates to:
  /// **'Permission state unavailable: {error}'**
  String settingsPermissionStateError(String error);

  /// No description provided for @settingsPermissionGrantedPre33.
  ///
  /// In en, this message translates to:
  /// **'Granted (Android {sdkInt} — no runtime permission needed)'**
  String settingsPermissionGrantedPre33(int sdkInt);

  /// No description provided for @settingsPermissionGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted'**
  String get settingsPermissionGranted;

  /// No description provided for @settingsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied — background notifications are hidden; the engine still runs'**
  String get settingsPermissionDenied;

  /// No description provided for @settingsPermissionAskFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not ask: {error}'**
  String settingsPermissionAskFailed(String error);

  /// No description provided for @settingsPermissionNotAsked.
  ///
  /// In en, this message translates to:
  /// **'Not asked yet'**
  String get settingsPermissionNotAsked;

  /// No description provided for @settingsAsking.
  ///
  /// In en, this message translates to:
  /// **'Asking…'**
  String get settingsAsking;

  /// No description provided for @settingsAskForPermission.
  ///
  /// In en, this message translates to:
  /// **'Ask for permission'**
  String get settingsAskForPermission;

  /// No description provided for @settingsStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorageTitle;

  /// No description provided for @settingsStorageStateError.
  ///
  /// In en, this message translates to:
  /// **'Storage state unavailable: {error}'**
  String settingsStorageStateError(String error);

  /// No description provided for @settingsStorageGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted — the engine can sync shared folders anywhere'**
  String get settingsStorageGranted;

  /// No description provided for @settingsStorageNotGranted.
  ///
  /// In en, this message translates to:
  /// **'Not granted — pick folders in app storage, or grant access'**
  String get settingsStorageNotGranted;

  /// No description provided for @settingsAppStorageLabel.
  ///
  /// In en, this message translates to:
  /// **'App storage'**
  String get settingsAppStorageLabel;

  /// No description provided for @settingsGrantStorage.
  ///
  /// In en, this message translates to:
  /// **'Grant storage access'**
  String get settingsGrantStorage;

  /// No description provided for @settingsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get settingsRetry;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutTagline.
  ///
  /// In en, this message translates to:
  /// **'An independent Syncthing client for Android'**
  String get settingsAboutTagline;

  /// No description provided for @settingsAboutEngineVersion.
  ///
  /// In en, this message translates to:
  /// **'Engine: Syncthing {version}'**
  String settingsAboutEngineVersion(String version);

  /// No description provided for @settingsChangelogButton.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get settingsChangelogButton;

  /// No description provided for @settingsGitHubButton.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get settingsGitHubButton;

  /// No description provided for @settingsMackeosButton.
  ///
  /// In en, this message translates to:
  /// **'mackeos.com'**
  String get settingsMackeosButton;

  /// No description provided for @settingsLicenseAppVersion.
  ///
  /// In en, this message translates to:
  /// **'{version} (build {build})'**
  String settingsLicenseAppVersion(String version, String build);

  /// No description provided for @settingsLicensesButton.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get settingsLicensesButton;

  /// No description provided for @settingsAboutLegal.
  ///
  /// In en, this message translates to:
  /// **'© 2026 mackeos — Syncthing Flow is an independent client for the Syncthing engine. It is not affiliated with or endorsed by the Syncthing project. The embedded engine is unmodified Syncthing v{engine}, licensed under MPL-2.0.'**
  String settingsAboutLegal(String engine);

  /// No description provided for @settingsOperationBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization'**
  String get settingsOperationBattery;

  /// No description provided for @settingsBatteryStateError.
  ///
  /// In en, this message translates to:
  /// **'Battery-optimization state unavailable: {error}'**
  String settingsBatteryStateError(String error);

  /// No description provided for @settingsBatteryExempted.
  ///
  /// In en, this message translates to:
  /// **'Exempted — Android will not aggressively stop synchronization'**
  String get settingsBatteryExempted;

  /// No description provided for @settingsBatteryOptimized.
  ///
  /// In en, this message translates to:
  /// **'Optimized — Android MAY stop the engine under battery pressure'**
  String get settingsBatteryOptimized;

  /// No description provided for @settingsOpenBatterySettings.
  ///
  /// In en, this message translates to:
  /// **'Open battery settings'**
  String get settingsOpenBatterySettings;

  /// No description provided for @settingsRequestExemption.
  ///
  /// In en, this message translates to:
  /// **'Request exemption'**
  String get settingsRequestExemption;

  /// No description provided for @settingsWebGuiConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Open the Web GUI in your browser?'**
  String get settingsWebGuiConfirmTitle;

  /// No description provided for @settingsWebGuiConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Opens {url} in your device browser (the engine\'\'s own web interface — not part of this app).\n\nThe browser will warn about an untrusted certificate: the engine uses a self-signed HTTPS certificate that this app pins. This is expected for a local address; accept it in the browser to continue. The API key is never placed in the link.'**
  String settingsWebGuiConfirmMessage(String url);

  /// No description provided for @settingsWebGuiConfirmOpen.
  ///
  /// In en, this message translates to:
  /// **'Open browser'**
  String get settingsWebGuiConfirmOpen;

  /// No description provided for @settingsOperationOpenWebGui.
  ///
  /// In en, this message translates to:
  /// **'Opening the Web GUI'**
  String get settingsOperationOpenWebGui;

  /// No description provided for @settingsWebGuiNotOpened.
  ///
  /// In en, this message translates to:
  /// **'The browser did not open.'**
  String get settingsWebGuiNotOpened;

  /// No description provided for @settingsExportConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Export the engine configuration?'**
  String get settingsExportConfirmTitle;

  /// No description provided for @settingsExportConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Writes the engine\'\'s configuration and identity (config.xml, certificates, private key) to a file you choose.\n\nThe file contains the engine\'\'s API key and private identity key — keep it private. Do not share it like you share a device ID.'**
  String get settingsExportConfirmMessage;

  /// No description provided for @settingsExportConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Choose location'**
  String get settingsExportConfirmAction;

  /// No description provided for @settingsBackupWritten.
  ///
  /// In en, this message translates to:
  /// **'Backup written: {count} entries, {size} KB.'**
  String settingsBackupWritten(int count, String size);

  /// No description provided for @settingsOperationExportConfig.
  ///
  /// In en, this message translates to:
  /// **'Exporting configuration'**
  String get settingsOperationExportConfig;

  /// No description provided for @settingsOperationImportConfig.
  ///
  /// In en, this message translates to:
  /// **'Importing configuration'**
  String get settingsOperationImportConfig;

  /// No description provided for @settingsImportNotABackup.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not a Syncthing Flow configuration backup (no config.xml inside).'**
  String get settingsImportNotABackup;

  /// No description provided for @settingsImportConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the engine configuration?'**
  String get settingsImportConfirmTitle;

  /// No description provided for @settingsImportConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This backup holds {deviceCount} device(s) and {folderCount} folder(s).\n\nImporting REPLACES the entire engine configuration AND this device\'\'s identity: the device ID changes, existing peers must re-approve this device, and folder paths must exist on this device. Your current configuration is kept as a safety copy first. This cannot be applied while the engine is running.{runningWarning}'**
  String settingsImportConfirmMessage(
    int deviceCount,
    int folderCount,
    String runningWarning,
  );

  /// No description provided for @settingsImportEngineRunningWarning.
  ///
  /// In en, this message translates to:
  /// **'\n\nThe engine is currently RUNNING — you will be asked to stop it first.'**
  String get settingsImportEngineRunningWarning;

  /// No description provided for @settingsImportConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Import and replace'**
  String get settingsImportConfirmAction;

  /// No description provided for @settingsStopToImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop the engine to import?'**
  String get settingsStopToImportTitle;

  /// No description provided for @settingsStopToImportMessage.
  ///
  /// In en, this message translates to:
  /// **'The configuration can only be replaced while the engine is stopped. Stop the engine now and import? (After the import the engine stays stopped until you start it again.)'**
  String get settingsStopToImportMessage;

  /// No description provided for @settingsStopToImportAction.
  ///
  /// In en, this message translates to:
  /// **'Stop engine and import'**
  String get settingsStopToImportAction;

  /// No description provided for @settingsImportTimeoutError.
  ///
  /// In en, this message translates to:
  /// **'The engine did not reach a stopped state in time; nothing was imported. Try again once the engine shows stopped.'**
  String get settingsImportTimeoutError;

  /// No description provided for @settingsImportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Configuration imported'**
  String get settingsImportedTitle;

  /// No description provided for @settingsImportedBody.
  ///
  /// In en, this message translates to:
  /// **'The engine configuration was replaced. The previous files are kept in a pre-import-backup folder inside the app\'\'s data directory.\n\nThe engine is stopped — start it from the Status tab. If it was synced with other devices, they need to re-approve this device\'\'s new ID (shown on the Status tab).'**
  String get settingsImportedBody;

  /// No description provided for @settingsUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Understood'**
  String get settingsUnderstood;

  /// No description provided for @settingsOperationOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Opening the link'**
  String get settingsOperationOpenLink;

  /// No description provided for @settingsOpenLinkError.
  ///
  /// In en, this message translates to:
  /// **'No app could open {uri}.'**
  String settingsOpenLinkError(String uri);

  /// No description provided for @settingsCopyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy {label}'**
  String settingsCopyTooltip(String label);

  /// No description provided for @settingsCopied.
  ///
  /// In en, this message translates to:
  /// **'{label} copied'**
  String settingsCopied(String label);

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeLabel;

  /// No description provided for @settingsThemeFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get settingsThemeFollowSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsColorsDark.
  ///
  /// In en, this message translates to:
  /// **'Colors (dark theme)'**
  String get settingsColorsDark;

  /// No description provided for @settingsColorsLight.
  ///
  /// In en, this message translates to:
  /// **'Colors (light theme)'**
  String get settingsColorsLight;

  /// No description provided for @settingsColorsHelperDark.
  ///
  /// In en, this message translates to:
  /// **'Used when the dark theme is active'**
  String get settingsColorsHelperDark;

  /// No description provided for @settingsColorsHelperLight.
  ///
  /// In en, this message translates to:
  /// **'Used when the light theme is active'**
  String get settingsColorsHelperLight;

  /// No description provided for @settingsLauncherLabel.
  ///
  /// In en, this message translates to:
  /// **'Launcher icon'**
  String get settingsLauncherLabel;

  /// No description provided for @settingsLauncherHelper.
  ///
  /// In en, this message translates to:
  /// **'Node Ring finish on your home screen; some launchers refresh after a short delay'**
  String get settingsLauncherHelper;

  /// No description provided for @settingsAppearanceNote.
  ///
  /// In en, this message translates to:
  /// **'Colors apply instantly; the launcher icon switch may take a moment to appear on some devices.'**
  String get settingsAppearanceNote;

  /// No description provided for @homeStartEngineToReadDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Start the engine to read this device ID.'**
  String get homeStartEngineToReadDeviceId;

  /// No description provided for @homeStartEngineToRescan.
  ///
  /// In en, this message translates to:
  /// **'Start the engine and wait for the folder list to rescan.'**
  String get homeStartEngineToRescan;

  /// No description provided for @homeRescanRequested.
  ///
  /// In en, this message translates to:
  /// **'Rescan requested for {count} folder(s).'**
  String homeRescanRequested(int count);

  /// No description provided for @homeTooltipMyDeviceId.
  ///
  /// In en, this message translates to:
  /// **'My device ID (QR)'**
  String get homeTooltipMyDeviceId;

  /// No description provided for @homeRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get homeRecentActivity;

  /// No description provided for @homeTooltipConnectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Connection details'**
  String get homeTooltipConnectionDetails;

  /// No description provided for @homeTooltipRescanAll.
  ///
  /// In en, this message translates to:
  /// **'Rescan all folders'**
  String get homeTooltipRescanAll;

  /// No description provided for @homeStartupFailed.
  ///
  /// In en, this message translates to:
  /// **'Startup failed'**
  String get homeStartupFailed;

  /// No description provided for @homeEngineStatusSemantics.
  ///
  /// In en, this message translates to:
  /// **'Engine status: {status}'**
  String homeEngineStatusSemantics(String status);

  /// No description provided for @homeSemanticsOpenConnections.
  ///
  /// In en, this message translates to:
  /// **'Open connection details'**
  String get homeSemanticsOpenConnections;

  /// No description provided for @homeDownloadLabel.
  ///
  /// In en, this message translates to:
  /// **'DOWNLOAD'**
  String get homeDownloadLabel;

  /// No description provided for @homeUploadLabel.
  ///
  /// In en, this message translates to:
  /// **'UPLOAD'**
  String get homeUploadLabel;

  /// No description provided for @homeRateSemantics.
  ///
  /// In en, this message translates to:
  /// **'{label} rate {rate}, total {total}'**
  String homeRateSemantics(String label, String rate, String total);

  /// No description provided for @homeUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get homeUnknown;

  /// No description provided for @homeTotalMissing.
  ///
  /// In en, this message translates to:
  /// **'total —'**
  String get homeTotalMissing;

  /// No description provided for @homeTotalBytes.
  ///
  /// In en, this message translates to:
  /// **'total {total}'**
  String homeTotalBytes(String total);

  /// No description provided for @homeUptimeLabel.
  ///
  /// In en, this message translates to:
  /// **'UPTIME'**
  String get homeUptimeLabel;

  /// No description provided for @homeSinceEngineStart.
  ///
  /// In en, this message translates to:
  /// **'since engine start'**
  String get homeSinceEngineStart;

  /// No description provided for @homeUptimeUnknownTooltip.
  ///
  /// In en, this message translates to:
  /// **'Uptime unknown — start the engine.'**
  String get homeUptimeUnknownTooltip;

  /// No description provided for @homeUptimeStartedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Engine started {startTime} · up {uptime}'**
  String homeUptimeStartedTooltip(String startTime, String uptime);

  /// No description provided for @homeUptimeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Engine uptime {value}'**
  String homeUptimeSemantics(String value);

  /// No description provided for @homeSemanticsStartEngine.
  ///
  /// In en, this message translates to:
  /// **'Start engine'**
  String get homeSemanticsStartEngine;

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get homeStart;

  /// No description provided for @homeSemanticsStopEngine.
  ///
  /// In en, this message translates to:
  /// **'Stop engine'**
  String get homeSemanticsStopEngine;

  /// No description provided for @homeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get homeStop;

  /// No description provided for @homeSemanticsRestartEngine.
  ///
  /// In en, this message translates to:
  /// **'Restart engine'**
  String get homeSemanticsRestartEngine;

  /// No description provided for @homeRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get homeRestart;

  /// No description provided for @homeStartEngineForActivity.
  ///
  /// In en, this message translates to:
  /// **'Start the engine to see live activity.'**
  String get homeStartEngineForActivity;

  /// No description provided for @homeWaitingForEvents.
  ///
  /// In en, this message translates to:
  /// **'Waiting for engine events…'**
  String get homeWaitingForEvents;

  /// No description provided for @homeDeviceIdTitle.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get homeDeviceIdTitle;

  /// No description provided for @homeQrHint.
  ///
  /// In en, this message translates to:
  /// **'Let the other device scan this (or share your ID).'**
  String get homeQrHint;

  /// No description provided for @homeDeviceIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied.'**
  String get homeDeviceIdCopied;

  /// No description provided for @homeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get homeCopy;

  /// No description provided for @homeShareMyDeviceId.
  ///
  /// In en, this message translates to:
  /// **'My Syncthing device ID: {id}'**
  String homeShareMyDeviceId(String id);

  /// No description provided for @homeOpSharingDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Sharing device ID'**
  String get homeOpSharingDeviceId;

  /// No description provided for @homeShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get homeShare;

  /// No description provided for @homeRunningVersion.
  ///
  /// In en, this message translates to:
  /// **'Running {version}'**
  String homeRunningVersion(String version);

  /// No description provided for @homeErrorOccurredOn.
  ///
  /// In en, this message translates to:
  /// **'Error occurred on {version}'**
  String homeErrorOccurredOn(String version);

  /// No description provided for @homeHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get homeHideDetails;

  /// No description provided for @homeViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get homeViewDetails;

  /// No description provided for @homeRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get homeRetry;

  /// No description provided for @homeOnboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Syncthing Flow'**
  String get homeOnboardingWelcome;

  /// No description provided for @homeOnboardingIntro.
  ///
  /// In en, this message translates to:
  /// **'This app runs the real Syncthing synchronization engine on your device. On first start it creates a unique engine identity (device ID) and a private configuration in this app\'\'s storage. Nothing is uploaded anywhere: synchronization only happens with devices you explicitly pair later.'**
  String get homeOnboardingIntro;

  /// No description provided for @homeOnboardingNotifications.
  ///
  /// In en, this message translates to:
  /// **'On Android 13+ the app will ask whether to allow notifications. The engine runs either way — the notification keeps the synchronization visible and protected in the background.'**
  String get homeOnboardingNotifications;

  /// No description provided for @homeOnboardingIdentityNote.
  ///
  /// In en, this message translates to:
  /// **'The identity is generated only when you press the button below — nothing is created until then.'**
  String get homeOnboardingIdentityNote;

  /// No description provided for @homeOnboardingCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating configuration…'**
  String get homeOnboardingCreating;

  /// No description provided for @homeOnboardingCreate.
  ///
  /// In en, this message translates to:
  /// **'Create engine configuration'**
  String get homeOnboardingCreate;

  /// No description provided for @homeStateWaitingRest.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the engine REST API to answer…'**
  String get homeStateWaitingRest;

  /// No description provided for @homeStateStoppedExitCode.
  ///
  /// In en, this message translates to:
  /// **'Engine stopped (exit code {exitCode}). Configuration preserved.'**
  String homeStateStoppedExitCode(int exitCode);

  /// No description provided for @homeStateStopped.
  ///
  /// In en, this message translates to:
  /// **'Engine stopped. Configuration preserved.'**
  String get homeStateStopped;

  /// No description provided for @homeStateUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown engine error.'**
  String get homeStateUnknownError;

  /// No description provided for @homeStateInitializing.
  ///
  /// In en, this message translates to:
  /// **'Initializing…'**
  String get homeStateInitializing;

  /// No description provided for @syncsetTitle.
  ///
  /// In en, this message translates to:
  /// **'Syncthing settings'**
  String get syncsetTitle;

  /// No description provided for @syncsetThisDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get syncsetThisDeviceTitle;

  /// No description provided for @syncsetDeviceNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get syncsetDeviceNameLabel;

  /// No description provided for @syncsetDeviceNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown to other devices you sync with. Saved separately and broadcast to all peers.'**
  String get syncsetDeviceNameHelper;

  /// No description provided for @syncsetSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get syncsetSaving;

  /// No description provided for @syncsetSaveName.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get syncsetSaveName;

  /// No description provided for @syncsetDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Discovery & connections'**
  String get syncsetDiscoveryTitle;

  /// No description provided for @syncsetGlobalDiscoveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Global discovery'**
  String get syncsetGlobalDiscoveryLabel;

  /// No description provided for @syncsetGlobalDiscoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Announce this device to Syncthing\'\'s global discovery network so peers can find it behind NAT.'**
  String get syncsetGlobalDiscoveryHint;

  /// No description provided for @syncsetLocalDiscoveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Local discovery'**
  String get syncsetLocalDiscoveryLabel;

  /// No description provided for @syncsetLocalDiscoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Broadcast on the local network to find nearby devices without any infrastructure.'**
  String get syncsetLocalDiscoveryHint;

  /// No description provided for @syncsetRelaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Relays'**
  String get syncsetRelaysLabel;

  /// No description provided for @syncsetRelaysHint.
  ///
  /// In en, this message translates to:
  /// **'Allow connecting through relay servers when a direct connection is impossible.'**
  String get syncsetRelaysHint;

  /// No description provided for @syncsetNatLabel.
  ///
  /// In en, this message translates to:
  /// **'NAT traversal (UPnP)'**
  String get syncsetNatLabel;

  /// No description provided for @syncsetNatHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the router to open a port automatically (UPnP / NAT-PMP).'**
  String get syncsetNatHint;

  /// No description provided for @syncsetLimitLanLabel.
  ///
  /// In en, this message translates to:
  /// **'Limit bandwidth in LAN'**
  String get syncsetLimitLanLabel;

  /// No description provided for @syncsetLimitLanHint.
  ///
  /// In en, this message translates to:
  /// **'Apply the transfer limits below to local-network devices too (they are exempt by default).'**
  String get syncsetLimitLanHint;

  /// No description provided for @syncsetListenLabel.
  ///
  /// In en, this message translates to:
  /// **'Listen addresses'**
  String get syncsetListenLabel;

  /// No description provided for @syncsetBandwidthTitle.
  ///
  /// In en, this message translates to:
  /// **'Bandwidth'**
  String get syncsetBandwidthTitle;

  /// No description provided for @syncsetMaxSendLabel.
  ///
  /// In en, this message translates to:
  /// **'Max send KiB/s'**
  String get syncsetMaxSendLabel;

  /// No description provided for @syncsetMaxRecvLabel.
  ///
  /// In en, this message translates to:
  /// **'Max receive KiB/s'**
  String get syncsetMaxRecvLabel;

  /// No description provided for @syncsetUnlimitedHelper.
  ///
  /// In en, this message translates to:
  /// **'0 = unlimited'**
  String get syncsetUnlimitedHelper;

  /// No description provided for @syncsetFolderOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Folder offers'**
  String get syncsetFolderOffersTitle;

  /// No description provided for @syncsetShareBackLabel.
  ///
  /// In en, this message translates to:
  /// **'Share back with folder owner'**
  String get syncsetShareBackLabel;

  /// No description provided for @syncsetShareBackHint.
  ///
  /// In en, this message translates to:
  /// **'When you accept a folder offer, the offering device is pre-checked in the share list — the folder is shared back automatically, like the official Syncthing client.'**
  String get syncsetShareBackHint;

  /// No description provided for @syncsetApplying.
  ///
  /// In en, this message translates to:
  /// **'Applying…'**
  String get syncsetApplying;

  /// No description provided for @syncsetApplyConnectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Apply connection settings'**
  String get syncsetApplyConnectionSettings;

  /// No description provided for @syncsetOperationSaveDeviceName.
  ///
  /// In en, this message translates to:
  /// **'Saving the device name'**
  String get syncsetOperationSaveDeviceName;

  /// No description provided for @syncsetNameEmptyError.
  ///
  /// In en, this message translates to:
  /// **'The device name cannot be empty.'**
  String get syncsetNameEmptyError;

  /// No description provided for @syncsetNameSaved.
  ///
  /// In en, this message translates to:
  /// **'Device name saved — visible to all peers.'**
  String get syncsetNameSaved;

  /// No description provided for @syncsetOperationApplySettings.
  ///
  /// In en, this message translates to:
  /// **'Applying settings'**
  String get syncsetOperationApplySettings;

  /// No description provided for @syncsetSavedRestartRequired.
  ///
  /// In en, this message translates to:
  /// **'Saved. The engine needs a restart to apply everything.'**
  String get syncsetSavedRestartRequired;

  /// No description provided for @syncsetSavedApplied.
  ///
  /// In en, this message translates to:
  /// **'Settings saved and applied.'**
  String get syncsetSavedApplied;

  /// No description provided for @syncsetInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'Invalid JSON: {message}'**
  String syncsetInvalidJson(String message);

  /// No description provided for @syncsetRawMustBeObject.
  ///
  /// In en, this message translates to:
  /// **'The options document must be a JSON object.'**
  String get syncsetRawMustBeObject;

  /// No description provided for @syncsetOperationSaveRaw.
  ///
  /// In en, this message translates to:
  /// **'Saving raw options'**
  String get syncsetOperationSaveRaw;

  /// No description provided for @syncsetRawSavedRestartRequired.
  ///
  /// In en, this message translates to:
  /// **'Raw options saved. The engine needs a restart to apply everything.'**
  String get syncsetRawSavedRestartRequired;

  /// No description provided for @syncsetRawSavedApplied.
  ///
  /// In en, this message translates to:
  /// **'Raw options saved and applied.'**
  String get syncsetRawSavedApplied;

  /// No description provided for @syncsetRestartConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart the engine?'**
  String get syncsetRestartConfirmTitle;

  /// No description provided for @syncsetRestartConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The engine restarts to apply the pending configuration. Active transfers pause and resume afterwards; nothing is lost.'**
  String get syncsetRestartConfirmMessage;

  /// No description provided for @syncsetRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get syncsetRestart;

  /// No description provided for @syncsetOperationRestartEngine.
  ///
  /// In en, this message translates to:
  /// **'Restarting the engine'**
  String get syncsetOperationRestartEngine;

  /// No description provided for @syncsetRestartRequiredBanner.
  ///
  /// In en, this message translates to:
  /// **'A restart is required to fully apply configuration changes.'**
  String get syncsetRestartRequiredBanner;

  /// No description provided for @syncsetRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get syncsetRetry;

  /// No description provided for @syncsetRawTitle.
  ///
  /// In en, this message translates to:
  /// **'Raw options (JSON)'**
  String get syncsetRawTitle;

  /// No description provided for @syncsetEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get syncsetEdited;

  /// No description provided for @syncsetRawExplainer.
  ///
  /// In en, this message translates to:
  /// **'The complete engine options object. Everything here is documented in the Syncthing configuration reference. Saved with REPLACE semantics — removed keys are removed. The engine validates the schema and rejects invalid values verbatim.'**
  String get syncsetRawExplainer;

  /// No description provided for @syncsetSaveRaw.
  ///
  /// In en, this message translates to:
  /// **'Save raw options'**
  String get syncsetSaveRaw;

  /// No description provided for @troubleTitle.
  ///
  /// In en, this message translates to:
  /// **'Troubleshoot'**
  String get troubleTitle;

  /// No description provided for @troubleTagline.
  ///
  /// In en, this message translates to:
  /// **'Common problems, in plain words.'**
  String get troubleTagline;

  /// No description provided for @troubleDeviceMissingSymptom.
  ///
  /// In en, this message translates to:
  /// **'My other device doesn’t appear'**
  String get troubleDeviceMissingSymptom;

  /// No description provided for @troubleDeviceMissingSolution.
  ///
  /// In en, this message translates to:
  /// **'Both devices must be on the same network and running Syncthing with the engine started. If the other device is a phone on mobile data, it cannot be discovered — connect it to the same Wi-Fi, or add it manually by device ID.'**
  String get troubleDeviceMissingSolution;

  /// No description provided for @troubleWaitingToConnectSymptom.
  ///
  /// In en, this message translates to:
  /// **'Folders stay “Waiting to connect”'**
  String get troubleWaitingToConnectSymptom;

  /// No description provided for @troubleWaitingToConnectSolution.
  ///
  /// In en, this message translates to:
  /// **'The folder is shared, but the peer holding the data is not connected. Check that the peer is online and has accepted the folder share on their side.'**
  String get troubleWaitingToConnectSolution;

  /// No description provided for @troubleBackgroundSyncSymptom.
  ///
  /// In en, this message translates to:
  /// **'Syncing stops when the app is in the background'**
  String get troubleBackgroundSyncSymptom;

  /// No description provided for @troubleBackgroundSyncSolution.
  ///
  /// In en, this message translates to:
  /// **'Android may be putting the app to sleep. Settings ▸ Background asks Android to exempt the engine from battery optimizations — that is the single most effective fix on most phones.'**
  String get troubleBackgroundSyncSolution;

  /// No description provided for @troublePermissionSymptom.
  ///
  /// In en, this message translates to:
  /// **'Folder errors mention permissions or missing paths'**
  String get troublePermissionSymptom;

  /// No description provided for @troublePermissionSolution.
  ///
  /// In en, this message translates to:
  /// **'The folder’s location must exist and be readable. If storage access was revoked, Settings ▸ Storage has the grant button; folders stored in app storage never lose access.'**
  String get troublePermissionSolution;

  /// No description provided for @troubleConflictSymptom.
  ///
  /// In en, this message translates to:
  /// **'A sync conflict file appeared'**
  String get troubleConflictSymptom;

  /// No description provided for @troubleConflictSolution.
  ///
  /// In en, this message translates to:
  /// **'Conflicts are safe: the file was changed on two devices at once, so Syncthing kept both versions. The conflicted copy is marked “conflict” — compare them and delete the one you don’t want.'**
  String get troubleConflictSolution;

  /// No description provided for @troubleCertSymptom.
  ///
  /// In en, this message translates to:
  /// **'The browser warns about the Web GUI certificate'**
  String get troubleCertSymptom;

  /// No description provided for @troubleCertSolution.
  ///
  /// In en, this message translates to:
  /// **'Expected: the GUI uses the engine’s own locally-generated certificate instead of a paid one. It is safe on this device; the connection never leaves your phone.'**
  String get troubleCertSolution;

  /// No description provided for @settingsLayoutDirectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Layout direction'**
  String get settingsLayoutDirectionLabel;

  /// No description provided for @settingsLayoutDirectionHelper.
  ///
  /// In en, this message translates to:
  /// **'Force the whole app left-to-right or right-to-left; system follows the app language.'**
  String get settingsLayoutDirectionHelper;

  /// No description provided for @settingsLayoutDirectionSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLayoutDirectionSystem;

  /// No description provided for @settingsLayoutDirectionLtr.
  ///
  /// In en, this message translates to:
  /// **'Left to right'**
  String get settingsLayoutDirectionLtr;

  /// No description provided for @settingsLayoutDirectionRtl.
  ///
  /// In en, this message translates to:
  /// **'Right to left'**
  String get settingsLayoutDirectionRtl;

  /// No description provided for @settingsLanguageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSectionTitle;

  /// No description provided for @settingsLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguageLabel;

  /// No description provided for @settingsLanguageHelper.
  ///
  /// In en, this message translates to:
  /// **'System follows the device language.'**
  String get settingsLanguageHelper;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguagePersian.
  ///
  /// In en, this message translates to:
  /// **'Persian'**
  String get settingsLanguagePersian;

  /// No description provided for @settingsLanguageMapsRow.
  ///
  /// In en, this message translates to:
  /// **'Custom language maps'**
  String get settingsLanguageMapsRow;

  /// No description provided for @settingsLanguageMapsHelper.
  ///
  /// In en, this message translates to:
  /// **'Run the app in any language: export the example map, edit the values, import it back. Missing keys fall back to English.'**
  String get settingsLanguageMapsHelper;

  /// No description provided for @lmapTitle.
  ///
  /// In en, this message translates to:
  /// **'Language maps'**
  String get lmapTitle;

  /// No description provided for @lmapIntro.
  ///
  /// In en, this message translates to:
  /// **'Custom translations ride on top of the built-in languages. Export the example map (every app string in English), edit any values offline, then import the file back. Missing keys fall back to English; the app never needs a server. Maps are written for app version {version} but keep working after minor updates.'**
  String lmapIntro(String version);

  /// No description provided for @lmapExportTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Export example map'**
  String get lmapExportTemplateAction;

  /// No description provided for @lmapImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import map'**
  String get lmapImportAction;

  /// No description provided for @lmapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No custom maps installed yet. Export the example map, translate what you need, then import it.'**
  String get lmapEmpty;

  /// No description provided for @lmapCoveragePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% translated'**
  String lmapCoveragePercent(String percent);

  /// No description provided for @lmapEntryCount.
  ///
  /// In en, this message translates to:
  /// **'{count} strings'**
  String lmapEntryCount(int count);

  /// No description provided for @lmapWarningsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} notes'**
  String lmapWarningsCount(int count);

  /// No description provided for @lmapRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove this map'**
  String get lmapRemoveTooltip;

  /// No description provided for @lmapRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove language map?'**
  String get lmapRemoveConfirmTitle;

  /// No description provided for @lmapRemoveConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'The app stops using {name} ({code}) immediately. The file on your storage is not touched.'**
  String lmapRemoveConfirmMessage(String name, String code);

  /// No description provided for @lmapRemoveConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Remove map'**
  String get lmapRemoveConfirmAction;

  /// No description provided for @lmapImportSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Map installed'**
  String get lmapImportSuccessTitle;

  /// No description provided for @lmapImportSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'{name} ({code}) is active: {percent} of the app strings translated, {notes} notes from validation.'**
  String lmapImportSuccessBody(
    String name,
    String code,
    String percent,
    int notes,
  );

  /// No description provided for @lmapExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Example map saved. Edit meta.targetLanguage and the values, then import the file back.'**
  String get lmapExportSuccess;

  /// No description provided for @lmapOperationImport.
  ///
  /// In en, this message translates to:
  /// **'Importing the language map'**
  String get lmapOperationImport;

  /// No description provided for @lmapOperationExport.
  ///
  /// In en, this message translates to:
  /// **'Exporting the example map'**
  String get lmapOperationExport;

  /// No description provided for @settingsWifiOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync only on Wi-Fi'**
  String get settingsWifiOnlyLabel;

  /// No description provided for @settingsWifiOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Pauses all folders automatically while the device has no Wi-Fi (Ethernet counts too). Resumes the moment Wi-Fi is back. Default off.'**
  String get settingsWifiOnlyHint;

  /// No description provided for @settingsChargingOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync only while charging'**
  String get settingsChargingOnlyLabel;

  /// No description provided for @settingsChargingOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Pauses all folders automatically while the device is unplugged. Resumes as soon as power is connected. Default off.'**
  String get settingsChargingOnlyHint;

  /// No description provided for @settingsResumeAfterBootLabel.
  ///
  /// In en, this message translates to:
  /// **'Resume after device restart'**
  String get settingsResumeAfterBootLabel;

  /// No description provided for @settingsResumeAfterBootHint.
  ///
  /// In en, this message translates to:
  /// **'When the phone reboots or the app updates, the engine starts again if it was running before. Default on.'**
  String get settingsResumeAfterBootHint;

  /// No description provided for @settingsEventsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync event notifications'**
  String get settingsEventsLabel;

  /// No description provided for @settingsEventsHint.
  ///
  /// In en, this message translates to:
  /// **'Notifies when a folder finishes syncing, when the engine had to restart itself, and when a new device asks to connect.'**
  String get settingsEventsHint;

  /// No description provided for @settingsSuspendedWifi.
  ///
  /// In en, this message translates to:
  /// **'Paused by Wi-Fi-only condition — waiting for Wi-Fi'**
  String get settingsSuspendedWifi;

  /// No description provided for @settingsSuspendedCharging.
  ///
  /// In en, this message translates to:
  /// **'Paused by charging condition — waiting for power'**
  String get settingsSuspendedCharging;

  /// No description provided for @settingsSuspendedBoth.
  ///
  /// In en, this message translates to:
  /// **'Paused by run conditions — waiting for Wi-Fi or power'**
  String get settingsSuspendedBoth;

  /// No description provided for @settingsSuspendedManual.
  ///
  /// In en, this message translates to:
  /// **'Paused from the notification (Stop All) — Resume All starts it again'**
  String get settingsSuspendedManual;

  /// No description provided for @settingsSuspendedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Folders are paused by a background rule'**
  String get settingsSuspendedGeneric;

  /// No description provided for @settingsOemCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer background restrictions'**
  String get settingsOemCardTitle;

  /// No description provided for @settingsOemCardBody.
  ///
  /// In en, this message translates to:
  /// **'Some manufacturers (Xiaomi, Huawei, Oppo, Vivo, Samsung…) force-stop background apps regardless of battery optimization. If synchronization stops while the app is closed, allow autostart and remove battery restrictions for Syncthing Flow in the manufacturer\'s own settings.'**
  String get settingsOemCardBody;

  /// No description provided for @settingsOemOpenButton.
  ///
  /// In en, this message translates to:
  /// **'Open manufacturer settings'**
  String get settingsOemOpenButton;

  /// No description provided for @settingsOemNotOpened.
  ///
  /// In en, this message translates to:
  /// **'No manufacturer settings page could be opened on this device.'**
  String get settingsOemNotOpened;

  /// No description provided for @settingsUpdatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingsUpdatesTitle;

  /// No description provided for @settingsUpdatesCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get settingsUpdatesCheckNow;

  /// No description provided for @settingsUpdatesChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsUpdatesChecking;

  /// No description provided for @settingsUpdatesAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Check for updates weekly'**
  String get settingsUpdatesAutoLabel;

  /// No description provided for @settingsUpdatesAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Contacts the release feed at most once a week. Off by default — the app never contacts anything unless you turn this on.'**
  String get settingsUpdatesAutoHint;

  /// No description provided for @settingsUpdatesNeverChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get settingsUpdatesNeverChecked;

  /// No description provided for @settingsUpdatesLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked {when}'**
  String settingsUpdatesLastChecked(String when);

  /// No description provided for @settingsUpdatesUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version ({version})'**
  String settingsUpdatesUpToDate(String version);

  /// No description provided for @settingsUpdatesAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String settingsUpdatesAvailable(String version);

  /// No description provided for @settingsUpdatesCheckFailedShort.
  ///
  /// In en, this message translates to:
  /// **'The check did not go through'**
  String get settingsUpdatesCheckFailedShort;

  /// No description provided for @settingsUpdatesOperation.
  ///
  /// In en, this message translates to:
  /// **'Update check'**
  String get settingsUpdatesOperation;

  /// No description provided for @settingsUpdatesCurrentTitle.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get settingsUpdatesCurrentTitle;

  /// No description provided for @settingsUpdatesAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get settingsUpdatesAvailableTitle;

  /// No description provided for @settingsUpdatesReleased.
  ///
  /// In en, this message translates to:
  /// **'Released {when}'**
  String settingsUpdatesReleased(String when);

  /// No description provided for @settingsUpdatesExpectedSha.
  ///
  /// In en, this message translates to:
  /// **'Expected SHA-256'**
  String get settingsUpdatesExpectedSha;

  /// No description provided for @settingsUpdatesDownload.
  ///
  /// In en, this message translates to:
  /// **'Download APK'**
  String get settingsUpdatesDownload;

  /// No description provided for @settingsUpdatesButton.
  ///
  /// In en, this message translates to:
  /// **'Check for update'**
  String get settingsUpdatesButton;

  /// No description provided for @settingsUpdatesFoundShort.
  ///
  /// In en, this message translates to:
  /// **'v{version} available'**
  String settingsUpdatesFoundShort(String version);

  /// No description provided for @settingsOpenWebGuiButton.
  ///
  /// In en, this message translates to:
  /// **'Open Web GUI'**
  String get settingsOpenWebGuiButton;

  /// No description provided for @shareInboundTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared items'**
  String get shareInboundTitle;

  /// No description provided for @shareInboundExplainer.
  ///
  /// In en, this message translates to:
  /// **'These items were shared from another app. Pick a sync folder to copy them into.'**
  String get shareInboundExplainer;

  /// No description provided for @shareInboundSharedText.
  ///
  /// In en, this message translates to:
  /// **'Shared text'**
  String get shareInboundSharedText;

  /// No description provided for @shareInboundChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Destination folder'**
  String get shareInboundChooseFolder;

  /// No description provided for @shareInboundImport.
  ///
  /// In en, this message translates to:
  /// **'Copy into folder'**
  String get shareInboundImport;

  /// No description provided for @shareInboundImporting.
  ///
  /// In en, this message translates to:
  /// **'Copying…'**
  String get shareInboundImporting;

  /// No description provided for @shareInboundDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get shareInboundDiscard;

  /// No description provided for @shareInboundEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was shared.'**
  String get shareInboundEmpty;

  /// No description provided for @shareInboundNoFolders.
  ///
  /// In en, this message translates to:
  /// **'No sync folders yet — add one first.'**
  String get shareInboundNoFolders;

  /// No description provided for @shareInboundImportSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) copied'**
  String shareInboundImportSummary(int count);

  /// No description provided for @shareInboundEngineOffTitle.
  ///
  /// In en, this message translates to:
  /// **'The sync engine isn\'t running'**
  String get shareInboundEngineOffTitle;

  /// No description provided for @shareInboundEngineOffBody.
  ///
  /// In en, this message translates to:
  /// **'Files are copied into the folder now; syncing starts once the engine runs.'**
  String get shareInboundEngineOffBody;

  /// No description provided for @shareInboundCachedListNote.
  ///
  /// In en, this message translates to:
  /// **'Showing your folders from the last run.'**
  String get shareInboundCachedListNote;

  /// No description provided for @shareInboundStartEngine.
  ///
  /// In en, this message translates to:
  /// **'Start engine'**
  String get shareInboundStartEngine;

  /// No description provided for @shareInboundEngineOffNoList.
  ///
  /// In en, this message translates to:
  /// **'Your sync folders will appear here once the engine is running.'**
  String get shareInboundEngineOffNoList;

  /// No description provided for @folderVersioningTitle.
  ///
  /// In en, this message translates to:
  /// **'File versioning'**
  String get folderVersioningTitle;

  /// No description provided for @folderVersioningHelper.
  ///
  /// In en, this message translates to:
  /// **'Keeps safe copies when files are overwritten or deleted by syncing. Applies to changes arriving from other devices.'**
  String get folderVersioningHelper;

  /// No description provided for @folderVersioningKind.
  ///
  /// In en, this message translates to:
  /// **'Versioning'**
  String get folderVersioningKind;

  /// No description provided for @folderVersioningNone.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get folderVersioningNone;

  /// No description provided for @folderVersioningSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple (keep N versions)'**
  String get folderVersioningSimple;

  /// No description provided for @folderVersioningTrashcan.
  ///
  /// In en, this message translates to:
  /// **'Trash can (deleted files)'**
  String get folderVersioningTrashcan;

  /// No description provided for @folderVersioningStaggered.
  ///
  /// In en, this message translates to:
  /// **'Staggered'**
  String get folderVersioningStaggered;

  /// No description provided for @folderVersioningExternal.
  ///
  /// In en, this message translates to:
  /// **'External command'**
  String get folderVersioningExternal;

  /// No description provided for @folderVersioningParamKeep.
  ///
  /// In en, this message translates to:
  /// **'Versions to keep'**
  String get folderVersioningParamKeep;

  /// No description provided for @folderVersioningParamCleanout.
  ///
  /// In en, this message translates to:
  /// **'Days to keep deleted files'**
  String get folderVersioningParamCleanout;

  /// No description provided for @folderVersioningParamMaxAge.
  ///
  /// In en, this message translates to:
  /// **'Days to keep old versions'**
  String get folderVersioningParamMaxAge;

  /// No description provided for @folderVersioningParamMaxAgeSeconds.
  ///
  /// In en, this message translates to:
  /// **'Max age (seconds)'**
  String get folderVersioningParamMaxAgeSeconds;

  /// No description provided for @folderVersioningParamCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get folderVersioningParamCommand;

  /// No description provided for @folderVersioningParamDefaultNote.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for the engine default.'**
  String get folderVersioningParamDefaultNote;

  /// No description provided for @folderVersioningParamInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get folderVersioningParamInvalid;

  /// No description provided for @detailConflictsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} conflict copies'**
  String detailConflictsDeleteAll(int count);

  /// No description provided for @detailConflictsDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all conflict copies?'**
  String get detailConflictsDeleteAllTitle;

  /// No description provided for @detailConflictsDeleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'The {count} conflict copies in this listing will be removed from disk. The original files stay untouched.'**
  String detailConflictsDeleteAllBody(int count);

  /// No description provided for @detailConflictsDeleteAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all copies'**
  String get detailConflictsDeleteAllConfirm;

  /// No description provided for @detailConflictsDeleteAllOp.
  ///
  /// In en, this message translates to:
  /// **'Delete all conflict copies'**
  String get detailConflictsDeleteAllOp;

  /// No description provided for @detailConflictsResolveOp.
  ///
  /// In en, this message translates to:
  /// **'Resolve conflict copy'**
  String get detailConflictsResolveOp;

  /// No description provided for @detailConflictsResolveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Conflict copy actions'**
  String get detailConflictsResolveTooltip;

  /// No description provided for @detailConflictsRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this copy?'**
  String get detailConflictsRestoreTitle;

  /// No description provided for @detailConflictsRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'The content of this conflict copy replaces \"{name}\". The copy is removed afterwards.'**
  String detailConflictsRestoreBody(String name);

  /// No description provided for @detailConflictsRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore copy'**
  String get detailConflictsRestoreConfirm;

  /// No description provided for @detailConflictsRestoreItem.
  ///
  /// In en, this message translates to:
  /// **'Restore over original'**
  String get detailConflictsRestoreItem;

  /// No description provided for @detailConflictsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this conflict copy?'**
  String get detailConflictsDeleteTitle;

  /// No description provided for @detailConflictsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed from disk. The original file stays untouched.'**
  String detailConflictsDeleteBody(String name);

  /// No description provided for @detailConflictsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete copy'**
  String get detailConflictsDeleteConfirm;

  /// No description provided for @detailConflictsDeleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete copy'**
  String get detailConflictsDeleteItem;

  /// No description provided for @diagTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagTitle;

  /// No description provided for @diagThisDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get diagThisDeviceTitle;

  /// No description provided for @diagDeviceIdHint.
  ///
  /// In en, this message translates to:
  /// **'Device identity appears after the engine has started once.'**
  String get diagDeviceIdHint;

  /// No description provided for @diagCopyDeviceIdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy device ID'**
  String get diagCopyDeviceIdTooltip;

  /// No description provided for @diagDeviceIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied'**
  String get diagDeviceIdCopied;

  /// No description provided for @diagRunningLine.
  ///
  /// In en, this message translates to:
  /// **'Running {app} · engine v{engine}'**
  String diagRunningLine(String app, String engine);

  /// No description provided for @diagRestNotChecked.
  ///
  /// In en, this message translates to:
  /// **'REST not checked yet'**
  String get diagRestNotChecked;

  /// No description provided for @diagRestAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'REST authenticated (X-API-Key accepted)'**
  String get diagRestAuthenticated;

  /// No description provided for @diagRestRejected.
  ///
  /// In en, this message translates to:
  /// **'REST rejected the API key'**
  String get diagRestRejected;

  /// No description provided for @diagRestUnreachable.
  ///
  /// In en, this message translates to:
  /// **'REST unreachable'**
  String get diagRestUnreachable;

  /// No description provided for @diagRestRetryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Retry REST read'**
  String get diagRestRetryTooltip;

  /// No description provided for @diagEndpointLabel.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get diagEndpointLabel;

  /// No description provided for @diagEndpointValue.
  ///
  /// In en, this message translates to:
  /// **'https://{address} · TLS-pinned to engine cert'**
  String diagEndpointValue(String address);

  /// No description provided for @diagEngineLabel.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get diagEngineLabel;

  /// No description provided for @diagAppBuildLabel.
  ///
  /// In en, this message translates to:
  /// **'App build'**
  String get diagAppBuildLabel;

  /// No description provided for @diagAppBuildValue.
  ///
  /// In en, this message translates to:
  /// **'v{version} (build {code})'**
  String diagAppBuildValue(String version, int code);

  /// No description provided for @diagAppBuildMismatch.
  ///
  /// In en, this message translates to:
  /// **'  — MISMATCH: APK is older than the UI expects'**
  String get diagAppBuildMismatch;

  /// No description provided for @diagLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Engine log'**
  String get diagLogTitle;

  /// No description provided for @diagLogLineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} lines'**
  String diagLogLineCount(int count);

  /// No description provided for @diagLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No engine output yet. Start the engine to see its live log.'**
  String get diagLogEmpty;

  /// No description provided for @diagLogCopyButton.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get diagLogCopyButton;

  /// No description provided for @diagLogSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get diagLogSaveButton;

  /// No description provided for @diagLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Engine log copied'**
  String get diagLogCopied;

  /// No description provided for @diagLogSaved.
  ///
  /// In en, this message translates to:
  /// **'Engine log saved'**
  String get diagLogSaved;

  /// No description provided for @diagLogCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the engine log: {error}'**
  String diagLogCopyFailed(String error);

  /// No description provided for @diagLogSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the engine log: {error}'**
  String diagLogSaveFailed(String error);

  /// No description provided for @settingsSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurityTitle;

  /// No description provided for @settingsSecurityExplainer.
  ///
  /// In en, this message translates to:
  /// **'Protect the web interface of the engine with a username and password. Anyone on your Wi-Fi network can open the Web GUI in a browser — credentials keep them out. The in-app Web GUI asks for them once and then stays signed in.'**
  String get settingsSecurityExplainer;

  /// No description provided for @settingsSecurityStatusOn.
  ///
  /// In en, this message translates to:
  /// **'GUI protection is on — user {user}'**
  String settingsSecurityStatusOn(String user);

  /// No description provided for @settingsSecurityStatusOff.
  ///
  /// In en, this message translates to:
  /// **'GUI protection is off'**
  String get settingsSecurityStatusOff;

  /// No description provided for @settingsSecurityEngineOff.
  ///
  /// In en, this message translates to:
  /// **'Start the engine to manage GUI access'**
  String get settingsSecurityEngineOff;

  /// No description provided for @settingsSecurityUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get settingsSecurityUsername;

  /// No description provided for @settingsSecurityPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsSecurityPassword;

  /// No description provided for @settingsSecurityPasswordKeep.
  ///
  /// In en, this message translates to:
  /// **'New password (leave blank to keep the current one)'**
  String get settingsSecurityPasswordKeep;

  /// No description provided for @settingsSecurityConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get settingsSecurityConfirm;

  /// No description provided for @settingsSecuritySave.
  ///
  /// In en, this message translates to:
  /// **'Save credentials'**
  String get settingsSecuritySave;

  /// No description provided for @settingsSecurityRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsSecurityRemove;

  /// No description provided for @settingsSecurityRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove GUI protection?'**
  String get settingsSecurityRemoveTitle;

  /// No description provided for @settingsSecurityRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'After this, anyone who can reach this device on the network can open the Web GUI without signing in.'**
  String get settingsSecurityRemoveMessage;

  /// No description provided for @settingsSecurityRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsSecurityRemoveConfirm;

  /// No description provided for @settingsSecuritySaved.
  ///
  /// In en, this message translates to:
  /// **'GUI credentials saved'**
  String get settingsSecuritySaved;

  /// No description provided for @settingsSecurityRemoved.
  ///
  /// In en, this message translates to:
  /// **'GUI protection removed'**
  String get settingsSecurityRemoved;

  /// No description provided for @settingsSecurityOpSave.
  ///
  /// In en, this message translates to:
  /// **'Save GUI credentials'**
  String get settingsSecurityOpSave;

  /// No description provided for @settingsSecurityOpRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove GUI protection'**
  String get settingsSecurityOpRemove;

  /// No description provided for @settingsSecurityIssueUser.
  ///
  /// In en, this message translates to:
  /// **'Enter a username'**
  String get settingsSecurityIssueUser;

  /// No description provided for @settingsSecurityIssuePassword.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get settingsSecurityIssuePassword;

  /// No description provided for @settingsSecurityIssueConfirm.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get settingsSecurityIssueConfirm;

  /// No description provided for @settingsSecurityStateError.
  ///
  /// In en, this message translates to:
  /// **'Could not read GUI access state: {error}'**
  String settingsSecurityStateError(String error);

  /// No description provided for @folderAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get folderAdvancedTitle;

  /// No description provided for @folderAdvancedPullOrder.
  ///
  /// In en, this message translates to:
  /// **'Pull order'**
  String get folderAdvancedPullOrder;

  /// No description provided for @folderAdvancedPullOrderHelper.
  ///
  /// In en, this message translates to:
  /// **'Order in which out-of-date files are copied from other devices'**
  String get folderAdvancedPullOrderHelper;

  /// No description provided for @folderOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random (default)'**
  String get folderOrderRandom;

  /// No description provided for @folderOrderAlphabetic.
  ///
  /// In en, this message translates to:
  /// **'Alphabetic'**
  String get folderOrderAlphabetic;

  /// No description provided for @folderOrderNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get folderOrderNewestFirst;

  /// No description provided for @folderOrderOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get folderOrderOldestFirst;

  /// No description provided for @folderOrderSmallestFirst.
  ///
  /// In en, this message translates to:
  /// **'Smallest first'**
  String get folderOrderSmallestFirst;

  /// No description provided for @folderOrderLargestFirst.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get folderOrderLargestFirst;

  /// No description provided for @folderAdvancedIgnorePerms.
  ///
  /// In en, this message translates to:
  /// **'Ignore permissions'**
  String get folderAdvancedIgnorePerms;

  /// No description provided for @folderAdvancedIgnorePermsHelper.
  ///
  /// In en, this message translates to:
  /// **'Do not apply permission bits from other devices (recommended on Android storage)'**
  String get folderAdvancedIgnorePermsHelper;

  /// No description provided for @folderAdvancedMaxConflicts.
  ///
  /// In en, this message translates to:
  /// **'Max conflict copies'**
  String get folderAdvancedMaxConflicts;

  /// No description provided for @folderAdvancedMaxConflictsHelper.
  ///
  /// In en, this message translates to:
  /// **'Copies kept per conflicting file. 0 disables conflict copies, -1 means unlimited, default 10'**
  String get folderAdvancedMaxConflictsHelper;

  /// No description provided for @folderAdvancedMaxConflictsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of -1 or more'**
  String get folderAdvancedMaxConflictsInvalid;

  /// No description provided for @folderAdvancedSummaryConflicts.
  ///
  /// In en, this message translates to:
  /// **'Max conflicts ({count})'**
  String folderAdvancedSummaryConflicts(int count);

  /// No description provided for @deviceConnRelayTag.
  ///
  /// In en, this message translates to:
  /// **'relay'**
  String get deviceConnRelayTag;

  /// No description provided for @deviceConnDirectTag.
  ///
  /// In en, this message translates to:
  /// **'direct'**
  String get deviceConnDirectTag;

  /// No description provided for @settingsAboutPoweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by Syncthing · Built with Flutter'**
  String get settingsAboutPoweredBy;

  /// No description provided for @licensesCoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get licensesCoreTitle;

  /// No description provided for @licensesLibrariesTitle.
  ///
  /// In en, this message translates to:
  /// **'Libraries'**
  String get licensesLibrariesTitle;

  /// No description provided for @licensesLibrariesButton.
  ///
  /// In en, this message translates to:
  /// **'View all library licenses'**
  String get licensesLibrariesButton;

  /// No description provided for @licensesViewLicense.
  ///
  /// In en, this message translates to:
  /// **'View license'**
  String get licensesViewLicense;

  /// No description provided for @licensesEngineRole.
  ///
  /// In en, this message translates to:
  /// **'The sync engine, embedded as a child process — unmodified, pinned, and checksummed. Provenance: native/PROVENANCE.md.'**
  String get licensesEngineRole;

  /// No description provided for @licensesFlutterRole.
  ///
  /// In en, this message translates to:
  /// **'The UI framework this app is built with.'**
  String get licensesFlutterRole;

  /// No description provided for @licensesGoRole.
  ///
  /// In en, this message translates to:
  /// **'The language runtime inside the engine binary.'**
  String get licensesGoRole;

  /// No description provided for @licensesLibrariesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No package licenses are registered.'**
  String get licensesLibrariesEmpty;

  /// No description provided for @ignorePresetGroupVcs.
  ///
  /// In en, this message translates to:
  /// **'Version control'**
  String get ignorePresetGroupVcs;

  /// No description provided for @ignorePresetGroupTemp.
  ///
  /// In en, this message translates to:
  /// **'Temp & lock files'**
  String get ignorePresetGroupTemp;

  /// No description provided for @ignorePresetGroupCaches.
  ///
  /// In en, this message translates to:
  /// **'Caches'**
  String get ignorePresetGroupCaches;

  /// No description provided for @ignorePresetAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count}.'**
  String ignorePresetAdded(int count);

  /// No description provided for @ignorePresetAlready.
  ///
  /// In en, this message translates to:
  /// **'Already in the list.'**
  String get ignorePresetAlready;

  /// No description provided for @ignoreUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get ignoreUndo;

  /// No description provided for @folderBulkPausedAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} folders paused.'**
  String folderBulkPausedAll(int count);

  /// No description provided for @folderBulkResumedAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} folders resumed.'**
  String folderBulkResumedAll(int count);

  /// No description provided for @folderBulkPausePartial.
  ///
  /// In en, this message translates to:
  /// **'Paused {done} of {total} folders — {error}'**
  String folderBulkPausePartial(int done, int total, String error);

  /// No description provided for @folderBulkResumePartial.
  ///
  /// In en, this message translates to:
  /// **'Resumed {done} of {total} folders — {error}'**
  String folderBulkResumePartial(int done, int total, String error);

  /// No description provided for @folderAdvancedWatchDelay.
  ///
  /// In en, this message translates to:
  /// **'Watch delay (seconds)'**
  String get folderAdvancedWatchDelay;

  /// No description provided for @folderAdvancedWatchDelayHelper.
  ///
  /// In en, this message translates to:
  /// **'Seconds between a detected change and a rescan. Default 10.'**
  String get folderAdvancedWatchDelayHelper;

  /// No description provided for @folderAdvancedWatchDelayInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number of seconds of 0 or more'**
  String get folderAdvancedWatchDelayInvalid;

  /// No description provided for @folderAdvancedMinDiskFree.
  ///
  /// In en, this message translates to:
  /// **'Min free disk'**
  String get folderAdvancedMinDiskFree;

  /// No description provided for @folderAdvancedMinDiskFreeHelper.
  ///
  /// In en, this message translates to:
  /// **'Pause syncing when free space falls below this. Default 1%.'**
  String get folderAdvancedMinDiskFreeHelper;

  /// No description provided for @folderAdvancedMinDiskFreeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value of 0 or more'**
  String get folderAdvancedMinDiskFreeInvalid;

  /// No description provided for @folderAdvancedMinDiskFreeUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get folderAdvancedMinDiskFreeUnit;

  /// No description provided for @folderAdvancedSummaryPullOrder.
  ///
  /// In en, this message translates to:
  /// **'Pull order: {order}'**
  String folderAdvancedSummaryPullOrder(String order);

  /// No description provided for @folderAdvancedSummaryOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get folderAdvancedSummaryOrderRandom;

  /// No description provided for @folderAdvancedSummaryIgnorePermsOn.
  ///
  /// In en, this message translates to:
  /// **'Ignore permission (on)'**
  String get folderAdvancedSummaryIgnorePermsOn;

  /// No description provided for @folderAdvancedSummaryIgnorePermsOff.
  ///
  /// In en, this message translates to:
  /// **'Ignore permission (off)'**
  String get folderAdvancedSummaryIgnorePermsOff;

  /// No description provided for @folderAdvancedSummaryWatchDelay.
  ///
  /// In en, this message translates to:
  /// **'Watch delay ({seconds} s)'**
  String folderAdvancedSummaryWatchDelay(String seconds);

  /// No description provided for @folderAdvancedSummaryMinDiskFree.
  ///
  /// In en, this message translates to:
  /// **'Min free disk ({value} {unit})'**
  String folderAdvancedSummaryMinDiskFree(String value, String unit);

  /// No description provided for @deviceMaxRecvLabel.
  ///
  /// In en, this message translates to:
  /// **'Max receive (KiB/s)'**
  String get deviceMaxRecvLabel;

  /// No description provided for @deviceMaxSendLabel.
  ///
  /// In en, this message translates to:
  /// **'Max send (KiB/s)'**
  String get deviceMaxSendLabel;

  /// No description provided for @deviceBandwidthUnlimitedHelper.
  ///
  /// In en, this message translates to:
  /// **'0 = unlimited'**
  String get deviceBandwidthUnlimitedHelper;

  /// No description provided for @deviceBandwidthInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of 0 or more'**
  String get deviceBandwidthInvalid;

  /// No description provided for @appLockToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Require screen unlock'**
  String get appLockToggleTitle;

  /// No description provided for @appLockToggleHelper.
  ///
  /// In en, this message translates to:
  /// **'Lock the app behind the device\'s screen lock (biometric or PIN). The engine keeps syncing while the app is locked.'**
  String get appLockToggleHelper;

  /// No description provided for @appLockNoScreenLock.
  ///
  /// In en, this message translates to:
  /// **'No device screen lock found — set one in Android settings to use this.'**
  String get appLockNoScreenLock;

  /// No description provided for @appLockUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get appLockUnlockButton;

  /// No description provided for @appLockAuthReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Syncthing Flow'**
  String get appLockAuthReason;

  /// No description provided for @appLockLockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get appLockLockedLabel;

  /// No description provided for @settingsAboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'No analytics, no telemetry. The app contacts api.github.com only when you check for updates; sync traffic follows your Syncthing configuration.'**
  String get settingsAboutPrivacy;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
