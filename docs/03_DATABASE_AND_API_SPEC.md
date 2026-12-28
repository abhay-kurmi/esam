# ESAM — Database Schema & Versioned REST API (`/api/v1`)

## 1. PostgreSQL Tables (UUID PKs, Foreign Keys, Indexes, Timestamps)
1. `users` (id, email, password_hash, role, is_active, created_at, updated_at)
2. `user_profiles` (id, user_id, full_name, cefr_level, xp_points, avatar_url)
3. `user_preferences` (id, user_id, explanation_language, feedback_mode, theme_mode, daily_goal_minutes)
4. `learning_levels` (id, code A1..C2, title, description, order_index, required_score)
5. `courses` (id, level_id, title, skill_type, description, order_index)
6. `lessons` (id, course_id, title, content_json, hindi_explanation, order_index)
7. `lesson_progress` (id, user_id, lesson_id, status, score, completed_at)
8. `placement_tests` (id, user_id, answers_json, score, assigned_level, created_at)
9. `assessment_results` (id, user_id, level_id, skill_type, score, passed, feedback_json, created_at)
10. `conversations` (id, user_id, mode, feedback_mode, is_voice, duration_seconds, status, created_at)
11. `conversation_messages` (id, conversation_id, sender, content, correction_json, created_at)
12. `grammar_corrections` (id, user_id, source_type, original_text, corrected_text, error_category, explanation, better_expression, example_sentence)
13. `writing_submissions` (id, user_id, activity_type, original_text, corrected_text, analysis_json, score, created_at)
14. `vocabulary_words` (id, word, cefr_level, part_of_speech, meaning_en, meaning_hi, synonyms_json, antonyms_json, example_sentence, is_word_of_day)
15. `user_vocabulary` (id, user_id, word_id, mastery_level, interval_days, ease_factor, next_review_at, is_saved)
16. `pronunciation_results` (id, user_id, target_text, transcript, clarity_feedback, stress_feedback, phoneme_json, provider_name, created_at)
17. `daily_streaks` (id, user_id, current_streak, longest_streak, last_activity_date)
18. `learning_goals` (id, user_id, goal_date, target_minutes, completed_minutes, xp_earned)
19. `subscriptions` (id, user_id, tier, status, provider_ref, expires_at)
20. `notifications` (id, user_id, title, body, category, is_read, created_at)
21. `user_consents` (id, user_id, privacy_accepted, voice_processing_accepted, consented_at)
22. `audit_logs` (id, user_id, action, resource_type, resource_id, ip_address, created_at)

## 2. REST API Endpoints (`/api/v1`)
- **Auth**: `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`
- **Users**: `GET /users/me`, `PATCH /users/me`, `DELETE /users/me`
- **Learning**: `GET /levels`, `GET /courses`, `GET /lessons`, `GET /lessons/{id}`, `POST /placement-test`, `POST /assessments`
- **Speaking**: `POST /voice/session`, `POST /voice/token`, `GET /conversations`, `POST /conversations`, `GET /conversations/{id}`, `POST /conversations/{id}/messages`, `POST /conversations/{id}/feedback`
- **Grammar**: `POST /grammar/check`, `GET /grammar/topics`, `GET /grammar/topics/{id}`, `POST /grammar/practice`
- **Writing**: `POST /writing/analyze`, `GET /writing/history`
- **Vocabulary & Pronunciation**: `GET /vocabulary`, `POST /vocabulary/save`, `DELETE /vocabulary/{id}`, `POST /vocabulary/{id}/review`, `POST /pronunciation/analyze`
- **Progress**: `GET /progress/summary`, `GET /progress/weekly`, `GET /progress/skills`, `POST /progress/complete`
- **Subscriptions & Notifications & Support**: `GET /subscription`, `POST /subscription/verify`, `GET /notifications`, `POST /notifications/{id}/read`, `POST /support/report`
- **Admin (RBAC)**: `GET /admin/overview`, `GET /admin/users`, `PATCH /admin/users/{id}`, `POST /admin/vocabulary`, `GET /admin/health`
