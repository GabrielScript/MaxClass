import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('pt')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Alepha'**
  String get appName;

  /// No description provided for @login_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get login_welcome;

  /// No description provided for @login_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue studying.'**
  String get login_subtitle;

  /// No description provided for @login_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get login_email;

  /// No description provided for @login_emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@email.com'**
  String get login_emailHint;

  /// No description provided for @login_emailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get login_emailError;

  /// No description provided for @login_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get login_password;

  /// No description provided for @login_passwordHint.
  ///
  /// In en, this message translates to:
  /// **'••••••••'**
  String get login_passwordHint;

  /// No description provided for @login_passwordError.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get login_passwordError;

  /// No description provided for @login_submit.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login_submit;

  /// No description provided for @login_orContinueWith.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get login_orContinueWith;

  /// No description provided for @login_noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign up'**
  String get login_noAccount;

  /// No description provided for @register_title.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get register_title;

  /// No description provided for @register_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Start turning your lectures into knowledge.'**
  String get register_subtitle;

  /// No description provided for @register_fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get register_fullName;

  /// No description provided for @register_fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get register_fullNameHint;

  /// No description provided for @register_fullNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get register_fullNameEmpty;

  /// No description provided for @register_fullNameShort.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 characters'**
  String get register_fullNameShort;

  /// No description provided for @register_emailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get register_emailError;

  /// No description provided for @register_emailFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid email format'**
  String get register_emailFormat;

  /// No description provided for @register_passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Minimum 8 characters'**
  String get register_passwordHint;

  /// No description provided for @register_passwordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get register_passwordEmpty;

  /// No description provided for @register_passwordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get register_passwordShort;

  /// No description provided for @register_passwordUppercase.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one uppercase letter'**
  String get register_passwordUppercase;

  /// No description provided for @register_passwordNumber.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one number'**
  String get register_passwordNumber;

  /// No description provided for @register_confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get register_confirmPassword;

  /// No description provided for @register_confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Repeat your password'**
  String get register_confirmPasswordHint;

  /// No description provided for @register_confirmPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password'**
  String get register_confirmPasswordEmpty;

  /// No description provided for @register_confirmPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get register_confirmPasswordMismatch;

  /// No description provided for @register_submit.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get register_submit;

  /// No description provided for @register_success.
  ///
  /// In en, this message translates to:
  /// **'Account created successfully! Sign in.'**
  String get register_success;

  /// No description provided for @register_hasAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get register_hasAccount;

  /// No description provided for @home_title.
  ///
  /// In en, this message translates to:
  /// **'My Lectures'**
  String get home_title;

  /// No description provided for @home_loadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sessions'**
  String get home_loadError;

  /// No description provided for @home_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get home_retry;

  /// No description provided for @home_empty.
  ///
  /// In en, this message translates to:
  /// **'No lectures recorded yet'**
  String get home_empty;

  /// No description provided for @home_emptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to record your first lecture'**
  String get home_emptyHint;

  /// No description provided for @home_untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled session'**
  String get home_untitled;

  /// No description provided for @home_deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete session'**
  String get home_deleteTitle;

  /// No description provided for @home_deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"? This action cannot be undone.'**
  String home_deleteConfirm(String title);

  /// No description provided for @home_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get home_cancel;

  /// No description provided for @home_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get home_delete;

  /// No description provided for @home_deleted.
  ///
  /// In en, this message translates to:
  /// **'Session deleted'**
  String get home_deleted;

  /// No description provided for @home_deleteError.
  ///
  /// In en, this message translates to:
  /// **'Error deleting: {error}'**
  String home_deleteError(String error);

  /// No description provided for @home_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get home_open;

  /// No description provided for @home_processingError.
  ///
  /// In en, this message translates to:
  /// **'Processing error'**
  String get home_processingError;

  /// No description provided for @home_chatGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global Chat'**
  String get home_chatGlobal;

  /// No description provided for @nav_home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get nav_home;

  /// No description provided for @nav_record.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get nav_record;

  /// No description provided for @nav_plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get nav_plans;

  /// No description provided for @nav_profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get nav_profile;

  /// No description provided for @profile_title.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile_title;

  /// No description provided for @profile_userFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get profile_userFallback;

  /// No description provided for @profile_appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get profile_appearance;

  /// No description provided for @profile_themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get profile_themeDark;

  /// No description provided for @profile_themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get profile_themeLight;

  /// No description provided for @profile_managePlan.
  ///
  /// In en, this message translates to:
  /// **'Manage Plan'**
  String get profile_managePlan;

  /// No description provided for @profile_managePlanSub.
  ///
  /// In en, this message translates to:
  /// **'View and change your subscription'**
  String get profile_managePlanSub;

  /// No description provided for @profile_notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get profile_notifications;

  /// No description provided for @profile_notificationsSub.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get profile_notificationsSub;

  /// No description provided for @profile_notificationsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Notification settings will be available soon.'**
  String get profile_notificationsComingSoon;

  /// No description provided for @profile_storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get profile_storage;

  /// No description provided for @profile_storageSub.
  ///
  /// In en, this message translates to:
  /// **'Cache and offline data'**
  String get profile_storageSub;

  /// No description provided for @profile_help.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get profile_help;

  /// No description provided for @profile_helpSub.
  ///
  /// In en, this message translates to:
  /// **'FAQ, contact and feedback'**
  String get profile_helpSub;

  /// No description provided for @profile_about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get profile_about;

  /// No description provided for @profile_aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Alepha v1.0.0'**
  String get profile_aboutVersion;

  /// No description provided for @profile_logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profile_logout;

  /// No description provided for @storage_title.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage_title;

  /// No description provided for @storage_cacheLabel.
  ///
  /// In en, this message translates to:
  /// **'Cache and temporary files'**
  String get storage_cacheLabel;

  /// No description provided for @storage_calculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating...'**
  String get storage_calculating;

  /// No description provided for @storage_info.
  ///
  /// In en, this message translates to:
  /// **'Clearing cache removes temporary files and unsent audio chunks. Your processed lecture data will not be affected.'**
  String get storage_info;

  /// No description provided for @storage_clearButton.
  ///
  /// In en, this message translates to:
  /// **'Clear Cache'**
  String get storage_clearButton;

  /// No description provided for @storage_clearing.
  ///
  /// In en, this message translates to:
  /// **'Clearing...'**
  String get storage_clearing;

  /// No description provided for @storage_clearSuccess.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared successfully'**
  String get storage_clearSuccess;

  /// No description provided for @storage_clearError.
  ///
  /// In en, this message translates to:
  /// **'Error clearing cache: {error}'**
  String storage_clearError(String error);

  /// No description provided for @help_title.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get help_title;

  /// No description provided for @help_needHelp.
  ///
  /// In en, this message translates to:
  /// **'Need help?'**
  String get help_needHelp;

  /// No description provided for @help_contactUs.
  ///
  /// In en, this message translates to:
  /// **'Get in touch with our support team'**
  String get help_contactUs;

  /// No description provided for @help_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get help_email;

  /// No description provided for @help_whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get help_whatsapp;

  /// No description provided for @help_emailError.
  ///
  /// In en, this message translates to:
  /// **'Could not open email'**
  String get help_emailError;

  /// No description provided for @help_whatsappError.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp'**
  String get help_whatsappError;

  /// No description provided for @help_faqTitle.
  ///
  /// In en, this message translates to:
  /// **'FREQUENTLY ASKED QUESTIONS'**
  String get help_faqTitle;

  /// No description provided for @faq_q1.
  ///
  /// In en, this message translates to:
  /// **'How do I record a lecture?'**
  String get faq_q1;

  /// No description provided for @faq_a1.
  ///
  /// In en, this message translates to:
  /// **'On the home screen, tap the microphone button (+). Grant microphone permission when prompted and recording will start automatically. Audio is split into 30-second chunks for safe upload.'**
  String get faq_a1;

  /// No description provided for @faq_q2.
  ///
  /// In en, this message translates to:
  /// **'How long does processing take?'**
  String get faq_q2;

  /// No description provided for @faq_a2.
  ///
  /// In en, this message translates to:
  /// **'Depending on the lecture length, processing can take 2 to 10 minutes. You will receive a notification when it\'s ready. Progress can be tracked on the home screen.'**
  String get faq_a2;

  /// No description provided for @faq_q3.
  ///
  /// In en, this message translates to:
  /// **'Can I organize my lectures in folders?'**
  String get faq_q3;

  /// No description provided for @faq_a3.
  ///
  /// In en, this message translates to:
  /// **'Yes! Open the sidebar (drawer) and create directories. You can create sub-directories and organize your lectures hierarchically. Each directory also has its own AI chat.'**
  String get faq_a3;

  /// No description provided for @faq_q4.
  ///
  /// In en, this message translates to:
  /// **'How does the AI chat work?'**
  String get faq_q4;

  /// No description provided for @faq_a4.
  ///
  /// In en, this message translates to:
  /// **'Alepha uses AI (RAG) to answer questions based on your lecture content. You can ask about a specific lecture (Chat tab in study materials), about a directory, or ask global questions using Global Chat.'**
  String get faq_a4;

  /// No description provided for @faq_q5.
  ///
  /// In en, this message translates to:
  /// **'Is my data secure?'**
  String get faq_q5;

  /// No description provided for @faq_a5.
  ///
  /// In en, this message translates to:
  /// **'Yes. Your audio files are stored on secure servers (Google Cloud Storage) and transmitted via HTTPS. Your data is private and not shared.'**
  String get faq_a5;

  /// No description provided for @faq_q6.
  ///
  /// In en, this message translates to:
  /// **'How do I export flashcards to Anki?'**
  String get faq_q6;

  /// No description provided for @faq_a6.
  ///
  /// In en, this message translates to:
  /// **'After the lecture is processed, access the study materials. The generated flashcards can be exported in .apkg format, compatible with Anki.'**
  String get faq_a6;

  /// No description provided for @about_version.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0 (build 1)'**
  String get about_version;

  /// No description provided for @about_description.
  ///
  /// In en, this message translates to:
  /// **'Turn your lectures into study materials with artificial intelligence. Record, transcribe, summarize and study with flashcards, mind maps and AI chat.'**
  String get about_description;

  /// No description provided for @about_terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get about_terms;

  /// No description provided for @about_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get about_privacy;

  /// No description provided for @about_licenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get about_licenses;

  /// No description provided for @about_copyright.
  ///
  /// In en, this message translates to:
  /// **'2024-2026 Alepha. All rights reserved.'**
  String get about_copyright;

  /// No description provided for @onboarding_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboarding_skip;

  /// No description provided for @onboarding_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboarding_next;

  /// No description provided for @onboarding_start.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboarding_start;

  /// No description provided for @onboarding_title1.
  ///
  /// In en, this message translates to:
  /// **'Record your lectures'**
  String get onboarding_title1;

  /// No description provided for @onboarding_desc1.
  ///
  /// In en, this message translates to:
  /// **'Just hit record. Alepha captures the audio from your lecture and automatically sends it for processing.'**
  String get onboarding_desc1;

  /// No description provided for @onboarding_title2.
  ///
  /// In en, this message translates to:
  /// **'AI does the heavy lifting'**
  String get onboarding_title2;

  /// No description provided for @onboarding_desc2.
  ///
  /// In en, this message translates to:
  /// **'Transcription, summary, flashcards, mind map and key points — all generated automatically by artificial intelligence.'**
  String get onboarding_desc2;

  /// No description provided for @onboarding_title3.
  ///
  /// In en, this message translates to:
  /// **'Study for real'**
  String get onboarding_title3;

  /// No description provided for @onboarding_desc3.
  ///
  /// In en, this message translates to:
  /// **'Review with flashcards, ask questions via AI chat and organize your subjects into folders. All in one place.'**
  String get onboarding_desc3;

  /// No description provided for @connectivity_offline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get connectivity_offline;

  /// No description provided for @connectivity_check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get connectivity_check;

  /// No description provided for @recording_title.
  ///
  /// In en, this message translates to:
  /// **'Record Lecture'**
  String get recording_title;

  /// No description provided for @recording_micPermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission required to record'**
  String get recording_micPermission;

  /// No description provided for @recording_webNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Recording not available in the browser. Attach an audio file.'**
  String get recording_webNotAvailable;

  /// No description provided for @recording_startError.
  ///
  /// In en, this message translates to:
  /// **'Error starting recording: {error}'**
  String recording_startError(String error);

  /// No description provided for @recording_fileAccessError.
  ///
  /// In en, this message translates to:
  /// **'Could not access the selected file'**
  String get recording_fileAccessError;

  /// No description provided for @recording_fileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File too large. Maximum: 500 MB'**
  String get recording_fileTooLarge;

  /// No description provided for @recording_fileReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the file in the browser'**
  String get recording_fileReadError;

  /// No description provided for @recording_fileError.
  ///
  /// In en, this message translates to:
  /// **'Error selecting file: {error}'**
  String recording_fileError(String error);

  /// No description provided for @recording_uploadSuccess.
  ///
  /// In en, this message translates to:
  /// **'File sent! Processing started.'**
  String get recording_uploadSuccess;

  /// No description provided for @recording_recordSuccess.
  ///
  /// In en, this message translates to:
  /// **'Lecture sent! Processing started.'**
  String get recording_recordSuccess;

  /// No description provided for @recording_uploadError.
  ///
  /// In en, this message translates to:
  /// **'Upload error: {error}'**
  String recording_uploadError(String error);

  /// No description provided for @recording_submit.
  ///
  /// In en, this message translates to:
  /// **'Submit for processing'**
  String get recording_submit;

  /// No description provided for @recording_removeFile.
  ///
  /// In en, this message translates to:
  /// **'Remove file'**
  String get recording_removeFile;

  /// No description provided for @recording_attachAudio.
  ///
  /// In en, this message translates to:
  /// **'Or attach an audio file'**
  String get recording_attachAudio;

  /// No description provided for @recording_attachAudioShort.
  ///
  /// In en, this message translates to:
  /// **'Attach audio file'**
  String get recording_attachAudioShort;

  /// No description provided for @recording_noDirectories.
  ///
  /// In en, this message translates to:
  /// **'No directories created. Create one in the sidebar.'**
  String get recording_noDirectories;

  /// No description provided for @recording_chooseDirectory.
  ///
  /// In en, this message translates to:
  /// **'Choose Directory'**
  String get recording_chooseDirectory;

  /// No description provided for @recording_noDirectory.
  ///
  /// In en, this message translates to:
  /// **'No directory (general)'**
  String get recording_noDirectory;

  /// No description provided for @recording_saveIn.
  ///
  /// In en, this message translates to:
  /// **'Save in'**
  String get recording_saveIn;

  /// No description provided for @recording_chunkInfo.
  ///
  /// In en, this message translates to:
  /// **'Chunk {current} | {sent} sent'**
  String recording_chunkInfo(String current, String sent);

  /// No description provided for @recording_recordOrAttach.
  ///
  /// In en, this message translates to:
  /// **'Record or attach an audio file'**
  String get recording_recordOrAttach;

  /// No description provided for @recording_uploadingFile.
  ///
  /// In en, this message translates to:
  /// **'Uploading file...'**
  String get recording_uploadingFile;

  /// No description provided for @recording_uploadingRecording.
  ///
  /// In en, this message translates to:
  /// **'Uploading recording...'**
  String get recording_uploadingRecording;

  /// No description provided for @recording_preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing...'**
  String get recording_preparing;

  /// No description provided for @recording_chunksProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total} chunks'**
  String recording_chunksProgress(String current, String total);

  /// No description provided for @recording_doNotClose.
  ///
  /// In en, this message translates to:
  /// **'Do not close the app'**
  String get recording_doNotClose;

  /// No description provided for @study_title.
  ///
  /// In en, this message translates to:
  /// **'Study Materials'**
  String get study_title;

  /// No description provided for @study_downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get study_downloads;

  /// No description provided for @study_downloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get study_downloadPdf;

  /// No description provided for @study_downloadAnki.
  ///
  /// In en, this message translates to:
  /// **'Download Anki (.apkg)'**
  String get study_downloadAnki;

  /// No description provided for @study_openMindMap.
  ///
  /// In en, this message translates to:
  /// **'Open Mind Map (HTML)'**
  String get study_openMindMap;

  /// No description provided for @study_tabSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get study_tabSummary;

  /// No description provided for @study_tabFlashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get study_tabFlashcards;

  /// No description provided for @study_tabMindMap.
  ///
  /// In en, this message translates to:
  /// **'Mind Map'**
  String get study_tabMindMap;

  /// No description provided for @study_tabReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get study_tabReview;

  /// No description provided for @study_tabChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get study_tabChat;

  /// No description provided for @study_noSummary.
  ///
  /// In en, this message translates to:
  /// **'No summary available.'**
  String get study_noSummary;

  /// No description provided for @study_noFlashcards.
  ///
  /// In en, this message translates to:
  /// **'No flashcards available.'**
  String get study_noFlashcards;

  /// No description provided for @study_noMindMap.
  ///
  /// In en, this message translates to:
  /// **'No mind map available.'**
  String get study_noMindMap;

  /// No description provided for @study_noReviewCards.
  ///
  /// In en, this message translates to:
  /// **'No flashcards to review.'**
  String get study_noReviewCards;

  /// No description provided for @study_tapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap to see answer'**
  String get study_tapToReveal;

  /// No description provided for @study_tapToQuestion.
  ///
  /// In en, this message translates to:
  /// **'Tap to see question'**
  String get study_tapToQuestion;

  /// No description provided for @study_question.
  ///
  /// In en, this message translates to:
  /// **'QUESTION'**
  String get study_question;

  /// No description provided for @study_answer.
  ///
  /// In en, this message translates to:
  /// **'ANSWER'**
  String get study_answer;

  /// No description provided for @study_chatPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Ask about your materials'**
  String get study_chatPlaceholder;

  /// No description provided for @study_chatHint.
  ///
  /// In en, this message translates to:
  /// **'The chatbot uses AI to answer based on your lecture content'**
  String get study_chatHint;

  /// No description provided for @study_downloadError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the download link'**
  String get study_downloadError;

  /// No description provided for @study_downloadsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Materials available for download'**
  String get study_downloadsAvailable;

  /// No description provided for @study_mindMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Mind Map'**
  String get study_mindMapTitle;

  /// No description provided for @study_mindMapNote.
  ///
  /// In en, this message translates to:
  /// **'The mind map above is in Mermaid.js format. Visual rendering coming soon.'**
  String get study_mindMapNote;

  /// No description provided for @study_noAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get study_noAnswer;

  /// No description provided for @study_chatAskHint.
  ///
  /// In en, this message translates to:
  /// **'Ask something about the lecture...'**
  String get study_chatAskHint;

  /// No description provided for @study_cardInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval: {days} day(s) | EF: {ef}'**
  String study_cardInterval(String days, String ef);

  /// No description provided for @study_reviewWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get study_reviewWrong;

  /// No description provided for @study_reviewHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get study_reviewHard;

  /// No description provided for @study_reviewGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get study_reviewGood;

  /// No description provided for @study_reviewEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get study_reviewEasy;

  /// No description provided for @directory_newSub.
  ///
  /// In en, this message translates to:
  /// **'New sub-directory'**
  String get directory_newSub;

  /// No description provided for @directory_rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get directory_rename;

  /// No description provided for @directory_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get directory_delete;

  /// No description provided for @directory_loadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading lectures'**
  String get directory_loadError;

  /// No description provided for @directory_empty.
  ///
  /// In en, this message translates to:
  /// **'Empty directory'**
  String get directory_empty;

  /// No description provided for @directory_record.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get directory_record;

  /// No description provided for @directory_renameDlg.
  ///
  /// In en, this message translates to:
  /// **'Rename Directory'**
  String get directory_renameDlg;

  /// No description provided for @directory_deleteDlg.
  ///
  /// In en, this message translates to:
  /// **'Delete Directory'**
  String get directory_deleteDlg;

  /// No description provided for @directory_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get directory_cancel;

  /// No description provided for @directory_create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get directory_create;

  /// No description provided for @subscription_notConfigured.
  ///
  /// In en, this message translates to:
  /// **'Plan not yet configured in Stripe.'**
  String get subscription_notConfigured;

  /// No description provided for @subscription_title.
  ///
  /// In en, this message translates to:
  /// **'Alepha Plans'**
  String get subscription_title;

  /// No description provided for @subscription_currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get subscription_currentPlan;

  /// No description provided for @common_error.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String common_error(String message);

  /// No description provided for @common_google.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get common_google;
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
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
