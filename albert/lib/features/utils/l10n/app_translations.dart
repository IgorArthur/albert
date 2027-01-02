import 'package:get/get.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': _en,
        'pt_BR': _pt,
      };
}

// ── English ────────────────────────────────────────────────────────────────

const Map<String, String> _en = {
  // ── Login ─────────────────────────────────────────────────────────────────
  'login_welcome': 'Welcome to Albert',
  'login_subtitle':
      'Your personal strength coach. Plan routines, log sets, and track real progress.',
  'login_continue_google': 'Continue with Google',
  'login_or': 'or',
  'login_continue_without': 'Continue without login',
  'login_guest_modal_title': 'Continue without signing in?',
  'login_guest_modal_body':
      'Without signing in, you won\'t be able to ask Coach Albert custom questions, get tailored adaptations for sports or injuries, or back up your progress. Sign in with Google for the full experience.',
  'login_guest_proceed': 'Continue without account',
  'login_loading': 'Signing in...',
  'logout_loading': 'Signing out...',
  'login_sync_title': 'Cloud data found',
  'login_sync_body':
      'We found existing data in your Google account alongside workouts created on this device. How would you like to proceed?',
  'login_sync_use_cloud': 'Use cloud workouts',
  'login_sync_use_cloud_sub':
      'Load @cloudCount cloud workout(s) and replace this device\'s data.',
  'login_sync_use_local': 'Keep device workouts',
  'login_sync_use_local_sub':
      'Save @localCount device workout(s) to your Google account.',
  'login_sync_applying': 'Syncing your workouts...',

  // ── Home ──────────────────────────────────────────────────────────────────
  'home_welcome_back': 'WELCOME BACK',
  'home_subtitle': "Let's lift, athlete.",
  'home_subtitle_named': "Let's train, @name.",
  'home_body': 'Albert is ready to coach your next set.',
  'home_your_routines': 'Your routines',
  'home_see_all': 'See all',
  'home_start_now': 'Start now',
  'home_ask': 'Ask Coach',
  'home_coach_albert': 'Coach Albert',
  'home_level': 'Level',
  'home_day_streak': '@count day streak',
  'home_sessions_logged': '@count sessions logged',
  'home_exercises': '@count exercises',

  // ── Navigation Bar ────────────────────────────────────────────────────────
  'nav_home': 'Home',
  'nav_workouts': 'Workouts',
  'nav_progress': 'Progress',
  'nav_profile': 'Profile',

  // ── Workouts ──────────────────────────────────────────────────────────────
  'workouts_library': 'LIBRARY',
  'workouts_title': 'Workouts',
  'workouts_subtitle': 'Pick a routine or build a new one.',
  'workouts_empty': 'No workouts added yet.',
  'workouts_build_new': 'Build new routine',
  'workouts_build_first': 'Create first routine',
  'workouts_empty_home_sub':
      'Build your starter training split to begin logging sets.',
  'workouts_start_session': 'Start session',
  'workouts_new_routine': 'New routine',
  'workouts_edit_routine': 'Edit routine',
  'workouts_save_routine': 'Save routine',
  'workouts_save_changes': 'Save changes',
  'workouts_name': 'Name',
  'workouts_icon': 'Icon',
  'workouts_exercises': 'Exercises',
  'workouts_add': 'Add exercise',
  'workouts_name_hint': 'e.g. Upper body burner',
  'workouts_exercise_hint': 'Exercise name',
  'workouts_sets': 'Sets',
  'workouts_reps': 'Reps',
  'workouts_tile_summary': '@sets sets · @reps reps · @weight @unit',
  'workouts_delete_title': 'Delete routine?',
  'workouts_delete_body': 'Are you sure you want to delete "@name"?',
  'workouts_cancel': 'Cancel',
  'workouts_delete': 'Delete',
  'workouts_deleted_title': 'Routine deleted',
  'workouts_deleted_body': '"@name" has been deleted.',
  'workouts_session_title': 'Workout session',
  'workouts_session_body': 'Session "@name" started.',
  'workouts_exercises_sets': '@exercises exercises · ~@sets sets',
  'workouts_validation_error': 'Validation error',
  'workouts_validation_name': 'Please enter a routine name.',
  'workouts_validation_one_exercise': 'Please add at least one exercise.',
  'workouts_validation_exercise_name':
      'Please enter a name for exercise @index.',
  'workouts_validation_sets': 'Sets for "@name" must be greater than 0.',
  'workouts_validation_reps': 'Reps for "@name" must be greater than 0.',
  'workouts_validation_weight': 'Weight for "@name" cannot be negative.',
  'workouts_remote_save_error_title': 'Saved locally',
  'workouts_remote_save_error':
      'Could not save changes to your Google account. Saved on this device.',

  // ── Progress ──────────────────────────────────────────────────────────────
  'progress_overline': 'STATS',
  'progress_title': 'Progress',
  'progress_subtitle': 'Your training, tracked.',
  'progress_lifter_level': 'Lifter level',
  'progress_xp': '@xp XP',
  'progress_xp_to_next': '@xp XP to level @level',
  'progress_streak_label': 'Streak',
  'progress_sessions_label': 'Sessions',
  'progress_total_sets_label': 'Total sets',
  'progress_volume_label': 'Volume (kg)',
  'progress_last_14_days': 'Last 14 days',
  'progress_sets_by_day': 'Sets by day',
  'progress_all_sessions': 'All sessions',
  'progress_coming_soon': 'More details coming soon...',
  'progress_apply_range': 'Apply period',
  'progress_empty_title': 'No workouts logged yet',
  'progress_empty_sub':
      'Complete your first session to track consistency, volume, and XP.',
  'progress_empty_cta': 'Start first workout',

  // ── Session & Common ──────────────────────────────────────────────────────
  'common_undo': 'Undo',
  'session_in_session': 'IN SESSION',
  'session_finish': 'Finish session',
  'session_finish_title': 'Finish session?',
  'session_finish_body': 'Your progress will be saved.',
  'session_restore_title': 'Resume session?',
  'session_restore_body':
      'Your "@name" session was interrupted. Do you want to continue where you left off?',
  'session_restore_resume': 'Resume session',
  'session_restore_discard': 'Discard',
  'session_active_block_title': 'Session already active',
  'session_active_block_body':
      'You already have an active "@name" session. Finish or discard it before starting a new one.',
  'session_confirm': 'Finish session',
  'session_cancel': 'Cancel',
  'session_quit': 'Quit session',
  'session_discard': 'Discard',
  'session_discard_title': 'Discard active session?',
  'session_discard_body':
      'Your checked exercises in this session will not be saved.',
  'session_discarded_toast': 'Workout session discarded.',

  // ── Biset ─────────────────────────────────────────────────────────────────
  'biset_badge': 'Biset',
  'biset_hint': 'Tap the link icon on a card to pair exercises as a biset.',
  'biset_pick_title': 'Pick the pair',
  'biset_pick_body': 'Tap any exercise below to link it as a biset.',
  'biset_cancel': 'Cancel',
  'session_start_title': 'Start @name?',
  'session_start_body':
      '@count exercises queued. Once you start, Albert begins the timer and your session duration will be tracked until you finish.',
  'session_timer_note': 'Time counting starts on confirm.',
  'session_start_btn': 'Start session',

  // ── Profile ───────────────────────────────────────────────────────────────
  'profile_tab_account': 'Account',
  'profile_tab_settings': 'Settings',
  'profile_overline': 'PROFILE',
  'profile_title': 'Your account',
  'profile_subtitle': 'Tune Albert to fit you.',
  'profile_edit_profile': 'Edit profile',
  'profile_name': 'Name',
  'profile_name_hint': 'Athlete',
  'profile_avatar': 'Avatar',
  'profile_save_profile': 'Save profile',
  'profile_saved_title': 'Profile saved',
  'profile_saved_body': 'Your profile has been updated.',
  'profile_account': 'Account',
  'profile_email': 'Email',
  'profile_email_hint': 'you@example.com',
  'profile_save_email': 'Save email',
  'profile_email_saved_title': 'Account saved',
  'profile_email_saved_body': 'Your email has been updated.',
  'profile_local_data': 'Albert stores data locally on this device.',
  'profile_body_stats': 'Body stats',
  'profile_height_cm': 'Height (cm)',
  'profile_height_in': 'Height (in)',
  'profile_weight_kg': 'Weight (kg)',
  'profile_weight_lb': 'Weight (lb)',
  'profile_save_body': 'Save body stats',
  'profile_save_body_info': 'Save body info',
  'profile_birthday_overline': 'Birthday',
  'profile_dob_label': 'Date of birth',
  'profile_dob_placeholder': 'mm/dd/yyyy',
  'profile_age_label': 'Age',
  'profile_body_saved_title': 'Body stats saved',
  'profile_body_saved_body': 'Your stats have been updated.',
  'profile_units': 'Units',
  'profile_metric': 'Metric (kg / cm)',
  'profile_imperial': 'Imperial (lb / in)',
  'profile_text_size': 'Text size',
  'profile_compact': 'Compact',
  'profile_standard': 'Standard',
  'profile_better_viz': 'Large',
  'profile_language': 'Language',
  'profile_notifications': 'Notifications',
  'profile_workout_reminders': 'Workout reminders',
  'profile_workout_reminders_sub': 'Nudge me on training days.',
  'profile_streak_alerts': 'Streak alerts',
  'profile_streak_alerts_sub': "Don't let the streak die.",
  'profile_albert_tips': 'Albert tips',
  'profile_albert_tips_sub': 'Occasional coaching insights.',
  'profile_reset': 'Reset',
  'profile_reset_settings': 'Reset settings',
  'profile_reset_title': 'Reset settings?',
  'profile_reset_body':
      'This will restore all settings to their defaults. Are you sure?',
  'profile_reset_confirm': 'Reset settings',
  'profile_reset_cancel': 'Cancel',
  'profile_reset_done_title': 'Settings reset',
  'profile_reset_done_body': 'All settings have been restored to defaults.',
  'profile_sign_out': 'Sign out',
  'profile_sign_out_title': 'Sign out?',
  'profile_sign_out_body': 'Are you sure you want to sign out?',
  'profile_sign_out_confirm': 'Sign out',
  // Level / streak labels (used in profile summary card)
  'profile_level_label': 'Lvl @level',
  'profile_streak_label': '@days d streak',
  'profile_xp_label': '@xp/@max XP',
  'profile_no_email': 'No email set',
  'progress_total_time_label': 'Total time',

  // ── Coach Suggest Sheet ──────────────────────────────────────────────────
  'coach_header_overline': 'PERSONAL COACH',
  'coach_usage_tooltip': 'Usage limit',
  'coach_back_a11y': 'Back',
  'coach_send_a11y': 'Send message',
  'coach_usage_title': 'Coach usage',
  'coach_usage_unlimited': 'Unlimited (dev)',
  'coach_usage_remaining': '@remaining of @total questions remaining',
  'coach_usage_no_limit': 'No usage limit applied.',
  'coach_usage_resets_in': 'Resets in @hours hour(s).',
  'coach_usage_timer_hint': 'Timer starts on your first question.',
  'coach_limit_reached_msg':
      'Coach Albert weekly question limit reached. Resets in @hours hour(s).',
  'coach_signin_title': 'Sign in required',
  'coach_signin_body':
      'Sign in with Google to chat 1-on-1 with Coach Albert and get tailored workout plans.',
  'coach_signin_btn': 'Sign in',
  'coach_empty_prompt':
      'Ask me about your next workout, exercise form, or load progression.',
  'coach_input_hint': 'Ask Coach Albert...',
  'coach_input_signin_hint': 'Sign in to message Coach Albert...',
  'coach_see_suggestion': 'View workout suggestion',
  'coach_routine_default_name': 'Coach routine',
  'coach_routine_update_info':
      'Saving will update your existing "@name" routine.',
  'coach_routine_create_info': 'Saving will create a new workout routine.',
  'coach_routine_accept': 'Save routine',
  'coach_suggest_btn': 'Suggest',
  'coach_suggest_sheet_title': 'What should Albert suggest?',
  'coach_suggest_sheet_sub':
      'Pick a quick coaching action tailored to your training history.',
  'coach_suggest_free_badge': 'Free',
  'coach_suggest_next_title': 'Next workout suggestion',
  'coach_suggest_next_sub':
      'Pick the best routine for today with set & load targets.',
  'coach_suggest_starter_title': 'Build my starter workout',
  'coach_suggest_starter_sub':
      'Generate a tailored first workout based on your goal.',
  'coach_suggest_library_title': 'Review my workout library',
  'coach_suggest_library_sub':
      'Audit split balance, weekly volume, and exercise order.',
  'coach_suggest_adapt_title': 'Adapt for pain or equipment',
  'coach_suggest_adapt_sub':
      'Get joint-safe exercise swaps or busy-gym alternatives.',
  'coach_suggest_warmup_title': 'Warm-up for my next workout',
  'coach_suggest_warmup_sub':
      'Joint mobility + feeder sets for your upcoming session.',
  'coach_error_offline':
      'No internet connection. Check your network and try again.',
  'coach_error_generic':
      'Coach Albert could not reply right now. Please try again.',
  'coach_retry_btn': 'Try again',

  // ── Health & AI Disclaimer ───────────────────────────────────────────────
  'disclaimer_section_overline': 'Health & AI notice',
  'disclaimer_settings_summary':
      'Albert is an educational and self-tracking fitness tool and does not replace certified professionals.',
  'disclaimer_read_btn': 'Health & AI disclaimer',
  'disclaimer_learn_more': 'Read full notice',
  'disclaimer_onboarding_ack':
      'I understand Albert provides educational training guidance and does not replace a certified coach, nutritionist, or physician.',
  'disclaimer_skip_note':
      'Note: Albert provides educational tools and does not replace a certified coach or doctor.',
  'disclaimer_coach_footer':
      'Educational coaching guidance — does not replace a certified coach or doctor.',
  'disclaimer_routine_modal':
      'Educational suggestion — adjust loads to your level and consult a professional if you feel pain.',
  'disclaimer_modal_title': 'Health & AI disclaimer',
  'disclaimer_modal_p1_title': 'Educational coaching tool',
  'disclaimer_modal_p1_body':
      'Albert helps you organize workouts and understand training concepts. It does not replace individualized supervision by a certified Physical Education professional or strength coach.',
  'disclaimer_modal_p2_title': 'Medical clearance & joint pain',
  'disclaimer_modal_p2_body':
      'Make sure you are medically cleared before exercising. Stop immediately if you feel sharp, radiating, or persistent pain and consult a physician, orthopedist, or physiotherapist.',
  'disclaimer_modal_p3_title': 'Nutrition & AI limitations',
  'disclaimer_modal_p3_body':
      'Nutrition notes are general educational baselines — consult a registered nutritionist for personalized diets. Coach Albert uses AI, which may occasionally make mistakes.',
  'disclaimer_modal_close': 'Got it',

  // ── Coach Report (Play Store AI Policy) ──────────────────────────────────
  'coach_report_btn': 'Report',
  'coach_report_title': 'Report response',
  'coach_report_sub':
      'Help us improve Coach Albert by flagging inaccurate or unsafe content.',
  'coach_report_reason_unsafe': 'Inaccurate or unsafe advice',
  'coach_report_reason_inappropriate': 'Inappropriate content',
  'coach_report_reason_other': 'Other',
  'coach_report_note_hint': 'Optional details...',
  'coach_report_submit': 'Send report',
  'coach_report_success': 'Thank you — report submitted.',
  'coach_report_error': 'Could not submit report. Please try again.',

  // ── Navigation, Login & Home extras ──────────────────────────────────────
  'nav_coach': 'Coach',
  'login_google_error': 'Failed to sign in with Google. Please try again.',
  'home_no_routine': 'No routine',

  // ── Profile & Account Deletion extras ────────────────────────────────────
  'profile_tab_body': 'Body',
  'profile_edit': 'Edit',
  'profile_save': 'Save',
  'profile_google_autofill':
      'Auto-filled from your Google account. Tap Edit to override.',
  'profile_connected_google': 'Connected with Google',
  'profile_syncs_auto': 'Your profile info syncs automatically.',
  'profile_signin_autosync': 'Sign in for auto-sync',
  'profile_signin_autosync_sub':
      'Connect Google to fetch your name and avatar automatically — and unlock Coach Albert.',
  'profile_preferences_overline': 'Preferences',
  'profile_units_label': 'Units',
  'profile_app_theme': 'App theme',
  'profile_theme_light': 'Light',
  'profile_theme_dark': 'Dark',
  'profile_theme_system': 'System',
  'profile_danger_zone': 'Danger zone',
  'profile_delete_account_btn': 'Delete account & data',
  'profile_delete_account_title': 'Delete account & data?',
  'profile_delete_account_body':
      'This will permanently delete your Google-linked Albert account, workouts, session history, progress stats, and Coach chat history from the cloud and this device. This action cannot be undone.',
  'profile_delete_account_confirm': 'Delete permanently',
  'profile_delete_account_loading': 'Deleting account...',
  'profile_delete_account_error':
      'Could not delete account. Please sign in again and retry.',

  // ── Workouts, Active Session & Progress extras ───────────────────────────
  'workouts_logged_history': 'Logged workouts history',
  'workouts_no_logged': 'No workouts logged yet.',
  'workouts_remove_ex_title': 'Remove exercise?',
  'workouts_remove_ex_body': 'Are you sure you want to remove "@name"?',
  'workouts_remove_btn': 'Remove',
  'session_exercise_fallback': 'Exercise @index',
  'progress_sets_count': '@count sets',
  'progress_custom_filter': 'Custom',
  'progress_no_sessions': 'No workout sessions recorded yet.',
  'progress_session_fallback': 'Workout session',
  'progress_date_at_time': '@date at @time',
  'progress_active_badge': 'Active',
  'progress_card_sets': 'Sets',
  'progress_card_time': 'Time',

  // ── Onboarding ───────────────────────────────────────────────────────────
  'ob_step_counter': 'Step @current of @total',
  'ob_guest_ready_title': 'Your starter workout is ready!',
  'ob_guest_ready_sub':
      'We built a starter workout plan based on your preferences.',
  'ob_guest_ready_reminder':
      'Reminder: sign in anytime to ask Coach Albert custom questions and sync your progress.',
  'ob_continue_home': 'Continue to home',
  'ob_signin_now': 'Sign in now',
  'ob_generating_title': 'Building your custom workout...',
  'ob_generating_sub':
      'Coach Albert is tailoring a plan for your goals, schedule, and needs.',
  'ob_skip_btn': 'Skip',
  'ob_skip_title': 'Skip personalization?',
  'ob_skip_body':
      'If you skip, Coach Albert won\'t be able to build a workout tailored specifically to your goals, schedule, and physical needs.',
  'ob_skip_create_own': 'Create my own workout',
  'ob_skip_continue': 'Continue setup',
  'ob_btn_get_started': 'Get started',
  'ob_btn_continue': 'Continue',
  'ob_btn_finish': 'Finish setup',
  'ob_lang_title': 'Choose your language',
  'ob_lang_sub': 'You can change this anytime in your profile.',
  'ob_lang_continue': 'Continue',
  'ob_welcome_title': 'Welcome to Albert',
  'ob_welcome_sub':
      'Let\'s set up your training profile in under a minute so Coach Albert can tailor workouts to your goals and needs.',
  'ob_goal_title': 'What is your main goal?',
  'ob_goal_sub': 'Coach Albert uses this to tailor your workouts.',
  'ob_sport_label': 'Select your sport',
  'ob_level_title': 'Experience level',
  'ob_level_sub': 'How familiar are you with resistance training?',
  'ob_schedule_title': 'Schedule & equipment',
  'ob_days_per_week': 'Days per week: @days',
  'ob_session_duration': 'Session duration: @mins min',
  'ob_mins_chip': '@mins min',
  'ob_limits_title': 'Any injuries or limitations?',
  'ob_limits_sub': 'We will keep these in mind when suggesting exercises.',
  'ob_limits_note_label': 'Notes for Coach Albert (optional)',
  'ob_limits_hint': 'Optional details (e.g. avoid deep knee flexion)...',
  'ob_goal_lose_weight': 'Lose weight',
  'ob_goal_gain_muscle': 'Gain muscle mass',
  'ob_goal_strength': 'Strength',
  'ob_goal_sport': 'Sport preparation',
  'ob_goal_general': 'General fitness',
  'ob_sport_running': 'Running',
  'ob_sport_cycling': 'Cycling',
  'ob_sport_swimming': 'Swimming',
  'ob_sport_football': 'Football/soccer',
  'ob_sport_basketball': 'Basketball',
  'ob_sport_tennis': 'Tennis/padel',
  'ob_sport_martial': 'Martial arts/boxing',
  'ob_sport_crossfit': 'CrossFit',
  'ob_sport_climbing': 'Climbing',
  'ob_sport_other': 'Other',
  'ob_level_beginner': 'Beginner',
  'ob_level_intermediate': 'Intermediate',
  'ob_level_advanced': 'Advanced',
  'ob_place_gym': 'Full gym',
  'ob_place_home': 'Home (dumbbells/bands)',
  'ob_place_bodyweight': 'Bodyweight',
  'ob_limit_none': 'None',
  'ob_limit_knee': 'Knee',
  'ob_limit_back': 'Lower back',
  'ob_limit_shoulder': 'Shoulder',
  'ob_limit_wrist': 'Wrist/elbow',
  'ob_limit_mobility': 'Mobility/wheelchair',

  // ── Onboarding Basic Profile & Choice Gate ──────────────────────────────
  'onboarding_profile_title': 'Tell us about you',
  'onboarding_profile_subtitle':
      'Used to adapt training volume and loads safely.',
  'onboarding_profile_subtitle_google':
      'We got your name from Google. Add the details below to personalize your training safely.',
  'onboarding_edit_name': 'Edit',
  'onboarding_field_name': 'Name',
  'onboarding_field_birthdate': 'Birthdate',
  'onboarding_birthdate_hint': 'MM/DD/YYYY',
  'onboarding_field_height': 'Height',
  'onboarding_field_weight': 'Weight',
  'onboarding_field_height_optional': 'Height (optional)',
  'onboarding_field_weight_optional': 'Weight (optional)',
  'onboarding_units_metric': 'cm / kg',
  'onboarding_units_imperial': 'in / lb',
  'onboarding_continue_cta': 'Continue',
  'onboarding_error_name': 'Enter your name',
  'onboarding_error_birthdate': 'Enter a valid birthdate (minimum 12 years old)',
  'onboarding_error_height': 'Enter a valid height',
  'onboarding_error_weight': 'Enter a valid weight',
  'onboarding_choice_title': 'Want Albert to build your workout plan?',
  'onboarding_choice_subtitle':
      'Answer 4 quick questions and get a plan tailored to your age, goal, and schedule.',
  'onboarding_choice_recommended': 'Recommended',
  'onboarding_choice_build_title': 'Yes, build my plan',
  'onboarding_choice_build_desc':
      'Guided setup tailored to your profile (~1 min).',
  'onboarding_choice_manual_title': "No, I'll create my own",
  'onboarding_choice_manual_desc':
      'Go straight to the app and build routines manually.',
  'onboarding_choice_continue': 'Continue',
  'onboarding_disclaimer_checkbox':
      'I confirm I am fit for physical exercise and accept the health terms.',
  'onboarding_disclaimer_cta': 'Confirm and continue',
  'onboarding_plan_ready_title': 'Your plan is ready',
  'onboarding_plan_ready_cta': 'Go to workouts',

  // ── Muscle Groups & Bilingual Exercise Catalog ──────────────────────────
  'muscle_group_chest': 'Chest',
  'muscle_group_back': 'Back',
  'muscle_group_legs': 'Legs',
  'muscle_group_shoulders': 'Shoulders',
  'muscle_group_arms': 'Arms',
  'muscle_group_core': 'Core',
  'muscle_group_glutes': 'Glutes',
  'muscle_group_cardio': 'Cardio',
  'workout_select_muscle_group': 'Select muscle group',
  'workout_muscle_group_label': 'Muscle group',
  'workout_exercise_label': 'Exercise',
  'workout_search_pick_group_hint': 'Pick a muscle group to filter catalog',
  'workout_search_in_group_hint': 'Search @group exercises...',
  'workout_search_exercise_hint': 'Search exercise in English or Portuguese',
  'workout_add_custom_exercise': 'Add "@name" as custom exercise',
  'workout_add_exercise_btn': 'Add exercise',
  'workout_custom_exercise_title': 'No demonstration images or videos',
  'workout_custom_exercise_notice':
      "Custom exercises don't have a visual guide. You can switch to a catalog exercise anytime.",
  'workout_equipment_label': 'Equipment (optional)',
  'workout_select_equipment': 'Select equipment',
  'equipment_none': 'None / Any',
  'equipment_barbell': 'Barbell',
  'equipment_dumbbell': 'Dumbbell',
  'equipment_cable': 'Cable',
  'equipment_machine': 'Machine',
  'equipment_bodyweight': 'Bodyweight',
  'equipment_other': 'Other',
  'workout_media_btn_tooltip': 'Exercise demo',
  'workout_media_coming_soon_title': 'Media guide coming soon',
  'workout_media_coming_soon_body':
      'Images and videos for @name will be added in a future update.',
  // ── Guided App Tour ───────────────────────────────────────────────────────
  'tour_step_home_title': 'Start your workout',
  'tour_step_home_body':
      'Start your next routine in one tap — or create your first one when ready.',
  'tour_step_workouts_title': 'Your routines',
  'tour_step_workouts_body':
      'Build routines by muscle group, search bilingual exercises, and pair bisets.',
  'tour_step_coach_title': 'Coach Albert',
  'tour_step_coach_body':
      'Your 1-on-1 training partner: ask questions, adapt for pain, and get free warm-ups.',
  'tour_step_progress_title': 'Your progress',
  'tour_step_progress_body':
      'Track your streak, 14-day consistency, levels, XP, and session history.',
  'tour_step_profile_title': 'Profile & settings',
  'tour_step_profile_body':
      'Switch language (PT/EN), units (kg/lb), theme, text size, or replay this tour.',
  'tour_btn_skip': 'Skip',
  'tour_btn_back': 'Back',
  'tour_btn_next': 'Next',
  'tour_btn_done': 'Got it',
  'tour_replay_btn': 'Replay app tour',
  // ── Workouts Page Tour ────────────────────────────────────────────────────
  'workouts_tour_empty_header_title': 'Your workout library',
  'workouts_tour_empty_header_body':
      'All your training splits live here, ready to start or adjust anytime.',
  'workouts_tour_empty_add_title': 'Create your first routine',
  'workouts_tour_empty_add_body':
      'Tap here to pick exercises by muscle group, set loads, and pair bisets.',
  'workouts_tour_edit_title': 'Tap to edit',
  'workouts_tour_edit_body':
      'Open any routine card to change exercises, sets, reps, weights, or bisets.',
  'workouts_tour_start_title': 'Start your session',
  'workouts_tour_start_body':
      'Tap here to launch the workout timer and check off your sets as you train.',
  'workouts_tour_delete_title': 'Delete safely',
  'workouts_tour_delete_body':
      'Made a mistake? You get 5 seconds to undo right after deleting a routine.',
  'workouts_tour_add_title': 'Build a new routine',
  'workouts_tour_add_body':
      'Add as many routines as your weekly split needs right from the end of the list.',
};

// ── Portuguese (Brazil) ───────────────────────────────────────────────────

const Map<String, String> _pt = {
  // ── Login ─────────────────────────────────────────────────────────────────
  'login_welcome': 'Boas-vindas ao Albert',
  'login_subtitle':
      'Seu personal trainer de bolso. Planeje rotinas, registre séries e evolua com consistência.',
  'login_continue_google': 'Continuar com o Google',
  'login_or': 'ou',
  'login_continue_without': 'Continuar sem login',
  'login_guest_modal_title': 'Continuar sem login?',
  'login_guest_modal_body':
      'Sem entrar na sua conta, você não poderá tirar dúvidas personalizadas com o Coach Albert, receber adaptações para esportes ou lesões, nem salvar seu progresso na nuvem. Entre com o Google para aproveitar tudo.',
  'login_guest_proceed': 'Continuar sem conta',
  'login_loading': 'Entrando...',
  'logout_loading': 'Saindo...',
  'login_sync_title': 'Dados encontrados na nuvem',
  'login_sync_body':
      'Encontramos dados salvos na sua conta Google e também treinos criados neste dispositivo. Como deseja prosseguir?',
  'login_sync_use_cloud': 'Usar treinos da nuvem',
  'login_sync_use_cloud_sub':
      'Carregar @cloudCount treino(s) da nuvem e substituir os dados deste dispositivo.',
  'login_sync_use_local': 'Manter treinos deste aparelho',
  'login_sync_use_local_sub':
      'Salvar @localCount treino(s) deste dispositivo na sua conta Google.',
  'login_sync_applying': 'Sincronizando seus treinos...',

  // ── Home ──────────────────────────────────────────────────────────────────
  'home_welcome_back': 'BEM-VINDO DE VOLTA',
  'home_subtitle': 'Vamos treinar, atleta.',
  'home_subtitle_named': 'Vamos treinar, @name.',
  'home_body': 'Albert está pronto para orientar sua próxima série.',
  'home_your_routines': 'Suas rotinas',
  'home_see_all': 'Ver todas',
  'home_start_now': 'Começar agora',
  'home_ask': 'Falar com o Coach',
  'home_coach_albert': 'Coach Albert',
  'home_level': 'Nível',
  'home_day_streak': '@count dias de sequência',
  'home_sessions_logged': '@count sessões registradas',
  'home_exercises': '@count exercícios',

  // ── Navigation Bar ────────────────────────────────────────────────────────
  'nav_home': 'Início',
  'nav_workouts': 'Treinos',
  'nav_progress': 'Progresso',
  'nav_profile': 'Perfil',

  // ── Workouts ──────────────────────────────────────────────────────────────
  'workouts_library': 'BIBLIOTECA',
  'workouts_title': 'Treinos',
  'workouts_subtitle': 'Escolha uma rotina ou crie uma nova.',
  'workouts_empty': 'Nenhum treino adicionado ainda.',
  'workouts_build_new': 'Criar nova rotina',
  'workouts_build_first': 'Criar primeira rotina',
  'workouts_empty_home_sub':
      'Monte sua primeira ficha para começar a registrar séries.',
  'workouts_start_session': 'Iniciar sessão',
  'workouts_new_routine': 'Nova rotina',
  'workouts_edit_routine': 'Editar rotina',
  'workouts_save_routine': 'Salvar rotina',
  'workouts_save_changes': 'Salvar alterações',
  'workouts_name': 'Nome',
  'workouts_icon': 'Ícone',
  'workouts_exercises': 'Exercícios',
  'workouts_add': 'Adicionar exercício',
  'workouts_name_hint': 'ex: Peito e tríceps',
  'workouts_exercise_hint': 'Nome do exercício',
  'workouts_sets': 'Séries',
  'workouts_reps': 'Reps',
  'workouts_tile_summary': '@sets séries · @reps reps · @weight @unit',
  'workouts_delete_title': 'Excluir rotina?',
  'workouts_delete_body': 'Deseja excluir "@name"?',
  'workouts_cancel': 'Cancelar',
  'workouts_delete': 'Excluir',
  'workouts_deleted_title': 'Rotina excluída',
  'workouts_deleted_body': '"@name" foi excluída.',
  'workouts_session_title': 'Sessão de treino',
  'workouts_session_body': 'Sessão "@name" iniciada.',
  'workouts_exercises_sets': '@exercises exercícios · ~@sets séries',
  'workouts_validation_error': 'Erro de validação',
  'workouts_validation_name': 'Por favor, insira um nome para a rotina.',
  'workouts_validation_one_exercise':
      'Por favor, adicione pelo menos um exercício.',
  'workouts_validation_exercise_name':
      'Por favor, insira um nome para o exercício @index.',
  'workouts_validation_sets':
      'As séries de "@name" devem ser maiores que 0.',
  'workouts_validation_reps':
      'As repetições de "@name" devem ser maiores que 0.',
  'workouts_validation_weight': 'O peso de "@name" não pode ser negativo.',
  'workouts_remote_save_error_title': 'Salvo localmente',
  'workouts_remote_save_error':
      'Não foi possível salvar na conta Google. Alterações salvas neste aparelho.',

  // ── Progress ──────────────────────────────────────────────────────────────
  'progress_overline': 'ESTATÍSTICAS',
  'progress_title': 'Progresso',
  'progress_subtitle': 'Seu treino, registrado.',
  'progress_lifter_level': 'Nível do atleta',
  'progress_xp': '@xp XP',
  'progress_xp_to_next': '@xp XP para o nível @level',
  'progress_streak_label': 'Sequência',
  'progress_sessions_label': 'Sessões',
  'progress_total_sets_label': 'Total de séries',
  'progress_volume_label': 'Volume (kg)',
  'progress_last_14_days': 'Últimos 14 dias',
  'progress_sets_by_day': 'Séries por dia',
  'progress_all_sessions': 'Todas as sessões',
  'progress_coming_soon': 'Mais detalhes em breve...',
  'progress_apply_range': 'Aplicar período',
  'progress_empty_title': 'Nenhum treino registrado ainda',
  'progress_empty_sub':
      'Conclua sua primeira sessão para acompanhar frequência, volume e XP.',
  'progress_empty_cta': 'Iniciar primeiro treino',

  // ── Session & Common ──────────────────────────────────────────────────────
  'common_undo': 'Desfazer',
  'session_in_session': 'EM SESSÃO',
  'session_finish': 'Finalizar sessão',
  'session_finish_title': 'Finalizar sessão?',
  'session_finish_body': 'Seu progresso será salvo.',
  'session_restore_title': 'Retomar sessão?',
  'session_restore_body':
      'Sua sessão "@name" foi interrompida. Deseja continuar de onde parou?',
  'session_restore_resume': 'Retomar sessão',
  'session_restore_discard': 'Descartar',
  'session_active_block_title': 'Sessão já ativa',
  'session_active_block_body':
      'Você já tem uma sessão ativa de "@name". Finalize ou descarte-a antes de iniciar uma nova.',
  'session_confirm': 'Finalizar sessão',
  'session_cancel': 'Cancelar',
  'session_quit': 'Abandonar sessão',
  'session_discard': 'Descartar',
  'session_discard_title': 'Descartar sessão atual?',
  'session_discard_body':
      'Os exercícios marcados nesta sessão não serão salvos.',
  'session_discarded_toast': 'Sessão de treino descartada.',

  // ── Biset ─────────────────────────────────────────────────────────────────
  'biset_badge': 'Biset',
  'biset_hint': 'Toque no ícone de link em um exercício para criar um biset.',
  'biset_pick_title': 'Escolha o par',
  'biset_pick_body':
      'Toque em qualquer exercício abaixo para vinculá-lo como biset.',
  'biset_cancel': 'Cancelar',
  'session_start_title': 'Iniciar @name?',
  'session_start_body':
      '@count exercícios na fila. Após iniciar, Albert começa o cronômetro e sua sessão será registrada até você finalizar.',
  'session_timer_note': 'O tempo começa ao confirmar.',
  'session_start_btn': 'Iniciar sessão',

  // ── Profile ───────────────────────────────────────────────────────────────
  'profile_tab_account': 'Conta',
  'profile_tab_settings': 'Configurações',
  'profile_overline': 'PERFIL',
  'profile_title': 'Sua conta',
  'profile_subtitle': 'Personalize o Albert para você.',
  'profile_edit_profile': 'Editar perfil',
  'profile_name': 'Nome',
  'profile_name_hint': 'Atleta',
  'profile_avatar': 'Avatar',
  'profile_save_profile': 'Salvar perfil',
  'profile_saved_title': 'Perfil salvo',
  'profile_saved_body': 'Seu perfil foi atualizado.',
  'profile_account': 'Conta',
  'profile_email': 'E-mail',
  'profile_email_hint': 'voce@exemplo.com',
  'profile_save_email': 'Salvar e-mail',
  'profile_email_saved_title': 'Conta salva',
  'profile_email_saved_body': 'Seu e-mail foi atualizado.',
  'profile_local_data':
      'O Albert armazena dados localmente neste dispositivo.',
  'profile_body_stats': 'Medidas',
  'profile_height_cm': 'Altura (cm)',
  'profile_height_in': 'Altura (in)',
  'profile_weight_kg': 'Peso (kg)',
  'profile_weight_lb': 'Peso (lb)',
  'profile_save_body': 'Salvar medidas',
  'profile_save_body_info': 'Salvar medidas',
  'profile_birthday_overline': 'Aniversário',
  'profile_dob_label': 'Data de nascimento',
  'profile_dob_placeholder': 'dd/mm/aaaa',
  'profile_age_label': 'Idade',
  'profile_body_saved_title': 'Medidas salvas',
  'profile_body_saved_body': 'Suas medidas foram atualizadas.',
  'profile_units': 'Unidades',
  'profile_metric': 'Métrico (kg / cm)',
  'profile_imperial': 'Imperial (lb / in)',
  'profile_text_size': 'Tamanho do texto',
  'profile_compact': 'Compacto',
  'profile_standard': 'Padrão',
  'profile_better_viz': 'Grande',
  'profile_language': 'Idioma',
  'profile_notifications': 'Notificações',
  'profile_workout_reminders': 'Lembretes de treino',
  'profile_workout_reminders_sub': 'Me lembre nos dias de treino.',
  'profile_streak_alerts': 'Alertas de sequência',
  'profile_streak_alerts_sub': 'Não deixe a sequência acabar.',
  'profile_albert_tips': 'Dicas do Albert',
  'profile_albert_tips_sub': 'Insights de treino ocasionais.',
  'profile_reset': 'Redefinir',
  'profile_reset_settings': 'Redefinir configurações',
  'profile_reset_title': 'Redefinir configurações?',
  'profile_reset_body':
      'Isso irá restaurar todas as configurações padrão. Tem certeza?',
  'profile_reset_confirm': 'Redefinir configurações',
  'profile_reset_cancel': 'Cancelar',
  'profile_reset_done_title': 'Configurações redefinidas',
  'profile_reset_done_body': 'Todas as configurações foram restauradas.',
  'profile_sign_out': 'Sair',
  'profile_sign_out_title': 'Sair da conta?',
  'profile_sign_out_body': 'Tem certeza de que deseja sair?',
  'profile_sign_out_confirm': 'Sair',
  // Level / streak labels
  'profile_level_label': 'Nív @level',
  'profile_streak_label': '@days d sequência',
  'profile_xp_label': '@xp/@max XP',
  'profile_no_email': 'Nenhum e-mail definido',
  'progress_total_time_label': 'Tempo total',

  // ── Coach Suggest Sheet ──────────────────────────────────────────────────
  'coach_header_overline': 'PERSONAL COACH',
  'coach_usage_tooltip': 'Limite de uso',
  'coach_back_a11y': 'Voltar',
  'coach_send_a11y': 'Enviar mensagem',
  'coach_usage_title': 'Uso do Coach',
  'coach_usage_unlimited': 'Ilimitado (dev)',
  'coach_usage_remaining': '@remaining de @total perguntas restantes',
  'coach_usage_no_limit': 'Nenhum limite de uso aplicado.',
  'coach_usage_resets_in': 'Reinicia em @hours hora(s).',
  'coach_usage_timer_hint': 'O contador inicia na sua primeira pergunta.',
  'coach_limit_reached_msg':
      'Limite semanal de perguntas ao Coach Albert atingido. Reinicia em @hours hora(s).',
  'coach_signin_title': 'Login necessário',
  'coach_signin_body':
      'Entre com o Google para conversar com o Coach Albert e receber treinos sob medida.',
  'coach_signin_btn': 'Entrar',
  'coach_empty_prompt':
      'Pergunte sobre seu próximo treino, execução ou progressão de carga.',
  'coach_input_hint': 'Pergunte ao Coach Albert...',
  'coach_input_signin_hint': 'Faça login para falar com o Coach Albert...',
  'coach_see_suggestion': 'Ver sugestão de treino',
  'coach_routine_default_name': 'Treino do Coach',
  'coach_routine_update_info':
      'Ao salvar, sua rotina "@name" será atualizada.',
  'coach_routine_create_info':
      'Ao salvar, uma nova rotina de treino será criada.',
  'coach_routine_accept': 'Salvar rotina',
  'coach_suggest_btn': 'Sugerir',
  'coach_suggest_sheet_title': 'O que o Albert deve sugerir?',
  'coach_suggest_sheet_sub':
      'Escolha uma ação rápida personalizada com seu histórico de treino.',
  'coach_suggest_free_badge': 'Grátis',
  'coach_suggest_next_title': 'Sugestão para o próximo treino',
  'coach_suggest_next_sub':
      'Melhor treino para hoje com metas de séries e carga.',
  'coach_suggest_starter_title': 'Criar meu treino inicial',
  'coach_suggest_starter_sub':
      'Gere seu primeiro treino personalizado para seu objetivo.',
  'coach_suggest_library_title': 'Avaliar minha biblioteca de treinos',
  'coach_suggest_library_sub':
      'Analise divisão semanal, equilíbrio muscular e ordem.',
  'coach_suggest_adapt_title': 'Adaptar para dor ou equipamento',
  'coach_suggest_adapt_sub':
      'Trocas seguras para articulações ou aparelhos ocupados.',
  'coach_suggest_warmup_title': 'Aquecimento para o próximo treino',
  'coach_suggest_warmup_sub':
      'Mobilidade articular + séries de aproximação do dia.',
  'coach_error_offline':
      'Sem conexão com a internet. Verifique sua rede e tente novamente.',
  'coach_error_generic':
      'O Coach Albert não conseguiu responder agora. Tente novamente.',
  'coach_retry_btn': 'Tentar novamente',

  // ── Health & AI Disclaimer ───────────────────────────────────────────────
  'disclaimer_section_overline': 'Aviso de saúde e IA',
  'disclaimer_settings_summary':
      'O Albert é uma ferramenta educacional e de registro de treinos e não substitui profissionais habilitados.',
  'disclaimer_read_btn': 'Aviso de saúde e IA',
  'disclaimer_learn_more': 'Ver aviso completo',
  'disclaimer_onboarding_ack':
      'Entendo que o Albert oferece orientações educacionais de treino e não substitui um profissional de Educação Física (CREF), nutricionista ou médico.',
  'disclaimer_skip_note':
      'Nota: o Albert oferece ferramentas educacionais e não substitui um profissional de Ed. Física ou médico.',
  'disclaimer_coach_footer':
      'Orientação educacional de treino — não substitui profissional de Ed. Física ou médico.',
  'disclaimer_routine_modal':
      'Sugestão educacional — ajuste as cargas ao seu nível e procure um profissional se sentir dor.',
  'disclaimer_modal_title': 'Aviso de saúde e IA',
  'disclaimer_modal_p1_title': 'Ferramenta educacional de treino',
  'disclaimer_modal_p1_body':
      'O Albert ajuda você a organizar rotinas e compreender princípios de treino. Ele não substitui a prescrição e o acompanhamento presencial de um profissional de Educação Física (CREF).',
  'disclaimer_modal_p2_title': 'Liberação médica e dores articulares',
  'disclaimer_modal_p2_body':
      'Certifique-se de estar apto para praticar atividades físicas. Interrompa o exercício imediatamente em caso de dor aguda, irradiada ou persistente e procure um médico, ortopedista ou fisioterapeuta.',
  'disclaimer_modal_p3_title': 'Nutrição e limitações da IA',
  'disclaimer_modal_p3_body':
      'Informações nutricionais são referências gerais — consulte um nutricionista (CRN) para um plano alimentar individual. O Coach Albert usa IA e pode cometer imprecisões.',
  'disclaimer_modal_close': 'Entendi',

  // ── Coach Report (Play Store AI Policy) ──────────────────────────────────
  'coach_report_btn': 'Reportar',
  'coach_report_title': 'Reportar resposta',
  'coach_report_sub':
      'Ajude a melhorar o Coach Albert sinalizando conteúdos imprecisos ou inseguros.',
  'coach_report_reason_unsafe': 'Orientação imprecisa ou insegura',
  'coach_report_reason_inappropriate': 'Conteúdo inadequado',
  'coach_report_reason_other': 'Outro',
  'coach_report_note_hint': 'Detalhes opcionais...',
  'coach_report_submit': 'Enviar relato',
  'coach_report_success': 'Obrigado — relato enviado.',
  'coach_report_error': 'Não foi possível enviar o relato. Tente novamente.',

  // ── Navigation, Login & Home extras ──────────────────────────────────────
  'nav_coach': 'Coach',
  'login_google_error': 'Falha ao entrar com o Google. Tente novamente.',
  'home_no_routine': 'Sem rotina',

  // ── Profile & Account Deletion extras ────────────────────────────────────
  'profile_tab_body': 'Corpo',
  'profile_edit': 'Editar',
  'profile_save': 'Salvar',
  'profile_google_autofill':
      'Preenchido pela sua conta Google. Toque em Editar para alterar.',
  'profile_connected_google': 'Conectado com o Google',
  'profile_syncs_auto': 'Suas informações sincronizam automaticamente.',
  'profile_signin_autosync': 'Entre para sincronizar',
  'profile_signin_autosync_sub':
      'Conecte o Google para buscar seu nome e avatar automaticamente — e liberar o Coach Albert.',
  'profile_preferences_overline': 'Preferências',
  'profile_units_label': 'Unidades',
  'profile_app_theme': 'Tema do app',
  'profile_theme_light': 'Claro',
  'profile_theme_dark': 'Escuro',
  'profile_theme_system': 'Sistema',
  'profile_danger_zone': 'Zona de perigo',
  'profile_delete_account_btn': 'Excluir conta e dados',
  'profile_delete_account_title': 'Excluir conta e dados?',
  'profile_delete_account_body':
      'Isso excluirá permanentemente sua conta Albert vinculada ao Google, seus treinos, histórico de sessões, estatísticas e conversas com o Coach na nuvem e neste aparelho. Esta ação não pode ser desfeita.',
  'profile_delete_account_confirm': 'Excluir permanentemente',
  'profile_delete_account_loading': 'Excluindo conta...',
  'profile_delete_account_error':
      'Não foi possível excluir a conta. Entre novamente e tente de novo.',

  // ── Workouts, Active Session & Progress extras ───────────────────────────
  'workouts_logged_history': 'Histórico de exercícios registrados',
  'workouts_no_logged': 'Nenhum exercício registrado ainda.',
  'workouts_remove_ex_title': 'Remover exercício?',
  'workouts_remove_ex_body': 'Tem certeza de que deseja remover "@name"?',
  'workouts_remove_btn': 'Remover',
  'session_exercise_fallback': 'Exercício @index',
  'progress_sets_count': '@count séries',
  'progress_custom_filter': 'Período',
  'progress_no_sessions': 'Nenhuma sessão de treino registrada ainda.',
  'progress_session_fallback': 'Sessão de treino',
  'progress_date_at_time': '@date às @time',
  'progress_active_badge': 'Ativa',
  'progress_card_sets': 'Séries',
  'progress_card_time': 'Tempo',

  // ── Onboarding ───────────────────────────────────────────────────────────
  'ob_step_counter': 'Passo @current de @total',
  'ob_guest_ready_title': 'Seu treino inicial está pronto!',
  'ob_guest_ready_sub':
      'Montamos um plano inicial com base nas suas preferências.',
  'ob_guest_ready_reminder':
      'Lembrete: entre a qualquer momento para fazer perguntas personalizadas ao Coach Albert e sincronizar seu progresso.',
  'ob_continue_home': 'Ir para o início',
  'ob_signin_now': 'Entrar agora',
  'ob_generating_title': 'Montando seu treino personalizado...',
  'ob_generating_sub':
      'O Coach Albert está preparando um plano para seus objetivos, rotina e necessidades.',
  'ob_skip_btn': 'Pular',
  'ob_skip_title': 'Pular personalização?',
  'ob_skip_body':
      'Se você pular, o Coach Albert não poderá montar um treino sob medida para seus objetivos, agenda e necessidades físicas.',
  'ob_skip_create_own': 'Criar meu próprio treino',
  'ob_skip_continue': 'Continuar configuração',
  'ob_btn_get_started': 'Começar',
  'ob_btn_continue': 'Continuar',
  'ob_btn_finish': 'Concluir configuração',
  'ob_lang_title': 'Escolha seu idioma',
  'ob_lang_sub': 'Você pode mudar depois no seu perfil.',
  'ob_lang_continue': 'Continuar',
  'ob_welcome_title': 'Boas-vindas ao Albert',
  'ob_welcome_sub':
      'Vamos configurar seu perfil de treino em menos de um minuto para que o Coach Albert adapte seus treinos.',
  'ob_goal_title': 'Qual é o seu objetivo principal?',
  'ob_goal_sub': 'O Coach Albert usa isso para personalizar seus treinos.',
  'ob_sport_label': 'Selecione seu esporte',
  'ob_level_title': 'Nível de experiência',
  'ob_level_sub': 'Qual sua familiaridade com musculação/treino de força?',
  'ob_schedule_title': 'Agenda e equipamentos',
  'ob_days_per_week': 'Dias por semana: @days',
  'ob_session_duration': 'Duração do treino: @mins min',
  'ob_mins_chip': '@mins min',
  'ob_limits_title': 'Alguma lesão ou limitação?',
  'ob_limits_sub': 'Vamos considerar isso ao sugerir seus exercícios.',
  'ob_limits_note_label': 'Observações para o Coach (opcional)',
  'ob_limits_hint':
      'Detalhes opcionais (ex: evitar flexão profunda de joelho)...',
  'ob_goal_lose_weight': 'Emagrecimento',
  'ob_goal_gain_muscle': 'Ganhar massa muscular',
  'ob_goal_strength': 'Força',
  'ob_goal_sport': 'Preparação para esporte',
  'ob_goal_general': 'Condicionamento geral',
  'ob_sport_running': 'Corrida',
  'ob_sport_cycling': 'Ciclismo',
  'ob_sport_swimming': 'Natação',
  'ob_sport_football': 'Futebol',
  'ob_sport_basketball': 'Basquete',
  'ob_sport_tennis': 'Tênis/padel',
  'ob_sport_martial': 'Artes marciais/boxe',
  'ob_sport_crossfit': 'CrossFit',
  'ob_sport_climbing': 'Escalada',
  'ob_sport_other': 'Outro',
  'ob_level_beginner': 'Iniciante',
  'ob_level_intermediate': 'Intermediário',
  'ob_level_advanced': 'Avançado',
  'ob_place_gym': 'Academia completa',
  'ob_place_home': 'Em casa (halteres/elásticos)',
  'ob_place_bodyweight': 'Peso corporal',
  'ob_limit_none': 'Nenhuma',
  'ob_limit_knee': 'Joelho',
  'ob_limit_back': 'Lombar',
  'ob_limit_shoulder': 'Ombro',
  'ob_limit_wrist': 'Punho/cotovelo',
  'ob_limit_mobility': 'Mobilidade/cadeira de rodas',

  // ── Onboarding Basic Profile & Choice Gate ──────────────────────────────
  'onboarding_profile_title': 'Conte sobre você',
  'onboarding_profile_subtitle':
      'Usado para adaptar volume e cargas com segurança.',
  'onboarding_profile_subtitle_google':
      'Pegamos seu nome da conta Google. Complete os dados abaixo para personalizar seu treino com segurança.',
  'onboarding_edit_name': 'Editar',
  'onboarding_field_name': 'Nome',
  'onboarding_field_birthdate': 'Data de nascimento',
  'onboarding_birthdate_hint': 'DD/MM/AAAA',
  'onboarding_field_height': 'Altura',
  'onboarding_field_weight': 'Peso',
  'onboarding_field_height_optional': 'Altura (opcional)',
  'onboarding_field_weight_optional': 'Peso (opcional)',
  'onboarding_units_metric': 'cm / kg',
  'onboarding_units_imperial': 'in / lb',
  'onboarding_continue_cta': 'Continuar',
  'onboarding_error_name': 'Informe seu nome',
  'onboarding_error_birthdate': 'Informe uma data válida (mínimo 12 anos)',
  'onboarding_error_height': 'Informe uma altura válida',
  'onboarding_error_weight': 'Informe um peso válido',
  'onboarding_choice_title': 'Quer que o Albert monte seu plano de treino?',
  'onboarding_choice_subtitle':
      'Responda 4 perguntas rápidas e receba um treino adaptado à sua idade, objetivo e rotina.',
  'onboarding_choice_recommended': 'Recomendado',
  'onboarding_choice_build_title': 'Sim, montar meu plano',
  'onboarding_choice_build_desc':
      'Criação guiada para o seu perfil (~1 min).',
  'onboarding_choice_manual_title': 'Não, vou criar o meu',
  'onboarding_choice_manual_desc':
      'Ir direto para o app e montar suas fichas manualmente.',
  'onboarding_choice_continue': 'Continuar',
  'onboarding_disclaimer_checkbox':
      'Confirmo que estou apto para exercícios físicos e aceito os termos de saúde.',
  'onboarding_disclaimer_cta': 'Confirmar e continuar',
  'onboarding_plan_ready_title': 'Seu plano está pronto',
  'onboarding_plan_ready_cta': 'Ir para treinos',

  // ── Muscle Groups & Bilingual Exercise Catalog ──────────────────────────
  'muscle_group_chest': 'Peito',
  'muscle_group_back': 'Costas',
  'muscle_group_legs': 'Pernas',
  'muscle_group_shoulders': 'Ombros',
  'muscle_group_arms': 'Braços',
  'muscle_group_core': 'Core',
  'muscle_group_glutes': 'Glúteos',
  'muscle_group_cardio': 'Cardio',
  'workout_select_muscle_group': 'Selecionar grupo muscular',
  'workout_muscle_group_label': 'Grupo muscular',
  'workout_exercise_label': 'Exercício',
  'workout_search_pick_group_hint': 'Escolha um grupo muscular para filtrar',
  'workout_search_in_group_hint': 'Buscar exercícios de @group...',
  'workout_search_exercise_hint': 'Buscar exercício em português ou inglês',
  'workout_add_custom_exercise': 'Adicionar "@name" como exercício personalizado',
  'workout_add_exercise_btn': 'Adicionar exercício',
  'workout_custom_exercise_title': 'Sem imagens ou vídeos de execução',
  'workout_custom_exercise_notice':
      'Exercícios personalizados não têm guia visual. Você pode trocar por um exercício do catálogo quando quiser.',
  'workout_equipment_label': 'Equipamento (opcional)',
  'workout_select_equipment': 'Selecionar equipamento',
  'equipment_none': 'Nenhum / Qualquer',
  'equipment_barbell': 'Barra',
  'equipment_dumbbell': 'Halter',
  'equipment_cable': 'Polia',
  'equipment_machine': 'Máquina',
  'equipment_bodyweight': 'Peso corporal',
  'equipment_other': 'Outro',
  'workout_media_btn_tooltip': 'Demonstração do exercício',
  'workout_media_coming_soon_title': 'Guia visual em breve',
  'workout_media_coming_soon_body':
      'Imagens e vídeos de @name serão adicionados em uma próxima atualização.',
  // ── Tour guiado do app ────────────────────────────────────────────────────
  'tour_step_home_title': 'Comece seu treino',
  'tour_step_home_body':
      'Inicie sua próxima rotina em um toque — ou crie sua primeira ficha quando estiver pronto.',
  'tour_step_workouts_title': 'Suas rotinas',
  'tour_step_workouts_body':
      'Monte fichas por grupo muscular, use a busca bilíngue de exercícios e combine bisets.',
  'tour_step_coach_title': 'Coach Albert',
  'tour_step_coach_body':
      'Seu parceiro de treino 1-a-1: tire dúvidas, adapte dores e gere aquecimentos grátis.',
  'tour_step_progress_title': 'Seu progresso',
  'tour_step_progress_body':
      'Acompanhe sua sequência, frequência de 14 dias, níveis, XP e histórico de sessões.',
  'tour_step_profile_title': 'Ajustes e perfil',
  'tour_step_profile_body':
      'Mude idioma (PT/EN), unidades (kg/lb), tema, tamanho da fonte ou reveja este tour.',
  'tour_btn_skip': 'Pular',
  'tour_btn_back': 'Voltar',
  'tour_btn_next': 'Próximo',
  'tour_btn_done': 'Entendi',
  'tour_replay_btn': 'Rever tour do app',
  // ── Tour da página de Treinos ─────────────────────────────────────────────
  'workouts_tour_empty_header_title': 'Sua biblioteca de treinos',
  'workouts_tour_empty_header_body':
      'Todas as suas fichas ficam aqui, prontas para iniciar ou ajustar quando quiser.',
  'workouts_tour_empty_add_title': 'Crie sua primeira rotina',
  'workouts_tour_empty_add_body':
      'Toque aqui para escolher exercícios por grupo muscular, definir cargas e combinar bisets.',
  'workouts_tour_edit_title': 'Toque para editar',
  'workouts_tour_edit_body':
      'Abra qualquer ficha para ajustar exercícios, séries, repetições, cargas ou bisets.',
  'workouts_tour_start_title': 'Inicie sua sessão',
  'workouts_tour_start_body':
      'Toque aqui para iniciar o cronômetro e marcar suas séries durante o treino.',
  'workouts_tour_delete_title': 'Exclua com segurança',
  'workouts_tour_delete_body':
      'Apagou sem querer? Você tem 5 segundos para desfazer logo após excluir uma ficha.',
  'workouts_tour_add_title': 'Crie uma nova rotina',
  'workouts_tour_add_body':
      'Adicione quantas fichas sua divisão semanal precisar direto no fim da lista.',
};
