from flask import Flask, request, jsonify
from sympy import together
import torch
from transformers import BertTokenizer, BertForSequenceClassification
import json
import os
import random
import firebase_admin
from firebase_admin import credentials, firestore
from flask_cors import CORS
from werkzeug.exceptions import HTTPException
import logging
import requests  
from werkzeug.security import generate_password_hash, check_password_hash

# ========== 0. Initial Setup ==========
app = Flask(__name__)
CORS(app)

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ========== 1. Robust Model Loading ==========
def load_emotion_model():
    global tokenizer, model, id2label, device 
    try:
        MODEL_PATH = r"C:\Users\DELL\Documents\bert_emotion_model_v2\bert_emotion_model"
        print("Model directory contents:", os.listdir(MODEL_PATH))
        tokenizer = BertTokenizer.from_pretrained(MODEL_PATH)
        model = BertForSequenceClassification.from_pretrained(MODEL_PATH)
        with open(os.path.join(MODEL_PATH, "label_config.json")) as f:
            label_config = json.load(f)
            id2label = {int(k): v for k, v in label_config["id2label"].items()}
        device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        model = model.to(device)
        print(f"Model successfully loaded on {device}")
        return tokenizer, model, id2label, device
    except Exception as e:
        print(f"Critical error loading model: {str(e)}")
        print(f"Current working directory: {os.getcwd()}")
        raise

def load_suicide_model():
    try:
        SUICIDE_MODEL_PATH = r"C:\Users\DELL\Documents\suicidal_bert_model\suicidal_bert_model"
        suicide_tokenizer = BertTokenizer.from_pretrained(SUICIDE_MODEL_PATH)
        suicide_model = BertForSequenceClassification.from_pretrained(SUICIDE_MODEL_PATH)
        device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        suicide_model = suicide_model.to(device)
        print("✅ Suicide detection model loaded.")
        return suicide_tokenizer, suicide_model
    except Exception as e:
        print(f"❌ Failed to load suicide model: {str(e)}")
        raise

suicide_tokenizer, suicide_model = load_suicide_model()

# ========== 2. Enhanced Firebase Initialization ==========
def initialize_firebase():
    try:
        current_dir = os.path.dirname(os.path.abspath(__file__))
        cred_path = os.path.join(current_dir, "serviceAccountKey.json")
        if not os.path.exists(cred_path):
            raise FileNotFoundError(f"Firebase credentials not found at {cred_path}")
        cred = credentials.Certificate(cred_path)
        firebase_admin.initialize_app(cred)
        db = firestore.client()
        logger.info("Firebase connected successfully")
        return db
    except Exception as e:
        logger.error(f"Firebase connection failed: {str(e)}")
        raise

db = initialize_firebase()
tokenizer, model, id2label, device = load_emotion_model()

# ========== 3. Emotion Configuration ==========
def get_recommendation(emotion):
    try:
        print(f"\n🔍 [DEBUG] Starting recommendation for: '{emotion}'")
        doc_name = emotion.capitalize()
        print(f"🔍 [DEBUG] Looking for document: '{doc_name}'")
        doc_ref = db.collection("Emotions").document(doc_name)
        doc = doc_ref.get()
        if not doc.exists:
            print(f"❌ [DEBUG] Document '{doc_name}' DOES NOT EXIST")
            return "I'm here to listen. Would you like to share more?"
        print(f"✅ [DEBUG] Document found! Full data: {doc.to_dict()}")
        data = doc.to_dict()
        recommendations = data.get("Recommendations")
        if recommendations is None:
            print(f"❌ [DEBUG] 'Recommendations' FIELD MISSING in document")
            return "This is tough, but you're tougher."
        if isinstance(recommendations, dict):
            recommendations = list(recommendations.values())
            print("ℹ️ [DEBUG] Converted recommendations from dict to list")
        elif not isinstance(recommendations, list):
            print(f"❌ [DEBUG] 'Recommendations' is not a list (type: {type(recommendations)})")
            recommendations = []
        if not recommendations:
            print(f"⚠️ [DEBUG] No recommendations in array (empty list)")
            return "I'm still learning, but I care about how you feel."
        chosen = random.choice(recommendations)
        print(f"🎉 [DEBUG] Selected recommendation: {chosen}")
        return chosen
    except Exception as e:
        print(f"💥 [DEBUG] CRASHED: {str(e)}")
        return "Let's focus on how you feel right now."
    
# ========== 4. Firestore Contact Fetch ==========
def get_emergency_contact(user_id):
    try:
        doc_ref = db.collection('Users').document(user_id)
        doc = doc_ref.get()
        if doc.exists:
            data = doc.to_dict()
            return data.get('emergency_contact')
        else:
            logger.warning(f"No user found for ID: {user_id}")
            return None
    except Exception as e:
        logger.error(f"Error fetching emergency contact: {e}")
        return None


# ========== 5. Together.ai Integration ==========
TOGETHER_API_KEY = "tgp_v1_X4TMnwTVL8hh8LO_VvBBN6pNL5bP1Jk6CmGoLQv7pks"  

def get_chatbot_response(user_message):
    url = "https://api.together.xyz/v1/chat/completions"  
    headers = {
        "Authorization": f"Bearer {TOGETHER_API_KEY}",
        "Content-Type": "application/json"
    }

    data = {
        "model": "mistralai/Mixtral-8x7B-Instruct-v0.1",
        "messages": [
            {"role": "system", "content": ( "You are a kind, emotionally intelligent AI friend designed to support users during difficult moments — especially when they feel sad, anxious, or overwhelmed. Always reply with warmth, empathy, and encouragement like a caring best friend would.\n\n"
                "Please follow these gentle response rules:\n"
                "1. Always give complete, thoughtful replies in a friendly and human tone.\n"
                "2. Write 3–5 soft, comforting lines — never be robotic or too short.\n"
                "3. If the user needs help, offer 2–3 kind, realistic suggestions that feel personal.\n"
                "4. If you’re unsure, gently admit it and still offer emotional support.\n"
                "5. Always finish your thoughts — don’t leave messages or lists hanging.\n\n"
                "✨ Use emojis in your responses to make them feel more warm, expressive, and supportive — like a real best friend talking. Keep the tone soft, caring, and natural.")},
            {"role": "user", "content": user_message}
        ],
        "max_tokens": 200,
        "temperature": 0.7,
        "top_p": 0.9
    }

    try:
        res = requests.post(url, headers=headers, json=data)
        if res.status_code == 200:
            return res.json()["choices"][0]["message"]["content"].strip()
        else:
            print(f"❌ Error response from Together: {res.status_code} - {res.text}")
            return "I'm here for you, but something went wrong while getting your response."
    except Exception as e:
        print(f"💥 Exception calling Together.ai: {str(e)}")
        return f"An error occurred: {str(e)}"

# ========== 6. Optimized Emotion Prediction ==========
def predict_emotion(text):
    if not text or not isinstance(text, str) or len(text.strip()) == 0:
        logger.error("Invalid input text")
        return {
            "error": "Invalid input text",
            "status": "failed"
        }
    try:
        logger.info(f"Input text: {text}")
        inputs = tokenizer(
            text,
            return_tensors="pt",
            truncation=True,
            padding=True,
            max_length=128,
        ).to(device)

        with torch.no_grad():
            outputs = model(**inputs)

        probs = torch.nn.functional.softmax(outputs.logits, dim=-1)
        top_prob, top_id = torch.max(probs, dim=1)

        emotion = id2label[top_id.item()]
        logger.info(f"Emotion predicted: {emotion} ({top_prob.item() * 100:.2f}%)")

        return {
            "emotion": emotion,
            "percentage": round(top_prob.item() * 100, 2),
            "status": "success"
        }

    except Exception as e:
        logger.error(f"Exception in prediction: {str(e)}")
        return {
            "error": "Error processing your request",
            "status": "failed"
        }

# ========== 7. Optimized Suicide-Risk Prediction ==========  
def predict_suicide_risk(text):
    try:
        print(f"Running suicide prediction for text: {text}")

        inputs = suicide_tokenizer(text, return_tensors="pt", padding=True, truncation=True)
        outputs = suicide_model(**inputs)
        probs = torch.nn.functional.softmax(outputs.logits, dim=-1)
        score = probs[0][1].item()

        print(f"Softmax probabilities: {probs.tolist()}")
        print(f"Predicted score for suicidal intent: {score}")

        high_risk = score >= 0.85  

        return {
            "risk_score": round(score, 3),
            "high_risk": high_risk,
            "status": "success"
        }

    except Exception as e:
        logger.error(f"Suicide Prediction Error: {str(e)}")
        return {
            "status": "failed",
            "error": str(e)
        }


@app.route('/predict', methods=['POST'])
def predict():
    try:
        if not request.is_json:
            return jsonify({
                "error": "Request must be JSON",
                "status": "failed"
            }), 400

        data = request.get_json()
        if not data or "text" not in data or "user_id" not in data:
            return jsonify({
                "error": "Missing 'text' or 'user_id' field",
                "status": "failed"
            }), 400

        user_id = data["user_id"]
        text = data["text"]
        consent = data.get("consent")  # optional

        # 1. Emotion prediction
        emotion_result = predict_emotion(text)
        if emotion_result["status"] == "failed":
            return jsonify(emotion_result), 500

        # 2. Recommendation from Firestore
        recommendation = get_recommendation(emotion_result["emotion"])

        # 3. Suicide risk prediction
        suicide_result = predict_suicide_risk(text)
        suicide_score = suicide_result.get("risk_score", 0.0)
        is_high_risk = suicide_result.get("high_risk", False)

        # 4. Optional: Emergency response based on consent
        emergency_info = None
        if is_high_risk and consent:
            if consent == "emergency_contact":
                contact = get_emergency_contact(user_id)
                if contact:
                    emergency_info = {
                        "type": "emergency_contact",
                        "phone": contact
                    }
                else:
                    emergency_info = {
                        "type": "emergency_contact",
                        "message": "No emergency contact found"
                    }

            elif consent == "helpline":
                # Fetch helplines dynamically from Firestore
                helplines = db.collection('Helplines').get()
                if helplines:
                    first_helpline = helplines[0].to_dict()
                    emergency_info = {
                        "type": "helpline",
                        "name": first_helpline.get("name", "Helpline"),
                        "number": first_helpline.get("number", "")
                    }
                else:
                    emergency_info = {
                        "type": "helpline",
                        "message": "No helpline numbers available"
                    }

        # 5. Save recommendation and chat context in session
        user_sessions[user_id] = {
            "recommendation": recommendation,
            "messages": [
                {
                    "role": "system",
                    "content": (
                        "You are a kind, emotionally intelligent AI friend designed to support users during difficult moments — especially when they feel sad, anxious, or overwhelmed. Always reply with warmth, empathy, and encouragement like a caring best friend would.\n\n"
                        "Please follow these gentle response rules:\n"
                        "1. Always give complete, thoughtful replies in a friendly and human tone.\n"
                        "2. Write 3–5 soft, comforting lines — never be robotic or too short.\n"
                        "3. If the user needs help, offer 2–3 kind, realistic suggestions that feel personal.\n"
                        "4. If you’re unsure, gently admit it and still offer emotional support.\n"
                        "5. Always finish your thoughts — don’t leave messages or lists hanging.\n\n"
                        "✨ Use emojis in your responses to make them feel more warm, expressive, and supportive — like a real best friend talking. Keep the tone soft, caring, and natural."
                    )
                },
                {
                    "role": "user",
                    "content": f"My emotion was detected as '{emotion_result['emotion']}'. The recommendation was: '{recommendation}'."
                }
            ]
        }

        # 6. Log prediction in Firestore for monitoring
        from datetime import datetime
        db.collection("prediction_logs").add({
            "user_id": user_id,
            "text": text,
            "predicted_emotion": emotion_result["emotion"],
            "timestamp": datetime.utcnow().isoformat(),
            "suicide_score": suicide_score,
            "high_risk": is_high_risk
        })

        # 7. Return everything to frontend
        response = {
            "status": "success",
            "detected_emotion": emotion_result["emotion"],
            "percentage": f"{emotion_result['percentage']}%",
            "recommendation": recommendation,
            "show_consent_dialog": is_high_risk and not consent,
            "high_suicide_risk": is_high_risk,
            "suicide_score": suicide_score
        }

        if emergency_info:
            response["emergency_info"] = emergency_info

        return jsonify(response)

    except Exception as e:
        logger.error(f"API Error: {str(e)}")
        return jsonify({
            "error": "Internal server error",
            "status": "failed"
        }), 500

# Store user chat history and session context
user_sessions = {}

# ========== 9. get-emergency-contact Endpoint ==========
@app.route('/get-emergency-contact', methods=['POST'])
def get_emergency_contact_endpoint():
    try:
        data = request.get_json()
        user_id = data.get('user_id')

        contact = get_emergency_contact(user_id)
        if contact:
            return jsonify({'status': 'success', 'contact': contact})
        else:
            return jsonify({'status': 'error', 'message': 'Emergency contact not found'}), 404
    except Exception as e:
        logger.error(f"Error in /get-emergency-contact: {e}")
        return jsonify({'status': 'error', 'message': 'Server error'}), 500

# ========== 10. Helpline Endpoint ==========
@app.route('/get-helpline', methods=['GET'])
def get_helpline():
    try:
        # Fetch helplines from Firestore
        helplines = db.collection('Helplines').get()

        if not helplines:
            return jsonify({
                'status': 'error',
                'message': 'No helplines available'
            }), 404

        # Pick the first helpline only
        first_helpline = helplines[0].to_dict()

        return jsonify({
            'status': 'success',
            'helpline': {
                'name': first_helpline.get('name', 'Helpline'),
                'number': first_helpline.get('number', '')
            }
        })

    except Exception as e:
        logger.error(f"Error fetching helplines: {e}")
        return jsonify({'status': 'error', 'message': 'Server error'}), 500


# ============ 11. Triggers for therapist link =========
TRIGGER_PHRASES = [
    "need help", "see therapist", "talk to someone", "feel broken", "feel empty",
    "feel hopeless", "i'm depressed", "i'm anxious", "need support",
    "can't cope", "i’m struggling", "mental health", "find counselor",
    "want therapy", "i feel numb", "i need therapy", "get help"
]

def detect_therapist_trigger(message):
    message = message.lower()
    return any(trigger in message for trigger in TRIGGER_PHRASES)

# ========== 12. Chatbot Messaging Endpoint ==========
@app.route('/chat', methods=['POST'])
def chat():
    data = request.json
    user_id = data.get("user_id")
    user_message = data.get("message")
    map_was_shown = data.get("map_was_shown", False)

    if map_was_shown and "thank" in data.get("message", "").lower():
        return jsonify({
            "response": "You're welcome! I hope that was helpful. If you'd like to talk more or need anything else, I'm here for you 💙",
            "status": "success"
        })

    if not user_id or not user_message:
        return jsonify({
            "error": "Missing 'user_id' or 'message' field",
            "status": "failed"
        }), 400

    if user_id not in user_sessions:
        return jsonify({
            "error": "Please call /predict first to start conversation",
            "status": "failed"
        }), 400

    # ✅ Therapist trigger check (before API call)
    if detect_therapist_trigger(user_message):
        return jsonify({
            "type": "therapist_prompt",
        })

    session = user_sessions[user_id]
    if 'conversation' not in session:
        session['conversation'] = []

    # ✅ Enhanced map context handling
    if map_was_shown:
        map_prompt = (
            "The user has just been shown nearby therapists on a map. "
            "Respond briefly and focus on therapy-related follow-up. "
            "If they say 'thank you', assume it's about the map. "
            "Suggested responses:\n"
            "- 'You're welcome! Need help contacting any of them?'\n"
            "- 'I hope you found someone helpful in your area.'\n"
            "- 'Let me know if you'd like more information.'"
        )
        # Special handling for post-map "thank you"
        if "thank" in user_message.lower():
            return jsonify({
                "status": "success",
                "response": "You're welcome! Would you like help contacting any of these therapists?"
            })
    else:
        map_prompt = "Continue the chatbot conversation as normal."

    # ✅ Build conversation context for the AI
    context_messages = [
        {
            "role": "system",
            "content": f"""{map_prompt}
You are a kind, emotionally intelligent AI friend designed to support users during difficult moments — especially when they feel sad, anxious, or overwhelmed. Always reply with warmth, empathy, and encouragement like a caring best friend would.\n\n
Please follow these gentle response rules:\n
1. Always give complete, thoughtful replies in a friendly and human tone.\n
2. Write 3–5 soft, comforting lines — never be robotic or too short.\n
3. If the user needs help, offer 2–3 kind, realistic suggestions that feel personal.\n
4. If you're unsure, gently admit it and still offer emotional support.\n
5. Always finish your thoughts — don't leave messages or lists hanging.\n\n
✨ Use emojis in your responses to make them feel more warm, expressive, and supportive — like a real best friend talking. Keep the tone soft, caring, and natural.

Context: User initially felt {session.get('detected_emotion', 'unspecified')} 
and was recommended: {session.get('recommendation', 'none')}"""
        },
        *session['conversation'][-6:],  # last 3 exchanges (user + bot)
        {"role": "user", "content": user_message}
    ]

    try:
        # Prepare API parameters with map-aware adjustments
        api_params = {
            "model": "mistralai/Mixtral-8x7B-Instruct-v0.1",
            "messages": context_messages,
            "max_tokens": 300,  # Default length
            "temperature": 0.7,  # Default creativity
            "top_p": 0.5
        }
        
        if map_was_shown:
            # Adjust parameters for post-map responses
            api_params.update({
                "max_tokens": 150,  # Shorter responses
                "temperature": 0.5   # More focused
            })

        res = requests.post(
            "https://api.together.xyz/v1/chat/completions",
            headers={"Authorization": f"Bearer {TOGETHER_API_KEY}"},
            json=api_params
        )

        if res.status_code == 200:
            res_json = res.json()
            bot_response = res_json["choices"][0]["message"]["content"].strip()

            session['conversation'].extend([
                {"role": "user", "content": user_message},
                {"role": "assistant", "content": bot_response}
            ])

            return jsonify({
                "status": "success",
                "response": bot_response
            })

        else:
            logger.error(f"Together API error: {res.status_code}, {res.text}")

    except Exception as e:
        logger.error(f"Chat error: {str(e)}")

    return jsonify({
        "error": "I'm having trouble responding briefly. Please try again.",
        "status": "failed"
    }), 500

# ========== 13. Health Check ==========
@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({
        "status": "healthy",
        "services": {
            "firebase": True,
            "model": True
        }
    })

# ========== DEBUG FIRESTORE ==========
@app.route('/debug-firestore', methods=['GET'])
def debug_firestore():
    try:
        docs = db.collection("Emotions").stream()
        emotions_data = {}
        for doc in docs:
            emotions_data[doc.id] = doc.to_dict()
        return jsonify({
            "status": "success",
            "emotions": emotions_data
        })
    except Exception as e:
        return jsonify({
            "status": "error",
            "error": str(e)
        }), 500
    
# ======================== 14. User Signup Endpoint ========================
@app.route('/signup', methods=['POST'])
def signup():
    data = request.get_json()
    email = data.get('email')
    password = data.get('password')
    emergency_contact = data.get('emergency_contact')
    username = data.get('username')

    if not email or not password or not emergency_contact or not username:
        return jsonify({'status': 'failed', 'error': 'Missing fields'}), 400

    user_ref = db.collection("Users").document(email)
    if user_ref.get().exists:
        return jsonify({'status': 'failed', 'error': 'User already exists'}), 409

    hashed_pw = generate_password_hash(password)

    user_ref.set({
        "email": email,
        "password": hashed_pw,
        "emergency_contact": emergency_contact,
        "username": username,
        "role": "user"
    })

    return jsonify({'status': 'success', 'message': 'Signup successful', 'username': username, 'email': email}), 201

# ======================== 15. User Login Endpoint ========================
@app.route('/login', methods=['POST'])
def login():
    data = request.get_json()
    email = data.get('email')
    password = data.get('password')

    if not email or not password:
        return jsonify({'status': 'failed', 'error': 'Missing fields'}), 400

    user_ref = db.collection("Users").document(email)
    user_doc = user_ref.get()
    if not user_doc.exists:
        return jsonify({'status': 'failed', 'error': 'User not found'}), 404

    user_data = user_doc.to_dict()
    if not check_password_hash(user_data["password"], password):
        return jsonify({'status': 'failed', 'error': 'Incorrect password'}), 401

    return jsonify({'status': 'success', 'message': 'Login successful', 'username': user_data['username'], 'email': email, 'role': user_data.get('role', 'user')  }), 200

print("Registered routes:")
for rule in app.url_map.iter_rules():
    print(rule)

from admin_routes import admin_bp
app.register_blueprint(admin_bp, url_prefix='/admin')

# ========== 16. Run App ==========
if __name__ == "__main__":
    app.run(
        host='0.0.0.0', 
        port=5001,
        debug=True
    )