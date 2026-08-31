from flask import Blueprint, request, jsonify
from firebase_admin import firestore, auth

# Create Blueprint for admin routes
admin_bp = Blueprint('admin', __name__)
db = firestore.client()

# Helper: Get user role
def get_user_role(uid):
    user_doc = db.collection("Users").document(uid).get()
    if user_doc.exists:
        return user_doc.to_dict().get("role", "user")
    return "user"

# Helper: Verify admin
def verify_admin():
    id_token = request.headers.get('Authorization')
    if not id_token:
        return None, jsonify({"error": "Unauthorized"}), 401

    try:
        decoded_token = auth.verify_id_token(id_token)
        uid = decoded_token['uid']
        if get_user_role(uid) != "admin":
            return None, jsonify({"error": "Forbidden: Admins only"}), 403
        return uid, None, None
    except Exception as e:
        return None, jsonify({"error": f"Invalid token: {str(e)}"}), 401


# ===================== 1. Admin System Monitoring =====================
@admin_bp.route('/monitoring', methods=['GET'])
def system_monitoring():
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        # Count users
        users = db.collection('Users').get()
        user_count = len(users)

        # Count prediction logs
        logs = db.collection('prediction_logs').get()
        total_predictions = len(logs)

        # Count emotions
        emotion_counts = {}
        for log in logs:
            data = log.to_dict()
            predicted = data.get('predicted_emotion')
            if predicted:
                emotion_counts[predicted] = emotion_counts.get(predicted, 0) + 1

        return jsonify({
            "user_count": user_count,
            "total_predictions": total_predictions,
            "emotion_distribution": emotion_counts
        }), 200

    except Exception as e:
        return jsonify({"error": f"Internal server error: {str(e)}"}), 500


# ===================== 2. Admin Content & Recommendations =====================

# 2.1 Get all recommendations
@admin_bp.route('/recommendations', methods=['GET'])
def get_all_recommendations():
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        emotions = db.collection('Emotions').get()
        data = {}
        for doc in emotions:
            doc_data = doc.to_dict()
            data[doc.id] = doc_data.get('Recommendations', [])

        return jsonify(data), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 2.2 Add recommendation to specific emotion
@admin_bp.route('/recommendations/<emotion>', methods=['POST'])
def add_recommendation_to_emotion(emotion):
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        data = request.get_json()
        new_text = data.get('text')

        if not new_text:
            return jsonify({"error": "Missing recommendation text"}), 400

        emotion_ref = db.collection('Emotions').document(emotion)
        emotion_doc = emotion_ref.get()

        if not emotion_doc.exists:
            return jsonify({"error": f"Emotion '{emotion}' not found"}), 404

        recommendations = emotion_doc.to_dict().get('Recommendations', [])
        recommendations.append(new_text)
        emotion_ref.update({"Recommendations": recommendations})

        return jsonify({"message": "Recommendation added successfully"}), 201

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 2.3 Update recommendation
@admin_bp.route('/recommendations/<emotion>/<int:index>', methods=['PUT'])
def update_recommendation(emotion, index):
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        data = request.get_json()
        new_text = data.get('text')

        if not new_text:
            return jsonify({"error": "Missing text field"}), 400

        emotion_ref = db.collection('Emotions').document(emotion)
        emotion_doc = emotion_ref.get()

        if not emotion_doc.exists:
            return jsonify({"error": f"Emotion '{emotion}' not found"}), 404

        recommendations = emotion_doc.to_dict().get('Recommendations', [])
        if index < 0 or index >= len(recommendations):
            return jsonify({"error": "Invalid index"}), 400

        recommendations[index] = new_text
        emotion_ref.update({"Recommendations": recommendations})

        return jsonify({"message": "Recommendation updated successfully"}), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 2.4 Delete recommendation
@admin_bp.route('/recommendations/<emotion>/<int:index>', methods=['DELETE'])
def delete_recommendation(emotion, index):
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        emotion_ref = db.collection('Emotions').document(emotion)
        emotion_doc = emotion_ref.get()

        if not emotion_doc.exists:
            return jsonify({"error": f"Emotion '{emotion}' not found"}), 404

        recommendations = emotion_doc.to_dict().get('Recommendations', [])
        if index < 0 or index >= len(recommendations):
            return jsonify({"error": "Invalid index"}), 400

        recommendations.pop(index)
        emotion_ref.update({"Recommendations": recommendations})

        return jsonify({"message": "Recommendation deleted successfully"}), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ===================== 3. Admin Emergency Features Management =====================

# 3.1 View all user emergency contacts
@admin_bp.route('/emergency-contacts', methods=['GET'])
def get_emergency_contacts():
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        users = db.collection('Users').get()
        contacts = []

        for user in users:
            data = user.to_dict()
            contacts.append({
                "email": data.get("email"),
                "emergency_contact": data.get("emergency_contact", "Not provided")
            })

        return jsonify(contacts), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 3.2 View all helplines
@admin_bp.route('/helplines', methods=['GET'])
def get_helplines():
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        helplines = db.collection('Helplines').get()
        data = [{"id": doc.id, **doc.to_dict()} for doc in helplines]

        return jsonify(data), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 3.3 Add helpline
@admin_bp.route('/helplines', methods=['POST'])
def add_helpline():
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        data = request.get_json()
        name = data.get('name')
        number = data.get('number')

        if not name or not number:
            return jsonify({"error": "Missing name or number"}), 400

        doc_ref = db.collection('Helplines').add({
            "name": name,
            "number": number
        })

        return jsonify({"message": "Helpline added successfully", "id": doc_ref[1].id}), 201

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 3.4 Update helpline
@admin_bp.route('/helplines/<doc_id>', methods=['PUT'])
def update_helpline(doc_id):
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        data = request.get_json()
        name = data.get('name')
        number = data.get('number')

        helpline_ref = db.collection('Helplines').document(doc_id)
        if not helpline_ref.get().exists:
            return jsonify({"error": "Helpline not found"}), 404

        update_data = {}
        if name:
            update_data["name"] = name
        if number:
            update_data["number"] = number

        helpline_ref.update(update_data)
        return jsonify({"message": "Helpline updated successfully"}), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# 3.5 Delete helpline
@admin_bp.route('/helplines/<doc_id>', methods=['DELETE'])
def delete_helpline(doc_id):
    uid, error_response, status_code = verify_admin()
    if error_response:
        return error_response, status_code

    try:
        helpline_ref = db.collection('Helplines').document(doc_id)
        if not helpline_ref.get().exists:
            return jsonify({"error": "Helpline not found"}), 404

        helpline_ref.delete()
        return jsonify({"message": "Helpline deleted successfully"}), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500
