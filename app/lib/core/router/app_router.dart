import 'package:go_router/go_router.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/analytics/progress_analytics_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/chat/text_chat_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/grammar/grammar_dashboard_screen.dart';
import '../../features/grammar/grammar_detail_screen.dart';
import '../../features/history/conversation_history_screen.dart';
import '../../features/learning/daily_challenges_screen.dart';
import '../../features/learning/learning_path_screen.dart';
import '../../features/learning/placement_test_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/language_select_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/practice/listening_screen.dart';
import '../../features/practice/pronunciation_screen.dart';
import '../../features/practice/reading_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/speaking/live_speaking_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/subscription/subscription_screen.dart';
import '../../features/support/support_screen.dart';
import '../../features/vocabulary/flashcards_screen.dart';
import '../../features/vocabulary/vocabulary_screen.dart';
import '../../features/writing/writing_lab_screen.dart';

final esamRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
    GoRoute(path: '/language-select', builder: (_, __) => const LanguageSelectScreen()),
    GoRoute(path: '/placement-test', builder: (_, __) => const PlacementTestScreen()),
    GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
    GoRoute(path: '/speak-live', builder: (_, __) => const LiveSpeakingScreen()),
    GoRoute(path: '/chat', builder: (_, __) => const TextChatScreen()),
    GoRoute(path: '/grammar', builder: (_, __) => const GrammarDashboardScreen()),
    GoRoute(
      path: '/grammar/:topicId',
      builder: (_, state) => GrammarDetailScreen(topicId: state.pathParameters['topicId']!),
    ),
    GoRoute(path: '/writing', builder: (_, __) => const WritingLabScreen()),
    GoRoute(path: '/vocabulary', builder: (_, __) => const VocabularyScreen()),
    GoRoute(path: '/flashcards', builder: (_, __) => const FlashcardsScreen()),
    GoRoute(path: '/pronunciation', builder: (_, __) => const PronunciationScreen()),
    GoRoute(path: '/listening', builder: (_, __) => const ListeningScreen()),
    GoRoute(path: '/reading', builder: (_, __) => const ReadingScreen()),
    GoRoute(path: '/learning-path', builder: (_, __) => const LearningPathScreen()),
    GoRoute(path: '/challenges', builder: (_, __) => const DailyChallengesScreen()),
    GoRoute(path: '/analytics', builder: (_, __) => const ProgressAnalyticsScreen()),
    GoRoute(path: '/history', builder: (_, __) => const ConversationHistoryScreen()),
    GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/subscription', builder: (_, __) => const SubscriptionScreen()),
    GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
    GoRoute(path: '/support', builder: (_, __) => const SupportScreen()),
    GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
  ],
);
