# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

One custom Mnac design on both phones: Android is the primary platform (and the only one with home-screen widgets); the iOS app ships the same design, not an iOS-native restyle. Built in Flutter.

## Users

Mostly the people **waiting** for a soldier: girlfriends, mothers, sisters, families of young men doing compulsory service in the Armenian army. Soldiers themselves use it too, but they are the smaller group.

Their job: get through a long wait (the default service is 1.5 years) by seeing how much is left, marking the milestones on the way, and feeling less alone while they wait. They open the app daily, often more than once, usually for a few seconds.

## Product Purpose

Mnac («Մնաց», "left / remaining") counts the days until a soldier comes home. Someone enters the service start date and length once; from then on the app counts down to discharge (զորացրում), shows progress, celebrates milestones, and keeps the person company with something new every day.

Success: people keep opening it every day until discharge day, and share it with others who are waiting.

## Positioning

Not a generic day counter, a companion for the wait, made for Armenians:

- **Armenian and its own.** Armenian first (everyone starts in Armenian), Armenian service terms and dates, texts written for this wait.
- **Something new every day.** A text of the day, a song of the day (Armenian songs), and pushes every morning and night, written by the owner.
- **Emotion and support.** Warm and dignified, about missing someone and the pride of waiting, not just numbers.
- **Sharing with loved ones.** Cards of the countdown and of milestones, made to post to Instagram Stories and send to family.

## Operating Context

- Opened on the phone many times a day, for a glance; also through the home-screen widget (Android) and pushes.
- Daily rhythm the owner runs by hand: song of the day (set in Firestore, push around the evening), "good morning" and "good night" pushes in hy/ru/en, sent at fixed times such as 09:00 and 22:22 Yerevan time.
- Shared outward: Instagram Stories, messengers, the Instagram accounts @mnac.app (Armenian) and @mnac.ru (Russian), the landing page mnac.online and its store redirect mnac.online/app.

## Capabilities and Constraints

- **Languages:** Armenian, Russian, English; every UI string comes from `AppStrings` in all three. Armenian is the default regardless of phone language.
- **Data:** the soldier profiles, settings and diary live on the phone (shared_preferences + local files); no accounts, no login. Firebase is used only for pushes, push history and the song of the day.
- **Features:** several soldiers per install; countdown ring and time breakdown; milestones (built-in and custom); text of the day; song of the day with preview; diary (text only for now); calendar; statistics; share cards and direct-to-Instagram-Stories sharing; home-screen widget (Android); reminders; backup and restore.
- **Money:** full-screen ads on launch (AdMob with mediation); Pro (no ads) is sold on iOS only, as a RevenueCat subscription. Android Pro waits until the Play Console account can take payments.
- **Ads and Armenian:** Google does not support Armenian content for AdMob; showing ads in Armenian mode on Android was the owner's deliberate choice and carries policy risk.
- **Theme:** dark only for now (light theme exists but is hidden).
- **Undecided:** diary photos and how they combine with Pro; a PDF "book" on discharge day (only if the diary is used).

## Brand Commitments

- **Name:** «Մնաց» in Armenian, "Mnac" in Russian and English. Tagline: «Հաշված օրեր մինչև տուն» / «Считаные дни до дома» / "Counting the days until home".
- **Logo:** a blue dove carrying a branch with red, blue and orange leaves (the Armenian flag's colours), on black (`assets/icon/icon.png`); the animated dove on the splash screen.
- **Voice:** warm, tender, hopeful, dignified, often addressing the reader as «դու»; ends with ❤️ and similar. Never a cold utility, never military bravado or green-camo cliché.
- **Owner preferences, confirmed:** dislikes cheap effects (a coloured glow around a button was called "колхоз"); likes the Instagram-style purple→pink→orange gradient, now used sparingly. The real Instagram gradient is kept only for things that lead into Instagram.

## Evidence on Hand

- About 1,600 users (owner's figure, October 2026).
- Store screenshots and listing material in `store/app_store` and `store/google_play`.
- History of real pushes (texts, times) in Firestore `announcements`; songs of the day in `song_days`.
- No testimonials, reviews, press or usage statistics are recorded in the repo: do not invent any.

## Product Principles

1. **The wait is personal.** Everything centres on one soldier and the person waiting for them: their name, their photo, their date.
2. **A reason to come back every day,** without nagging: new text, new song, a kind word morning and night.
3. **Made to be shared.** Anything worth feeling is worth a card someone can post or send.
4. **Armenian first, and never generic.** Armenian language, dates and culture come first; Russian and English follow.
5. **Dignity over noise.** Warm and quiet; effects only where they earn attention, and sparingly.

## Accessibility & Inclusion

- Armenian script must render well everywhere; texts are long in all three languages, so layouts must allow wrapping.
- Dialogs scroll so they fit at the largest font scale the app offers.
- Motion respects the system's reduce-motion setting.
