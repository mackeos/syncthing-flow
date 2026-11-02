/// Shared localization wiring for widget-test harnesses (v1.10.0 WS2).
///
/// Production pumps [SyncthingFlowApp], which installs
/// [FlowLocalizations.delegates]; test harnesses that build bare
/// [MaterialApp]s around individual screens must install the same set or
/// the non-nullable `AppLocalizations.of(context)` lookup throws.
library;

import 'package:flutter/material.dart';

import 'package:syncthing_flow/i18n/flow_localizations.dart';

export 'package:syncthing_flow/i18n/flow_localizations.dart'
    show FlowLocalizations;

/// Standard delegate set + supported locales for bare test MaterialApp>s.
const List<LocalizationsDelegate<Object>> flowTestDelegates =
    FlowLocalizations.delegates;

const List<Locale> flowTestLocales = FlowLocalizations.supportedLocales;
