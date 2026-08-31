# Mind-Mender App
### (AI-Driven Chatbot that Recognizes Emotion & Offers Mental Health Support)

Mind-Mender is a mobile application designed to support mental well-being. It
detects how a user is feeling from what they type, using a fine-tuned BERT
emotion-classification model, and responds with real-time, personalized
recommendations, an empathetic AI chat companion, and a consent-gated
emergency support flow for moments of crisis.

## Features

- **Emotion detection** — every message is run through a fine-tuned BERT
  model to classify the user's emotional state (joy, sadness, anger,
  anxiety, and more), which drives the recommendations the app gives back.
- **Empathetic AI chatbot** — once the conversation is underway, replies are
  generated through an LLM (Mixtral, via Together.ai) prompted to respond
  with warmth and practical support rather than generic canned lines.
- **Suicide-risk detection** — a second, dedicated BERT model screens every
  message for high-risk language. If risk crosses a threshold, the app
  surfaces a consent dialog offering to connect the user to a helpline or
  their saved emergency contact — nothing is contacted without explicit
  consent.
- **Nearby therapist finder** — when a user asks for help, the app can show
  therapists near their current location on an interactive map (Google
  Maps + Places API).
- **Emergency contacts & helplines** — users set an emergency contact at
  signup; helplines are configurable server-side and served to the app
  on request.
- **Admin dashboard** — a separate in-app view for administrators to:
  - monitor system-wide stats (user count, total predictions, emotion
    distribution)
  - manage the recommendation library per emotion (add/edit/delete)
  - manage emergency contacts and helpline entries
- **Firebase-backed accounts** — signup/login, user records, and
  moderation data are stored in Firestore.

## Tech stack

| Layer | Technology |
|---|---|
| Frontend | Flutter (Dart), Google Maps Flutter, Geolocator |
| Backend | Python, Flask, Flask-CORS |
| ML | PyTorch, Hugging Face Transformers (fine-tuned BERT ×2 — emotion & suicide-risk) |
| Chatbot | Together.ai (Mixtral-8x7B-Instruct) |
| Data | Firebase / Firestore |
| Maps | Google Maps SDK, Google Places API |

## Project structure

```
Mind-Mender/
├── Frontend/          # Flutter app
│   ├── lib/
│   │   ├── main.dart              # Auth, chat, and therapist-map screens
│   │   └── screens/admin/         # Admin dashboard, monitoring, recommendations, emergency mgmt
│   └── ...                        # Standard Flutter project (android/, ios/, web/, etc.)
└── Backend/           # Flask API
    ├── app.py                     # Core routes: signup, login, predict, chat, emergency
    └── admin_routes.py            # Admin-only routes (auth-gated via Firebase ID token)
```

## Running it locally

**Backend**

```bash
cd Backend
pip install flask flask_cors firebase_admin requests torch transformers
python app.py
```

You'll need your own fine-tuned emotion/suicide-risk BERT model directories
and a Firebase `serviceAccountKey.json` — update the paths in `app.py`
accordingly. The server listens on port `5001`.

**Frontend**

```bash
cd Frontend
flutter pub get
flutter run
```

Point `baseUrl` in `lib/main.dart` at wherever your backend is running
(e.g. `http://10.0.2.2:5001` for the Android emulator, or your machine's
LAN IP for a physical device).

## Disclaimer

This app can surface crisis-support resources, but it is not a substitute
for professional mental health care or emergency services. If you or
someone you know is in immediate danger, please contact local emergency
services or a crisis helpline directly.
