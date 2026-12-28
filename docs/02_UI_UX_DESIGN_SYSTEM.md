# ESAM — UI/UX Design System & Screen Specification

## 1. Colour System (Semantic Tokens)
| Token | Dark (Default) | Light | Usage |
|---|---|---|---|
| `bgBase` | `#0B0D12` | `#F8FAFC` | Primary scaffold background |
| `bgSecondary` | `#151923` | `#FFFFFF` | App bars, nav bars, input surfaces |
| `bgCard` | `#202735` | `#F1F5F9` | Cards, learning tiles, containers |
| `primary` | `#8B5CF6` | `#7C3AED` | Primary actions, AI accent, active rings |
| `secondary` | `#38BDF8` | `#0284C7` | Secondary highlights, voice waves |
| `success` | `#22C55E` | `#16A34A` | Correct answers, streaks, mastery |
| `warning` | `#F59E0B` | `#D97706` | Feedback tips, daily goal reminders |
| `error` | `#EF4444` | `#DC2626` | Grammar errors, validation alerts |
| `textPrimary` | `#F1F5F9` | `#0F172A` | Headings, body copy |
| `textSecondary` | `#94A3B8` | `#475569` | Captions, metadata, hints |

## 2. Typography (Inter / Manrope)
- **Display**: 32px Bold (`-0.5` tracking)
- **Screen Heading**: 24px SemiBold
- **Section Heading**: 18px SemiBold
- **Body**: 15px Regular (1.5 line height)
- **Learning Explanation**: 15px Regular (high contrast, Hindi/English friendly)
- **Caption**: 12px Medium
- **Button**: 15px SemiBold
- **Statistic**: 22px Bold (tabular figures)

## 3. Reusable Component Library (`lib/core/widgets/`)
- `EsamPrimaryButton`, `EsamSecondaryButton`
- `EsamTextField`, `EsamPasswordField`, `EsamSearchField`
- `EsamChatBubble`, `EsamAiMessageContainer`
- `EsamLearningCard`, `EsamLevelCard`
- `EsamProgressBar`, `EsamProgressRing`
- `EsamFlashcard`
- `EsamAudioPlayer`, `EsamVoiceControls`
- `EsamBottomNav`, `EsamDialog`, `EsamBottomSheet`
- `EsamSkeleton`, `EsamErrorState`, `EsamToast`

## 4. Screen Inventory (25 Core Screens + Admin)
1. Splash Screen (`/splash`)
2. Onboarding Screens (`/onboarding`)
3. Login & Registration (`/auth`)
4. Language Selection (`/language-select`)
5. English Level Placement Test (`/placement-test`)
6. Main Dashboard (`/dashboard`)
7. AI Live Speaking Interface (`/speak-live`)
8. Text Conversation Interface (`/chat`)
9. Grammar Learning Dashboard (`/grammar`)
10. Grammar Lesson Details (`/grammar/:topicId`)
11. Writing Laboratory (`/writing`)
12. Vocabulary Learning (`/vocabulary`)
13. Flashcards (`/flashcards`)
14. Pronunciation Practice (`/pronunciation`)
15. Listening Practice (`/listening`)
16. Reading Practice (`/reading`)
17. Learning Path (`/learning-path`)
18. Daily Challenges (`/challenges`)
19. Progress Analytics (`/analytics`)
20. Conversation History (`/history`)
21. Profile (`/profile`)
22. Settings (`/settings`)
23. Subscription & Premium (`/subscription`)
24. Notifications (`/notifications`)
25. Help & Support (`/support`)
26. Admin Dashboard (`/admin`) — RBAC protected
