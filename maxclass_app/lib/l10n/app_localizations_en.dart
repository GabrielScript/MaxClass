// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Alepha';

  @override
  String get login_welcome => 'Welcome back';

  @override
  String get login_subtitle => 'Sign in to continue studying.';

  @override
  String get login_email => 'Email';

  @override
  String get login_emailHint => 'you@email.com';

  @override
  String get login_emailError => 'Enter a valid email';

  @override
  String get login_password => 'Password';

  @override
  String get login_passwordHint => '••••••••';

  @override
  String get login_passwordError => 'Password must be at least 6 characters';

  @override
  String get login_submit => 'Sign in';

  @override
  String get login_orContinueWith => 'or continue with';

  @override
  String get login_noAccount => 'Don\'t have an account? Sign up';

  @override
  String get register_title => 'Create your account';

  @override
  String get register_subtitle => 'Start turning your lectures into knowledge.';

  @override
  String get register_fullName => 'Full name';

  @override
  String get register_fullNameHint => 'Your name';

  @override
  String get register_fullNameEmpty => 'Enter your name';

  @override
  String get register_fullNameShort => 'Name must be at least 2 characters';

  @override
  String get register_emailError => 'Enter a valid email';

  @override
  String get register_emailFormat => 'Invalid email format';

  @override
  String get register_passwordHint => 'Minimum 8 characters';

  @override
  String get register_passwordEmpty => 'Enter a password';

  @override
  String get register_passwordShort => 'Password must be at least 8 characters';

  @override
  String get register_passwordUppercase =>
      'Password must contain at least one uppercase letter';

  @override
  String get register_passwordNumber =>
      'Password must contain at least one number';

  @override
  String get register_confirmPassword => 'Confirm password';

  @override
  String get register_confirmPasswordHint => 'Repeat your password';

  @override
  String get register_confirmPasswordEmpty => 'Confirm your password';

  @override
  String get register_confirmPasswordMismatch => 'Passwords do not match';

  @override
  String get register_submit => 'Create account';

  @override
  String get register_success => 'Account created successfully! Sign in.';

  @override
  String get register_hasAccount => 'Already have an account? Sign in';

  @override
  String get home_title => 'My Lectures';

  @override
  String get home_loadError => 'Failed to load sessions';

  @override
  String get home_retry => 'Try again';

  @override
  String get home_empty => 'No lectures recorded yet';

  @override
  String get home_emptyHint => 'Tap the + button to record your first lecture';

  @override
  String get home_untitled => 'Untitled session';

  @override
  String get home_deleteTitle => 'Delete session';

  @override
  String home_deleteConfirm(String title) {
    return 'Are you sure you want to delete \"$title\"? This action cannot be undone.';
  }

  @override
  String get home_cancel => 'Cancel';

  @override
  String get home_delete => 'Delete';

  @override
  String get home_deleted => 'Session deleted';

  @override
  String home_deleteError(String error) {
    return 'Error deleting: $error';
  }

  @override
  String get home_open => 'Open';

  @override
  String get home_processingError => 'Processing error';

  @override
  String get home_chatGlobal => 'Global Chat';

  @override
  String get nav_home => 'Home';

  @override
  String get nav_record => 'Record';

  @override
  String get nav_plans => 'Plans';

  @override
  String get nav_profile => 'Profile';

  @override
  String get profile_title => 'Profile';

  @override
  String get profile_userFallback => 'User';

  @override
  String get profile_appearance => 'Appearance';

  @override
  String get profile_themeDark => 'Dark theme';

  @override
  String get profile_themeLight => 'Light theme';

  @override
  String get profile_managePlan => 'Manage Plan';

  @override
  String get profile_managePlanSub => 'View and change your subscription';

  @override
  String get profile_notifications => 'Notifications';

  @override
  String get profile_notificationsSub => 'Coming soon';

  @override
  String get profile_notificationsComingSoon =>
      'Notification settings will be available soon.';

  @override
  String get profile_storage => 'Storage';

  @override
  String get profile_storageSub => 'Cache and offline data';

  @override
  String get profile_help => 'Help & Support';

  @override
  String get profile_helpSub => 'FAQ, contact and feedback';

  @override
  String get profile_about => 'About';

  @override
  String get profile_aboutVersion => 'Alepha v1.0.0';

  @override
  String get profile_logout => 'Sign out';

  @override
  String get storage_title => 'Storage';

  @override
  String get storage_cacheLabel => 'Cache and temporary files';

  @override
  String get storage_calculating => 'Calculating...';

  @override
  String get storage_info =>
      'Clearing cache removes temporary files and unsent audio chunks. Your processed lecture data will not be affected.';

  @override
  String get storage_clearButton => 'Clear Cache';

  @override
  String get storage_clearing => 'Clearing...';

  @override
  String get storage_clearSuccess => 'Cache cleared successfully';

  @override
  String storage_clearError(String error) {
    return 'Error clearing cache: $error';
  }

  @override
  String get help_title => 'Help & Support';

  @override
  String get help_needHelp => 'Need help?';

  @override
  String get help_contactUs => 'Get in touch with our support team';

  @override
  String get help_email => 'Email';

  @override
  String get help_whatsapp => 'WhatsApp';

  @override
  String get help_emailError => 'Could not open email';

  @override
  String get help_whatsappError => 'Could not open WhatsApp';

  @override
  String get help_faqTitle => 'FREQUENTLY ASKED QUESTIONS';

  @override
  String get faq_q1 => 'How do I record a lecture?';

  @override
  String get faq_a1 =>
      'On the home screen, tap the microphone button (+). Grant microphone permission when prompted and recording will start automatically. Audio is split into 30-second chunks for safe upload.';

  @override
  String get faq_q2 => 'How long does processing take?';

  @override
  String get faq_a2 =>
      'Depending on the lecture length, processing can take 2 to 10 minutes. You will receive a notification when it\'s ready. Progress can be tracked on the home screen.';

  @override
  String get faq_q3 => 'Can I organize my lectures in folders?';

  @override
  String get faq_a3 =>
      'Yes! Open the sidebar (drawer) and create directories. You can create sub-directories and organize your lectures hierarchically. Each directory also has its own AI chat.';

  @override
  String get faq_q4 => 'How does the AI chat work?';

  @override
  String get faq_a4 =>
      'Alepha uses AI (RAG) to answer questions based on your lecture content. You can ask about a specific lecture (Chat tab in study materials), about a directory, or ask global questions using Global Chat.';

  @override
  String get faq_q5 => 'Is my data secure?';

  @override
  String get faq_a5 =>
      'Yes. Your audio files are stored on secure servers (Google Cloud Storage) and transmitted via HTTPS. Your data is private and not shared.';

  @override
  String get faq_q6 => 'How do I export flashcards to Anki?';

  @override
  String get faq_a6 =>
      'After the lecture is processed, access the study materials. The generated flashcards can be exported in .apkg format, compatible with Anki.';

  @override
  String get about_version => 'Version 1.0.0 (build 1)';

  @override
  String get about_description =>
      'Turn your lectures into study materials with artificial intelligence. Record, transcribe, summarize and study with flashcards, mind maps and AI chat.';

  @override
  String get about_terms => 'Terms of Use';

  @override
  String get about_privacy => 'Privacy Policy';

  @override
  String get about_licenses => 'Open Source Licenses';

  @override
  String get about_copyright => '2024-2026 Alepha. All rights reserved.';

  @override
  String get onboarding_skip => 'Skip';

  @override
  String get onboarding_next => 'Next';

  @override
  String get onboarding_start => 'Get started';

  @override
  String get onboarding_title1 => 'Record your lectures';

  @override
  String get onboarding_desc1 =>
      'Just hit record. Alepha captures the audio from your lecture and automatically sends it for processing.';

  @override
  String get onboarding_title2 => 'AI does the heavy lifting';

  @override
  String get onboarding_desc2 =>
      'Transcription, summary, flashcards, mind map and key points — all generated automatically by artificial intelligence.';

  @override
  String get onboarding_title3 => 'Study for real';

  @override
  String get onboarding_desc3 =>
      'Review with flashcards, ask questions via AI chat and organize your subjects into folders. All in one place.';

  @override
  String get connectivity_offline => 'No internet connection';

  @override
  String get connectivity_check => 'Check';

  @override
  String get recording_title => 'Record Lecture';

  @override
  String get recording_micPermission =>
      'Microphone permission required to record';

  @override
  String get recording_webNotAvailable =>
      'Recording not available in the browser. Attach an audio file.';

  @override
  String recording_startError(String error) {
    return 'Error starting recording: $error';
  }

  @override
  String get recording_fileAccessError => 'Could not access the selected file';

  @override
  String get recording_fileTooLarge => 'File too large. Maximum: 500 MB';

  @override
  String get recording_fileReadError =>
      'Could not read the file in the browser';

  @override
  String recording_fileError(String error) {
    return 'Error selecting file: $error';
  }

  @override
  String get recording_uploadSuccess => 'File sent! Processing started.';

  @override
  String get recording_recordSuccess => 'Lecture sent! Processing started.';

  @override
  String recording_uploadError(String error) {
    return 'Upload error: $error';
  }

  @override
  String get recording_submit => 'Submit for processing';

  @override
  String get recording_removeFile => 'Remove file';

  @override
  String get recording_attachAudio => 'Or attach an audio file';

  @override
  String get recording_attachAudioShort => 'Attach audio file';

  @override
  String get recording_noDirectories =>
      'No directories created. Create one in the sidebar.';

  @override
  String get recording_chooseDirectory => 'Choose Directory';

  @override
  String get recording_noDirectory => 'No directory (general)';

  @override
  String get recording_saveIn => 'Save in';

  @override
  String recording_chunkInfo(String current, String sent) {
    return 'Chunk $current | $sent sent';
  }

  @override
  String get recording_recordOrAttach => 'Record or attach an audio file';

  @override
  String get recording_uploadingFile => 'Uploading file...';

  @override
  String get recording_uploadingRecording => 'Uploading recording...';

  @override
  String get recording_preparing => 'Preparing...';

  @override
  String recording_chunksProgress(String current, String total) {
    return '$current / $total chunks';
  }

  @override
  String get recording_doNotClose => 'Do not close the app';

  @override
  String get study_title => 'Study Materials';

  @override
  String get study_downloads => 'Downloads';

  @override
  String get study_downloadPdf => 'Download PDF';

  @override
  String get study_downloadAnki => 'Download Anki (.apkg)';

  @override
  String get study_openMindMap => 'Open Mind Map (HTML)';

  @override
  String get study_tabSummary => 'Summary';

  @override
  String get study_tabFlashcards => 'Flashcards';

  @override
  String get study_tabMindMap => 'Mind Map';

  @override
  String get study_tabReview => 'Review';

  @override
  String get study_tabChat => 'Chat';

  @override
  String get study_noSummary => 'No summary available.';

  @override
  String get study_noFlashcards => 'No flashcards available.';

  @override
  String get study_noMindMap => 'No mind map available.';

  @override
  String get study_noReviewCards => 'No flashcards to review.';

  @override
  String get study_tapToReveal => 'Tap to see answer';

  @override
  String get study_tapToQuestion => 'Tap to see question';

  @override
  String get study_question => 'QUESTION';

  @override
  String get study_answer => 'ANSWER';

  @override
  String get study_chatPlaceholder => 'Ask about your materials';

  @override
  String get study_chatHint =>
      'The chatbot uses AI to answer based on your lecture content';

  @override
  String get study_downloadError => 'Could not open the download link';

  @override
  String get study_downloadsAvailable => 'Materials available for download';

  @override
  String get study_mindMapTitle => 'Mind Map';

  @override
  String get study_mindMapNote =>
      'The mind map above is in Mermaid.js format. Visual rendering coming soon.';

  @override
  String get study_noAnswer => 'No answer';

  @override
  String get study_chatAskHint => 'Ask something about the lecture...';

  @override
  String study_cardInterval(String days, String ef) {
    return 'Interval: $days day(s) | EF: $ef';
  }

  @override
  String get study_reviewWrong => 'Wrong';

  @override
  String get study_reviewHard => 'Hard';

  @override
  String get study_reviewGood => 'Good';

  @override
  String get study_reviewEasy => 'Easy';

  @override
  String get directory_newSub => 'New sub-directory';

  @override
  String get directory_rename => 'Rename';

  @override
  String get directory_delete => 'Delete';

  @override
  String get directory_loadError => 'Error loading lectures';

  @override
  String get directory_empty => 'Empty directory';

  @override
  String get directory_record => 'Record';

  @override
  String get directory_renameDlg => 'Rename Directory';

  @override
  String get directory_deleteDlg => 'Delete Directory';

  @override
  String get directory_cancel => 'Cancel';

  @override
  String get directory_create => 'Create';

  @override
  String get subscription_notConfigured => 'Plan not yet configured in Stripe.';

  @override
  String get subscription_title => 'Alepha Plans';

  @override
  String get subscription_currentPlan => 'Current plan';

  @override
  String common_error(String message) {
    return 'Error: $message';
  }

  @override
  String get common_google => 'Google';
}
