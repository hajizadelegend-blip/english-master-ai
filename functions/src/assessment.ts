import { HttpsError } from "firebase-functions/v2/https";

export type AssessmentQuestion = {
  id: string;
  category: string;
  prompt: string;
  options: string[];
  correctIndex: number;
  points: number;
};

// The initial trusted bank mirrors the current Flutter daily-test content for days 1-5.
// Correct answers remain in this server-only module and are never returned by getDailyAssessment.
const bank: Record<number, AssessmentQuestion[]> = {
  1: [
    { id: "d1-grammar", category: "Grammar", prompt: "Choose the correct sentence.", options: ["She are happy.", "She is happy.", "She am happy."], correctIndex: 1, points: 15 },
    { id: "d1-vocabulary", category: "Vocabulary", prompt: "What does “thank you” express?", options: ["Gratitude", "Anger", "Goodbye"], correctIndex: 0, points: 15 },
    { id: "d1-listening", category: "Listening", prompt: "Text-based listening check: “Sara is from Herat.” Where is Sara from?", options: ["Kabul", "Herat", "London"], correctIndex: 1, points: 15 },
    { id: "d1-reading", category: "Reading", prompt: "Read: “Omar is a student.” What is Omar?", options: ["A teacher", "A student", "A doctor"], correctIndex: 1, points: 15 },
    { id: "d1-speaking", category: "Speaking", prompt: "Which is the best greeting when meeting someone?", options: ["Good morning!", "I am sorry.", "Thank you."], correctIndex: 0, points: 20 },
    { id: "d1-writing", category: "Writing", prompt: "Choose a correct self-introduction.", options: ["My name are Ali.", "I name Ali.", "My name is Ali."], correctIndex: 2, points: 20 },
  ],
  2: [
    { id: "d2-grammar", category: "Grammar", prompt: "Choose the correct sentence.", options: ["This are my pen.", "This is my pen.", "These is my pen."], correctIndex: 1, points: 15 },
    { id: "d2-vocabulary", category: "Vocabulary", prompt: "What does “brother” mean?", options: ["خواهر", "مادر", "برادر"], correctIndex: 2, points: 15 },
    { id: "d2-listening", category: "Listening", prompt: "Text-based check: “Mina has two sisters.” How many sisters?", options: ["One", "Two", "Three"], correctIndex: 1, points: 15 },
    { id: "d2-reading", category: "Reading", prompt: "Read: “Laila lives with her parents.” Who does she live with?", options: ["Her parents", "Her friends", "Her teacher"], correctIndex: 0, points: 15 },
    { id: "d2-speaking", category: "Speaking", prompt: "Choose a clear sentence about a friend.", options: ["This is my friend.", "Friend my this.", "This my friend is?"], correctIndex: 0, points: 20 },
    { id: "d2-writing", category: "Writing", prompt: "Choose the correct sentence.", options: ["I has a sister.", "I have a sister.", "I having sister."], correctIndex: 1, points: 20 },
  ],
  3: [
    { id: "d3-grammar", category: "Grammar", prompt: "Choose the correct sentence.", options: ["There is two rooms.", "There are two rooms.", "There are a room."], correctIndex: 1, points: 15 },
    { id: "d3-vocabulary", category: "Vocabulary", prompt: "What does “bedroom” mean?", options: ["اتاق خواب", "آشپزخانه", "باغچه"], correctIndex: 0, points: 15 },
    { id: "d3-listening", category: "Listening", prompt: "Text-based check: “The table is in the kitchen.” Where is the table?", options: ["Bedroom", "Garden", "Kitchen"], correctIndex: 2, points: 15 },
    { id: "d3-reading", category: "Reading", prompt: "Read: “There are two bedrooms.” How many bedrooms?", options: ["One", "Two", "Three"], correctIndex: 1, points: 15 },
    { id: "d3-speaking", category: "Speaking", prompt: "Choose the correct phrase for three chairs.", options: ["There are three chairs.", "There is three chairs.", "There are a chair."], correctIndex: 0, points: 20 },
    { id: "d3-writing", category: "Writing", prompt: "Choose a correct room description.", options: ["There is a bed in my room.", "There are a bed in my room.", "There is bed my room."], correctIndex: 0, points: 20 },
  ],
  4: [
    { id: "d4-grammar", category: "Grammar", prompt: "Choose the correct sentence.", options: ["He study every day.", "He studies every day.", "He studying every day."], correctIndex: 1, points: 15 },
    { id: "d4-vocabulary", category: "Vocabulary", prompt: "What does “wake up” mean?", options: ["خوابیدن", "بیدار شدن", "صبحانه خوردن"], correctIndex: 1, points: 15 },
    { id: "d4-listening", category: "Listening", prompt: "Text-based check: “Mina studies English in the evening.” When does she study?", options: ["In the morning", "At noon", "In the evening"], correctIndex: 2, points: 15 },
    { id: "d4-reading", category: "Reading", prompt: "Read: “Omid walks to school.” How does he go?", options: ["By bus", "By car", "On foot"], correctIndex: 2, points: 15 },
    { id: "d4-speaking", category: "Speaking", prompt: "Choose the correct routine sentence.", options: ["She studies at night.", "She study at night.", "She studying at night."], correctIndex: 0, points: 20 },
    { id: "d4-writing", category: "Writing", prompt: "Choose a correct sentence.", options: ["I studies English.", "I study English every day.", "I studying English."], correctIndex: 1, points: 20 },
  ],
  5: [
    { id: "d5-grammar", category: "Grammar", prompt: "Choose the correct phrase.", options: ["an rice", "some rice", "a rice"], correctIndex: 1, points: 15 },
    { id: "d5-vocabulary", category: "Vocabulary", prompt: "What does “water” mean?", options: ["چای", "نان", "آب"], correctIndex: 2, points: 15 },
    { id: "d5-listening", category: "Listening", prompt: "Text-based listening check: “Can I have a cup of tea?” What does the customer order?", options: ["Tea", "Coffee", "Juice"], correctIndex: 0, points: 15 },
    { id: "d5-reading", category: "Reading", prompt: "Menu: “rice, soup, tea, water”. Which drink is listed?", options: ["Milkshake", "Tea", "Soda"], correctIndex: 1, points: 15 },
    { id: "d5-speaking", category: "Speaking", prompt: "Choose the correct sentence.", options: ["I likes tea.", "I like tea.", "I liking tea."], correctIndex: 1, points: 20 },
    { id: "d5-writing", category: "Writing", prompt: "Choose a polite request.", options: ["Can I have some water, please?", "Give water now.", "I water have."], correctIndex: 0, points: 20 },
  ],
};

export function getAssessmentQuestions(day: number) {
  const questions = bank[day];
  if (!questions) {
    throw new HttpsError("failed-precondition", "This day is not yet available in the server question bank.");
  }
  return questions.map(({ id, category, prompt, options, points }) => ({
    id, category, prompt, options: [...options], points,
  }));
}

export function gradeDailyAssessment(day: number, answers: unknown): { score: number; passed: boolean } {
  const questions = bank[day];
  if (!questions) {
    throw new HttpsError("failed-precondition", "This day is not yet available in the server question bank.");
  }
  if (answers === null || typeof answers !== "object" || Array.isArray(answers)) {
    throw new HttpsError("invalid-argument", "Answers must be an object keyed by question ID.");
  }
  const submitted = answers as Record<string, unknown>;
  const expectedIds = questions.map((question) => question.id).sort();
  const submittedIds = Object.keys(submitted).sort();
  if (expectedIds.length !== submittedIds.length ||
      expectedIds.some((id, index) => id !== submittedIds[index])) {
    throw new HttpsError("invalid-argument", "Submit exactly one answer for every question.");
  }
  let score = 0;
  for (const question of questions) {
    const answer = submitted[question.id];
    if (typeof answer !== "number" || !Number.isInteger(answer) ||
        answer < 0 || answer >= question.options.length) {
      throw new HttpsError("invalid-argument", "An answer selection is invalid.");
    }
    if (answer === question.correctIndex) score += question.points;
  }
  return { score, passed: score >= 70 };
}
