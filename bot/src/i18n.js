// All user-facing text. Add a language by adding a key to `strings` and `languages`.
// Only English is filled in; other languages fall back to English until translated.
export const languages = { en: 'English' /* , am: '…', om: '…' */ };

const strings = {
  en: {
    chooseLang: 'Welcome to Menged. Which language?',
    askVoice: 'Do you want voice messages?',
    yes: 'Yes', no: 'No',
    ready: 'All set. Send /trip to start.',
    askFrom: 'Where are you starting?',
    shareLoc: 'Share my location',
    askTo: 'Where are you going?',
    pickPlace: 'Which one?',
    noMatch: "I couldn't find that place. Try another name.",
    confirm: (a, b, m) => `${a} to ${b}, about ${m} minutes. Start?`,
    start: 'Start', change: 'Change',
    shareLive: 'Please share your live location for the trip.',
    howTo: 'Tap the paperclip, choose Location, then Share live location.',
    started: 'Trip started. I will guide you.',
    whereAmI: 'Where am I?', timeLeft: 'Time left',
    nearby: 'Nearby restaurants', stop: 'Stop trip',
    confirmStop: 'End this trip?', stopYes: 'Yes, stop', stopNo: 'No, continue',
    stopped: 'Trip ended.',
    arrived: (p) => `You have arrived at ${p}.`,
    rate: 'Rate this trip', newTrip: 'New trip',
    rateAsk: 'How was your trip?', thanks: 'Thank you.',
    noTrip: 'No trip is running. Send /trip to start.',
    noLocation: 'I do not have your location yet. Please share live location.',
    left: (km, m) => `${km} km left, about ${m} minutes.`,
    noNearby: 'No restaurants found nearby.',
    backendDown: 'I cannot reach the guide service. Please try again soon.',
    lostLoc: 'I lost your location. Please check live location sharing.',
  },
};
export const t = (lang, key, ...args) => {
  const v = (strings[lang] ?? strings.en)[key] ?? strings.en[key];
  return typeof v === 'function' ? v(...args) : v;
};
