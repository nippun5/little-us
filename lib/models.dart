class Question {
  final String title;
  final List<String> options;
  const Question(this.title, this.options);
}

const questions = [
  // ==========================================
// 1. FUTURE PLANS (10 Questions)
// ==========================================
  Question('Where would I ideally want us to retire?', [
    'A cozy cabin in the mountains',
    'A sunny house by the beach',
    'A lively apartment in a big city',
    'A quiet home in the countryside',
  ]),
  Question('What is my biggest priority for our next big vacation?', [
    'Total relaxation at a resort',
    'Exploring a new city and its culture',
    'Outdoor adventure and hiking',
    'A scenic road trip with lots of stops',
  ]),
  Question(
      'If we won the lottery tomorrow, what is the first thing I would want to buy?',
      [
        'Our dream house',
        'First-class tickets around the world',
        'A luxury car or boat',
        'Investments so we never work again',
      ]),
  Question(
      'What kind of pet would I most want to get together in the future?', [
    'A big, energetic dog',
    'A chill, cuddly cat',
    'A small, low-maintenance pet',
    'No pets—just us',
  ]),
  Question('How do I picture our ideal Sunday morning five years from now?', [
    'Sleeping in and making pancakes',
    'Going out for brunch and coffee',
    'Getting an early workout in together',
    'Reading or watching movies in bed',
  ]),
  Question('Which home upgrade would excite me the most?', [
    'A gourmet chef\'s kitchen',
    'A backyard pool or hot tub',
    'A dedicated home theater room',
    'A massive walk-in closet',
  ]),
  Question('What new skill would I love for us to learn together?', [
    'Cooking a new cuisine',
    'Speaking a foreign language',
    'Ballroom or salsa dancing',
    'A sport like tennis or golf',
  ]),
  Question('How do I want to celebrate our major anniversaries?', [
    'A romantic international trip',
    'A fancy dinner at a Michelin-star restaurant',
    'A quiet weekend getaway in a cabin',
    'Recreating our very first date',
  ]),
  Question('What is my dream milestone to hit in the next two years?', [
    'Buying or upgrading our home',
    'Hitting a major career goal',
    'Visiting a bucket-list country',
    'Saving up a huge emergency fund',
  ]),
  Question(
      'If we had to move to another country for a year, where would I pick?', [
    'Italy or Spain',
    'Japan or South Korea',
    'Australia or New Zealand',
    'England or Ireland',
  ]),

// ==========================================
// 2. PAST EXPERIENCES (10 Questions)
// ==========================================
  Question('What was my absolute worst job I\'ve ever had?', [
    'Retail or customer service',
    'Food service or waiting tables',
    'A boring office or desk job',
    'Manual labor or outdoor work',
  ]),
  Question('What kind of student was I in high school?', [
    'The overachiever',
    'The class clown',
    'The quiet observer',
    'The procrastinator who still passed',
  ]),
  Question('What is the most adventurous thing I did before meeting you?', [
    'Solo traveled somewhere new',
    'Tried an extreme sport like skydiving',
    'Moved to a new city alone',
    'Made a spontaneous career change',
  ]),
  Question('How did I usually spend my summers growing up?', [
    'At summer camp or playing sports',
    'Traveling with family',
    'Working a summer job',
    'Hanging out at home with friends',
  ]),
  Question('What was my biggest fashion regret from my teenage years?', [
    'A terrible haircut or hair dye',
    'Way too much graphic tees or hoodies',
    'Following a cringe trend',
    'Wearing clothes that didn\'t fit right',
  ]),
  Question('Which subject did I dread the most in school?', [
    'Math',
    'Science',
    'History',
    'English or Literature',
  ]),
  Question('What was my first-ever car like?', [
    'A reliable hand-me-down',
    'A beat-up clunker with quirks',
    'A decent used car I saved up for',
    'I didn\'t have a car until much later',
  ]),
  Question('What was the biggest lesson I learned from past relationships?', [
    'The importance of clear communication',
    'Never settling for less than I deserve',
    'Keeping my own independence',
    'Not ignoring early red flags',
  ]),
  Question('Which extracurricular activity was I most into growing up?', [
    'Team sports',
    'Music, band, or theater',
    'Art, writing, or clubs',
    'Video games or hanging out after school',
  ]),
  Question('What is a past injury or scar I have a funny story about?', [
    'A childhood bike or playground accident',
    'A sports-related injury',
    'A clumsy kitchen or household mishap',
    'I\'ve somehow avoided major injuries',
  ]),

// ==========================================
// 3. FAVORITE ITEMS (10 Questions)
// ==========================================
  Question('What is the one clothing item in my closet I wear way too much?', [
    'My favorite oversized hoodie',
    'A broken-in pair of jeans or leggings',
    'My go-to sneakers',
    'A comfy old t-shirt',
  ]),
  Question('Which tech gadget could I absolutely not live without?', [
    'My smartphone',
    'My headphones or earbuds',
    'My laptop or tablet',
    'My smartwatch or gaming console',
  ]),
  Question('What is my favorite scent for a candle or cologne/perfume?', [
    'Warm vanilla or amber',
    'Fresh linen or ocean breeze',
    'Woodsy cedar or pine',
    'Fruity or floral notes',
  ]),
  Question('What is my go-to beverage first thing in the morning?', [
    'Hot or iced coffee',
    'Tea or matcha',
    'Just plain ice water',
    'Juice or a smoothie',
  ]),
  Question('What is my favorite piece of furniture in our home?', [
    'The bed',
    'The couch',
    'My desk or workspace',
    'The dining table',
  ]),
  Question('If I\'m treating myself to a small splurge, what am I buying?', [
    'New clothes or shoes',
    'Skincare, makeup, or grooming products',
    'Books, games, or hobby gear',
    'Fancy snacks or a nice drink',
  ]),
  Question('What is my favorite season of the year?', [
    'Spring',
    'Summer',
    'Fall',
    'Winter',
  ]),
  Question('What kind of movie or TV genre do I always gravitate toward?', [
    'Comedy or sitcoms',
    'Action, sci-fi, or thrillers',
    'True crime or documentaries',
    'Romance or drama',
  ]),
  Question('What is my favorite accessory to wear when going out?', [
    'A nice watch or bracelet',
    'Sunglasses',
    'A specific bag or jacket',
    'Earrings, rings, or a necklace',
  ]),
  Question('What is my favorite way to unwind after a long day?', [
    'Binge-watching a comfort show',
    'Taking a hot shower or bath',
    'Scrolling on my phone in silence',
    'Listening to music or a podcast',
  ]),

// ==========================================
// 4. NOSTALGIA (10 Questions)
// ==========================================
  Question('What was my favorite childhood cartoon or TV show?', [
    'SpongeBob or Nickelodeon classics',
    'Disney Channel sitcoms',
    'Pokemon or anime',
    'Cartoon Network classics',
  ]),
  Question('Which retro video game or toy brings back the best memories?', [
    'Mario Kart or Nintendo games',
    'LEGOs or building sets',
    'Board games like Monopoly or Clue',
    'Outdoor toys like bikes or scooters',
  ]),
  Question('What childhood snack do I still secretly crave?', [
    'Fruit snacks or Gushers',
    'Lunchables or Dino Nuggets',
    'Sugary breakfast cereal',
    'Dunkaroos or Cosmic Brownies',
  ]),
  Question('What kind of music defined my middle/high school era?', [
    'Pop-punk or emo rock',
    '2000s/2010s pop hits',
    'Hip-hop and R&B',
    'Country or classic rock',
  ]),
  Question('What was my favorite holiday as a kid?', [
    'Christmas or winter holidays',
    'Halloween',
    'My birthday',
    'Thanksgiving or Fourth of July',
  ]),
  Question('Which childhood movie could I probably still quote from memory?', [
    'A classic Disney animated movie',
    'A Pixar favorite like Toy Story or Shrek',
    'Harry Potter or Star Wars',
    'A 90s/2000s family comedy',
  ]),
  Question(
      'What was my favorite thing to do on a snow day or rainy day as a kid?', [
    'Build a blanket fort',
    'Play video games all day',
    'Watch movies with hot chocolate',
    'Go outside and play in the snow/rain',
  ]),
  Question('Which old-school trend do I secretly miss?', [
    'Renting movies from a video store',
    'Flip phones and T9 texting',
    'Burning CDs and making mixtapes',
    'Early internet and AIM/MySpace',
  ]),
  Question('What was my favorite bedtime story or book series growing up?', [
    'Harry Potter or Percy Jackson',
    'Goosebumps or mystery books',
    'Picture books like Dr. Seuss',
    'Comic books or graphic novels',
  ]),
  Question('What smell instantly takes me back to my childhood?', [
    'Freshly cut grass',
    'A specific home-cooked meal',
    'Sunscreen and pool chlorine',
    'Rain on hot pavement',
  ]),

// ==========================================
// 5. MEMORIES (10 Questions)
// ==========================================
  Question('What was my very first impression of you when we met?', [
    'I was immediately attracted to you',
    'I thought you were super funny',
    'I was a little intimidated or nervous',
    'I felt an instant sense of comfort',
  ]),
  Question('Which of our dates do I think about the most?', [
    'Our very first date',
    'A spontaneous, unplanned outing',
    'A fancy dinner or dressed-up night',
    'A cozy stay-at-home date night',
  ]),
  Question('When did I first realize I was falling in love with you?', [
    'During a deep, late-night conversation',
    'When you made me laugh hysterically',
    'When you took care of me or did something sweet',
    'It was a slow realization over time',
  ]),
  Question('What is my favorite trip or getaway we\'ve taken together?', [
    'Our first trip away together',
    'A beach or warm-weather vacation',
    'A city or sightseeing trip',
    'A road trip or weekend cabin stay',
  ]),
  Question(
      'What is the funniest moment we\'ve shared that still makes me laugh?', [
    'A travel or navigation disaster',
    'An inside joke that went too far',
    'A cooking fail or messy moment',
    'A random late-night delirium laugh',
  ]),
  Question('Which gift you\'ve given me meant the absolute most?', [
    'Something handmade or deeply personal',
    'Something practical I use every day',
    'An experience or tickets to an event',
    'A surprise gift for no reason at all',
  ]),
  Question('What is a small, everyday memory of us that I secretly cherish?', [
    'Singing in the car together',
    'Grocery shopping or running errands',
    'Cooking dinner side by side',
    'Falling asleep on the couch together',
  ]),
  Question('Which photo of us is my absolute favorite?', [
    'A dressed-up photo from a special event',
    'A candid, laughing vacation shot',
    'A goofy selfie we took at home',
    'One of our earliest photos together',
  ]),
  Question('What was our biggest hurdle that made us stronger as a couple?', [
    'Navigating a big move or life change',
    'Learning how to communicate during arguments',
    'Getting through a stressful work/school season',
    'Handling long distance or busy schedules',
  ]),
  Question('What is the most romantic thing you\'ve ever done for me?', [
    'Planned a thoughtful surprise date',
    'Wrote me a heartfelt card or message',
    'Showed up for me when I had a terrible day',
    'Remembered a tiny detail I mentioned once',
  ]),

// ==========================================
// 6. FOODS (10 Questions)
// ==========================================
  Question('What is my absolute favorite type of takeout?', [
    'Thai or Chinese',
    'Sushi or Japanese',
    'Mexican or Tacos',
    'Pizza or Italian',
  ]),
  Question('How do I like my eggs cooked?', [
    'Scrambled',
    'Sunny-side up or over-easy',
    'Omelette or poached',
    'I don\'t really like eggs',
  ]),
  Question('What is my go-to movie theater snack?', [
    'Buttered popcorn',
    'Sour or gummy candy',
    'Chocolate or M&Ms',
    'Nachos or a pretzel',
  ]),
  Question(
      'If I could only eat one dessert for the rest of my life, what would it be?',
      [
        'Warm chocolate chip cookies or brownies',
        'Ice cream or gelato',
        'Cheesecake or pie',
        'Tiramisu or a fruit tart',
      ]),
  Question('What is my spice tolerance level?', [
    'Mild—no heat please',
    'Medium—a little kick is nice',
    'Spicy—bring on the hot sauce',
    'Extra spicy—I want to sweat',
  ]),
  Question('What is the one food I absolutely refuse to eat?', [
    'Seafood or shellfish',
    'Mushrooms or olives',
    'Cilantro, onions, or tomatoes',
    'Organ meats or blue cheese',
  ]),
  Question('What is my ideal breakfast on a weekend?', [
    'Sweet—pancakes, waffles, or French toast',
    'Savory—bacon, eggs, and hash browns',
    'A breakfast burrito or bagel sandwich',
    'Just coffee and something light',
  ]),
  Question('Which pizza topping is a must-have for me?', [
    'Classic pepperoni',
    'Extra cheese or Margherita',
    'Loaded with veggies',
    'BBQ chicken, pineapple, or specialty',
  ]),
  Question('What is my favorite late-night craving?', [
    'Salty chips or fries',
    'Something sweet like cereal or ice cream',
    'Leftovers straight from the fridge',
    'Fast food drive-thru',
  ]),
  Question('What is my go-to drink order at a bar or nice restaurant?', [
    'A craft cocktail or margarita',
    'Wine (red, white, or rosé)',
    'Beer, cider, or seltzer',
    'A mocktail or soda',
  ]),

// ==========================================
// 7. FLIRTY AND SPICY (10 Questions)
// ==========================================
  Question(
      'What is the quickest way for you to turn me on without touching me?', [
    'A flirty or spicy text during the day',
    'Giving me intense eye contact from across the room',
    'Whispering something bold in my ear',
    'Seeing you dressed up and confident',
  ]),
  Question('Which part of your body am I most obsessed with?', [
    'Your eyes and smile',
    'Your hands and arms',
    'Your chest or back',
    'Your butt or legs',
  ]),
  Question('What kind of outfit on you drives me completely crazy?', [
    'Dressed to the nines for a night out',
    'Comfy loungewear or my clothes',
    'Athletic wear or gym clothes',
    'Lingerie or nothing at all',
  ]),
  Question(
      'Where is the most adventurous place I\'d want to sneak a make-out session?',
      [
        'In the backseat of a car',
        'At a crowded bar or party',
        'On a secluded beach or hiking trail',
        'In an elevator or dressing room',
      ]),
  Question('What is my favorite time of day to get spicy?', [
    'First thing in the morning',
    'A spontaneous afternoon quickie',
    'Late at night before bed',
    'Right after a shower',
  ]),
  Question('Which kind of kiss is my absolute favorite?', [
    'Slow, deep, and passionate',
    'Playful with a little bit of biting',
    'Soft kisses down my neck',
    'Quick, surprise kisses throughout the day',
  ]),
  Question('How do I feel about dirty talk?', [
    'Love it—the bolder, the better',
    'I like it subtle and teasing',
    'I prefer hearing it more than saying it',
    'I\'d rather let body language do the talking',
  ]),
  Question(
      'What is my favorite way to build tension before getting into bed?', [
    'A long, teasing massage',
    'Flirting and touching all night on a date',
    'Drinking wine and playing a flirty game',
    'Jumping straight into it with no waiting',
  ]),
  Question(
      'What is a subtle thing you do that I find unexpectedly attractive?', [
    'When you\'re super focused on a task',
    'When you\'re driving with one hand',
    'When you\'re cooking or taking charge',
    'When you\'re just waking up with messy hair',
  ]),
  Question(
      'If we had a whole hotel weekend to ourselves, what would I want to do first?',
      [
        'Not leave the bed for the first few hours',
        'Order room service and pop champagne',
        'Take a long, steamy shower together',
        'Go out for drinks to build the anticipation',
      ]),

// ==========================================
// 8. INTIMATES (10 Questions)
// ==========================================
  Question('What is my primary love language?', [
    'Physical Touch',
    'Words of Affirmation',
    'Quality Time',
    'Acts of Service or Receiving Gifts',
  ]),
  Question('When I\'m stressed or overwhelmed, what do I need from you most?', [
    'Just listen and let me vent',
    'Give me a long hug and hold me',
    'Help me brainstorm solutions',
    'Distract me and make me laugh',
  ]),
  Question('What makes me feel the most emotionally safe with you?', [
    'Knowing I can be completely myself without judgment',
    'How you stay calm during disagreements',
    'Your consistency and keeping your promises',
    'When you open up and are vulnerable with me',
  ]),
  Question('What is my biggest secret insecurity that you help soothe?', [
    'Worrying about my appearance',
    'Feeling like I\'m not doing enough in life',
    'Overthinking what other people think of me',
    'Fear of letting the people I love down',
  ]),
  Question('What is my favorite way to cuddle?', [
    'Being the little spoon',
    'Being the big spoon',
    'Head on your chest while watching TV',
    'Tangled legs and holding hands',
  ]),
  Question('What is the deepest compliment you could ever give me?', [
    'Telling me I make your life better',
    'Praising my mind, humor, or personality',
    'Telling me you\'re proud of who I\'m becoming',
    'Telling me how much you desire me',
  ]),
  Question('How do I prefer to resolve an argument between us?', [
    'Talk it out immediately until it\'s solved',
    'Take 20 minutes to cool off, then talk',
    'Have a calm, structured conversation',
    'Break the tension with humor and a hug',
  ]),
  Question('What is something I value most about our relationship?', [
    'How much we laugh together',
    'Our deep trust and loyalty',
    'How well we support each other\'s dreams',
    'Our physical and emotional chemistry',
  ]),
  Question('When do I feel the closest to you?', [
    'During pillow talk late at night',
    'When we\'re traveling and exploring together',
    'When we\'re doing nothing at all in comfortable silence',
    'When we overcome a tough challenge as a team',
  ]),
  Question('What is one thing I want you to always remember about me?', [
    'That I love you even when I\'m grumpy',
    'That I notice all the little things you do',
    'That I\'m always in your corner',
    'That you\'re my favorite person in the world',
  ]),

// ==========================================
// 9. DAILY HABITS & QUIRKS (10 Questions)
// ==========================================
  Question('What is my morning routine personality?', [
    'Up with the first alarm, ready to go',
    'Hits snooze at least three times',
    'Don\'t talk to me until I\'ve had coffee',
    'Scrolls in bed for 30 minutes',
  ]),
  Question('How do I behave when I\'m hungry (hangry)?', [
    'I get noticeably grumpy and short',
    'I get quiet and low-energy',
    'I become totally indecisive about what to eat',
    'I stay pretty chill until food arrives',
  ]),
  Question('What is my worst little habit around the house?', [
    'Leaving half-empty water cups everywhere',
    'Dropping clothes on the floor or chair',
    'Forgetting to turn off lights or close cabinets',
    'Leaving dishes in the sink',
  ]),
  Question('How do I pack for a trip?', [
    'Days in advance with a detailed checklist',
    'The night before, pretty organized',
    'Last-minute panic throwing things in a bag',
    'Way overpacked "just in case"',
  ]),
  Question('What is my texting style when we\'re apart?', [
    'Instant replier with lots of emojis',
    'Sends multiple short texts in a row',
    'Takes a while to reply, then sends a paragraph',
    'Prefers a quick phone call over texting',
  ]),
  Question('How do I sleep at night?', [
    'Starfish taking up the whole bed',
    'Curled up in a ball under all the blankets',
    'Flat on my back or stomach, barely moving',
    'Tossing, turning, and stealing the covers',
  ]),
  Question('What is my role when we\'re driving somewhere together?', [
    'The dedicated driver',
    'The passenger princess / DJ',
    'The backseat navigator',
    'Asleep within 20 minutes',
  ]),
  Question('How do I react when we\'re running late?', [
    'Full-blown stress mode',
    'Calmly rushing everyone out the door',
    'Unbothered—we\'ll get there when we get there',
    'I\'m usually the reason we\'re late',
  ]),
  Question('What am I most likely doing when I have 15 minutes of free time?', [
    'Scrolling TikTok, Instagram, or Reddit',
    'Doing a quick chore or tidying up',
    'Playing a quick mobile game',
    'Staring into space recharging my brain',
  ]),
  Question('How do I handle being sick with a cold?', [
    'Total baby—I need soup and cuddles',
    'Stubbornly pretending I\'m fine',
    'Sleeping for 18 hours straight',
    'Taking every medicine in the cabinet',
  ]),
];
List<Question> dailyQuestions(String day) {
  final date = DateTime.parse('${day}T00:00:00Z');
  final offset = (date.millisecondsSinceEpoch ~/ 86400000 % 30) * 3;
  return questions.sublist(offset, offset + 3);
}

String utcDay() => DateTime.now().toUtc().toIso8601String().substring(0, 10);

class Decoration {
  final String id, name, caption;
  final int price;
  const Decoration(this.id, this.name, this.caption, this.price);
}

const decorations = [
  Decoration('peach', 'Peach daydream', 'A little warmth for your sofa', 0),
  Decoration('lilac', 'Lavender afternoon', 'A softer shade of together', 60),
  Decoration('mint', 'Matcha morning', 'Fresh, calm, and perfectly us', 60),
  Decoration('rose', 'Rose-colored days', 'A room with a little romance', 90),
];
