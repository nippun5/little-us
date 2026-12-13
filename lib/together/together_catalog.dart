/// Little Us / Together Fund v1. These values are DISPLAY ONLY.
/// The PostgreSQL RPC is the authority for all prices and validation.
class TogetherTemplate {
  const TogetherTemplate(
      this.id, this.title, this.description, this.hearts, this.emoji,
      {this.dateKit = false, this.dream = false});
  final String id, title, description, emoji;
  final int hearts;
  final bool dateKit, dream;
}

const togetherTemplates = <TogetherTemplate>[
  TogetherTemplate('movie_kit', 'Our Movie Night',
      'Choose a movie mood, a snack and when to watch.', 180, '🍿',
      dateKit: true),
  TogetherTemplate('cooking_kit', 'Cook Together',
      'Plan a playful kitchen date, even when far apart.', 160, '🍝',
      dateKit: true),
  TogetherTemplate('weekend_kit', 'Our Little Date',
      'Design a lovely low-pressure date together.', 140, '☕',
      dateKit: true),
  TogetherTemplate('dream_trip', 'Our Dream Trip',
      'Save toward a future adventure you both imagine.', 300, '🧳',
      dream: true),
  TogetherTemplate('future_home', 'One Day, Our Home',
      'Create a shared dream for your future place.', 350, '🏡',
      dream: true),
  TogetherTemplate('shared_hobby', 'Try Something New',
      'Pick a new hobby or skill to explore together.', 220, '🎸',
      dream: true),
  TogetherTemplate('pet_day', 'A Special Pet Day',
      'Plan a celebration for your little furry companion.', 90, '🐾'),
];

class TogetherChoice {
  const TogetherChoice(this.key, this.question, this.options);
  final String key, question;
  final List<String> options;
}

const togetherDateQuestions = <String, List<TogetherChoice>>{
  'movie_kit': [
    TogetherChoice(
        'genre', 'What should we watch?', ['Comedy', 'Romance', 'Mystery']),
    TogetherChoice('snack', 'Pick our snack', ['Popcorn', 'Pizza', 'Fruit']),
    TogetherChoice(
        'time', 'When should we watch?', ['Tonight', 'Weekend', 'Someday']),
  ],
  'cooking_kit': [
    TogetherChoice('cuisine', 'Our cuisine', ['Italian', 'Asian', 'Comfort']),
    TogetherChoice('dish', 'Our main dish', ['Pasta', 'Noodles', 'Tacos']),
    TogetherChoice(
        'mood', 'How should we cook?', ['Teamwork', 'Surprise', 'Challenge']),
  ],
  'weekend_kit': [
    TogetherChoice('spot', 'Where should we go?', ['Park', 'Cafe', 'Home']),
    TogetherChoice('activity', 'What should we do?', ['Walk', 'Game', 'Movie']),
    TogetherChoice('vibe', 'Our vibe', ['Relaxed', 'Adventurous', 'Romantic']),
  ],
};

class TogetherGift {
  const TogetherGift(this.id, this.title, this.message, this.price, this.emoji);
  final String id, title, message, emoji;
  final int price;
}

const togetherGifts = <TogetherGift>[
  TogetherGift('hug', 'Big virtual hug',
      'Here is the biggest warm hug, just for you.', 15, '🫂'),
  TogetherGift('sparkle', 'Pocket of starlight',
      'You brighten my world, always.', 30, '✨'),
  TogetherGift('bouquet', 'Little flower bouquet',
      'If I could, I would bring you these today.', 50, '💐'),
];

TogetherTemplate? togetherTemplate(String id) {
  for (final item in togetherTemplates) {
    if (item.id == id) return item;
  }
  return null;
}

TogetherGift? togetherGift(String id) {
  for (final item in togetherGifts) {
    if (item.id == id) return item;
  }
  return null;
}

bool validTogetherDateChoices(String template, Map<String, String> answers) {
  final questions = togetherDateQuestions[template];
  if (questions == null || answers.length != questions.length) return false;
  for (final q in questions) {
    if (!q.options.contains(answers[q.key])) return false;
  }
  return true;
}
