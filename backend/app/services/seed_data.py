from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.security import hash_password
from app.models.models import (
    Course,
    DailyStreak,
    LearningLevel,
    Lesson,
    Notification,
    Subscription,
    User,
    UserConsent,
    UserPreference,
    UserProfile,
    VocabularyWord,
)

CEFR_LEVELS = [
    ("A1", "Beginner", "Understand and use everyday expressions and basic phrases.", 1, 70),
    ("A2", "Elementary", "Communicate in simple routine tasks and direct exchanges.", 2, 75),
    ("B1", "Intermediate", "Deal with most travel, work, and daily conversation situations.", 3, 75),
    ("B2", "Upper Intermediate", "Interact with fluency and spontaneity on complex topics.", 4, 80),
    ("C1", "Advanced", "Express ideas fluently, flexibly, and effectively for academic/work use.", 5, 80),
    ("C2", "Proficient", "Master nuanced, precise expression in any complex context.", 6, 85),
]

GRAMMAR_TOPICS = [
    ("parts-of-speech", "Parts of Speech", "Nouns, pronouns, verbs, adjectives, adverbs, prepositions, conjunctions, and interjections.", "शब्द भेद: संज्ञा, सर्वनाम, क्रिया, विशेषण आदि।"),
    ("nouns", "Nouns", "Countable, uncountable, proper, and collective nouns.", "संज्ञा (Nouns): व्यक्ति, वस्तु, स्थान या भाव के नाम।"),
    ("pronouns", "Pronouns", "Personal, possessive, reflexive, and relative pronouns.", "सर्वनाम (Pronouns): संज्ञा के स्थान पर प्रयुक्त होने वाले शब्द।"),
    ("verbs", "Verbs", "Action, linking, auxiliary, transitive, and intransitive verbs.", "क्रिया (Verbs): किसी कार्य या स्थिति को बताने वाले शब्द।"),
    ("adjectives", "Adjectives", "Descriptive adjectives, comparatives, and superlatives.", "विशेषण (Adjectives): संज्ञा या सर्वनाम की विशेषता बताने वाले शब्द।"),
    ("adverbs", "Adverbs", "Adverbs of manner, time, place, frequency, and degree.", "क्रिया विशेषण (Adverbs): क्रिया या विशेषण की विशेषता बताने वाले शब्द।"),
    ("articles", "Articles (A, An, The)", "Definite and indefinite articles and zero-article rules.", "आर्टिकल्स (A, An, The): निश्चित और अनिश्चित संज्ञाओं के नियम।"),
    ("prepositions", "Prepositions", "In, on, at, by, for, since, during, and movement prepositions.", "संबंध सूचक अव्यय (Prepositions): स्थान, समय और दिशा का संबंध।"),
    ("conjunctions", "Conjunctions", "Coordinating, subordinating, and correlative conjunctions.", "समुच्चयबोधक अव्यय (Conjunctions): वाक्यों और शब्दों को जोड़ने वाले शब्द।"),
    ("tenses", "Tenses", "Present, past, and future forms with simple, continuous, perfect aspects.", "काल (Tenses): वर्तमान, भूत और भविष्य काल के सभी रूप।"),
    ("subject-verb-agreement", "Subject-Verb Agreement", "Matching singular and plural subjects with correct verb forms.", "कर्ता-क्रिया समझौता: एकवचन और बहुवचन कर्ता के अनुसार सही क्रिया।"),
    ("sentence-formation", "Sentence Formation", "Simple, compound, complex sentences and word order (SVO).", "वाक्य निर्माण: सही शब्द क्रम और वाक्य प्रकार।"),
    ("active-passive-voice", "Active and Passive Voice", "Transforming active sentences into passive voice naturally.", "कर्तृवाच्य और कर्मवाच्य (Active & Passive Voice)।"),
    ("direct-indirect-speech", "Direct and Indirect Speech", "Reporting statements, questions, and commands accurately.", "प्रत्यक्ष और अप्रत्यक्ष कथन (Direct & Indirect Speech)।"),
    ("modal-verbs", "Modal Verbs", "Can, could, may, might, must, should, would, and ought to.", "मॉडल क्रियाएँ: अनुमति, संभावना, कर्तव्य और क्षमता।"),
    ("conditional-sentences", "Conditional Sentences", "Zero, first, second, and third conditionals.", "शर्त वाले वाक्य (Conditionals): If-clauses के चार मुख्य प्रकार।"),
    ("punctuation", "Punctuation", "Periods, commas, apostrophes, semicolons, and quotation marks.", "विराम चिह्न (Punctuation): सही लेखन के लिए चिह्नों का उपयोग।"),
]

VOCABULARY_SEED = [
    ("resilient", "B2", "adjective", "Able to recover quickly from difficulties.", "कठिनाइयों से जल्दी उबरने की क्षमता रखने वाला", ["tough", "adaptable"], ["fragile", "weak"], "She remained resilient despite the setbacks.", True),
    ("articulate", "B2", "adjective", "Having the ability to speak fluently and coherently.", "स्पष्ट और प्रभावी ढंग से बोलने में सक्षम", ["eloquent", "fluent"], ["inarticulate", "hesitant"], "He gave an articulate presentation to the board.", False),
    ("ambiguous", "C1", "adjective", "Open to more than one interpretation; not clear.", "अस्पष्ट या एक से अधिक अर्थ वाला", ["vague", "unclear"], ["clear", "explicit"], "The contract terms were overly ambiguous.", False),
    ("collaborate", "B1", "verb", "Work jointly on an activity or project.", "मिलकर काम करना", ["cooperate", "partner"], ["compete", "oppose"], "Our engineering and design teams collaborate daily.", False),
    ("essential", "A2", "adjective", "Absolutely necessary; extremely important.", "अत्यंत आवश्यक", ["vital", "crucial"], ["optional", "trivial"], "Daily speaking practice is essential for fluency.", False),
    ("grateful", "A2", "adjective", "Feeling or showing an appreciation for something done.", "आभारी", ["thankful", "appreciative"], ["ungrateful"], "I am grateful for your patient feedback.", False),
    ("pragmatic", "C1", "adjective", "Dealing with things sensibly and realistically.", "व्यावहारिक", ["practical", "realistic"], ["idealistic"], "We need a pragmatic approach to solve this bug.", False),
    ("consistent", "B1", "adjective", "Acting or done in the same way over time.", "निरंतर और एकसमान", ["steady", "reliable"], ["inconsistent", "erratic"], "Consistent practice builds lasting confidence.", False),
]


async def seed_database(db: AsyncSession) -> None:
    settings = get_settings()

    # 1. Seed CEFR Levels
    level_map: dict[str, LearningLevel] = {}
    for code, title, desc, order_idx, req_score in CEFR_LEVELS:
        res = await db.execute(select(LearningLevel).where(LearningLevel.code == code))
        lvl = res.scalar_one_or_none()
        if lvl is None:
            lvl = LearningLevel(
                code=code,
                title=title,
                description=desc,
                order_index=order_idx,
                required_score=req_score,
            )
            db.add(lvl)
            await db.flush()
        level_map[code] = lvl

    # 2. Seed Grammar Course & 17 Grammar Lessons under A1-B2
    res_course = await db.execute(select(Course).where(Course.title == "Complete English Grammar"))
    grammar_course = res_course.scalar_one_or_none()
    if grammar_course is None:
        grammar_course = Course(
            level_id=level_map["A1"].id,
            title="Complete English Grammar",
            skill_type="grammar",
            description="Master all 17 core English grammar topics with English and Hindi explanations.",
            order_index=1,
        )
        db.add(grammar_course)
        await db.flush()

        for idx, (slug, title, desc, hi_desc) in enumerate(GRAMMAR_TOPICS, start=1):
            lesson = Lesson(
                course_id=grammar_course.id,
                title=title,
                topic_slug=slug,
                hindi_explanation=hi_desc,
                order_index=idx,
                content_json={
                    "summary": desc,
                    "examples": [
                        f"Correct usage example for {title}.",
                        f"Natural spoken example demonstrating {title}.",
                    ],
                    "common_mistakes": [
                        {
                            "wrong": f"Common learner mistake in {title}",
                            "right": f"Corrected form for {title}",
                            "note": desc,
                        }
                    ],
                    "quiz": [
                        {
                            "question": f"Which option correctly applies {title}?",
                            "options": [
                                "Option A (Correct grammatical structure)",
                                "Option B (Missing agreement)",
                                "Option C (Incorrect tense/word order)",
                            ],
                            "correct_index": 0,
                        }
                    ],
                },
            )
            db.add(lesson)

    # 3. Seed Skill Courses (Speaking, Listening, Reading, Writing)
    for idx, (lvl_code, title, skill, desc) in enumerate([
        ("A1", "Foundations of Spoken English", "speaking", "Build confidence in everyday greetings and introductions."),
        ("A2", "Everyday Listening Comprehension", "listening", "Understand slow, clear daily conversations and announcements."),
        ("B1", "Practical Reading & Context", "reading", "Read articles, emails, and workplace documents with comprehension."),
        ("B2", "Professional Writing & Clarity", "writing", "Write persuasive emails, essays, and structured reports."),
    ], start=2):
        exists = await db.execute(select(Course).where(Course.title == title))
        if exists.scalar_one_or_none() is None:
            c = Course(
                level_id=level_map[lvl_code].id,
                title=title,
                skill_type=skill,
                description=desc,
                order_index=idx,
            )
            db.add(c)
            await db.flush()
            db.add(
                Lesson(
                    course_id=c.id,
                    title=f"{title} — Module 1",
                    topic_slug=f"{skill}-module-1",
                    hindi_explanation=f"{title} का पहला अभ्यास मॉड्यूल।",
                    order_index=1,
                    content_json={"summary": desc, "examples": ["Practice prompt 1"], "quiz": []},
                )
            )

    # 4. Seed Vocabulary
    for word, cefr, pos, m_en, m_hi, syn, ant, ex, wod in VOCABULARY_SEED:
        res_v = await db.execute(select(VocabularyWord).where(VocabularyWord.word == word))
        if res_v.scalar_one_or_none() is None:
            db.add(
                VocabularyWord(
                    word=word,
                    cefr_level=cefr,
                    part_of_speech=pos,
                    meaning_en=m_en,
                    meaning_hi=m_hi,
                    synonyms_json=syn,
                    antonyms_json=ant,
                    example_sentence=ex,
                    is_word_of_day=wod,
                )
            )

    # 5. Seed Admin User
    res_admin = await db.execute(select(User).where(User.email == settings.ADMIN_EMAIL))
    if res_admin.scalar_one_or_none() is None:
        admin = User(
            email=settings.ADMIN_EMAIL,
            password_hash=hash_password(settings.ADMIN_PASSWORD),
            role="admin",
            is_active=True,
        )
        db.add(admin)
        await db.flush()
        db.add(UserProfile(user_id=admin.id, full_name="ESAM Administrator", cefr_level="C2", xp_points=1000))
        db.add(UserPreference(user_id=admin.id, explanation_language="en", feedback_mode="balanced", theme_mode="dark"))
        db.add(DailyStreak(user_id=admin.id, current_streak=1, longest_streak=1))
        db.add(Subscription(user_id=admin.id, tier="pro_yearly", status="active"))
        db.add(UserConsent(user_id=admin.id, privacy_accepted=True, voice_processing_accepted=True))
        db.add(Notification(user_id=admin.id, title="Welcome to ESAM", body="Admin account initialized.", category="system"))

    await db.commit()
