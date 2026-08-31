import 'package:app_mm/screens/admin/emergency_management_screen.dart';
import 'package:app_mm/screens/admin/recommendation_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/system_monitoring_screen.dart';

//import 'chat_screen.dart';
//import 'admin_panel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final GoogleMapsFlutterPlatform mapsImplementation =
      GoogleMapsFlutterPlatform.instance;
  if (mapsImplementation is GoogleMapsFlutterAndroid) {
    mapsImplementation.useAndroidViewSurface = true;
    await mapsImplementation.initializeWithRenderer(AndroidMapRenderer.latest);
  }
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mental Health Chatbot',
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.lightBlue[100],
        textTheme: GoogleFonts.fredokaTextTheme(),
        primarySwatch: Colors.blue,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => AuthPage(),                    // This stays your main Auth screen (login/signup)
        // Chatbot interface for users
        '/system-monitoring': (context) => const SystemMonitoringScreen(),
        '/manage-recommendations': (context) => const ManageRecommendationsScreen(baseUrl: 'http://10.0.2.2:5001',),
        '/manage-emergency': (context) => const ManageEmergencyScreen(baseUrl: 'http://10.0.2.2:5001'),

        // Add any additional routes if needed
      },
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({Key? key}) : super(key: key);

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  final _signupEmailController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupConfirmPasswordController = TextEditingController();
  final _signupEmergencyContactController = TextEditingController();
  final _signupUsernameController = TextEditingController();

  final String baseUrl = "http://10.0.2.2:5001";

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _signupEmailController.dispose();
    _signupPasswordController.dispose();
    _signupConfirmPasswordController.dispose();
    _signupEmergencyContactController.dispose();
    _signupUsernameController.dispose();
    super.dispose();
  }

  Future<void> loginUser(String email, String password, BuildContext context) async {
    final response = await http.post(
      Uri.parse("$baseUrl/login"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "email": _loginEmailController.text.trim(),
        "password": _loginPasswordController.text.trim(),
      }),
    );

    final result = jsonDecode(response.body);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message'] ?? result['error'] ?? 'Unknown error')),
    );

    if (response.statusCode == 200 && result['message'] == 'Login successful') {
      final role = result['role'] ?? 'user';
      final email = _loginEmailController.text.trim();
      final username = result['username'] ?? email.split('@')[0];

      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AdminDashboardScreen(
              username: username,
              email: email,
              baseUrl: baseUrl,
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              userEmail: email,
              username: username,
              baseUrl: baseUrl,
            ),
          ),
        );
      }
    }
  }

  Future<void> signupUser() async {
    if (_signupPasswordController.text != _signupConfirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Passwords do not match")),
      );
      return;
    }

    final response = await http.post(
      Uri.parse("$baseUrl/signup"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "email": _signupEmailController.text.trim(),
        "password": _signupPasswordController.text.trim(),
        "emergency_contact": _signupEmergencyContactController.text.trim(),
        "username": _signupUsernameController.text.trim(),
      }),
    );

    final result = jsonDecode(response.body);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message'] ?? result['error'] ?? 'Unknown error')),
    );

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        result['message'] == 'Signup successful') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            userEmail: _signupEmailController.text.trim(),
            username: result['username'] ?? _signupUsernameController.text.trim(),
            baseUrl: baseUrl,
          ),
        ),
      );
    }
  }

  Widget loginForm(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _loginEmailController,
            decoration: InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email),
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 12),
          TextField(
            controller: _loginPasswordController,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final email = _loginEmailController.text.trim();
              final password = _loginPasswordController.text.trim();
              loginUser(email, password, context);
            },
            child: Text('Login'),
          ),
        ],
      ),
    );
  }


  Widget signupForm() {
    return Padding(
      padding: EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _signupUsernameController,
              decoration: InputDecoration(
                labelText: 'Username',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _signupEmailController,
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _signupPasswordController,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: Icon(Icons.lock),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            SizedBox(height: 12),
            TextField(
              controller: _signupConfirmPasswordController,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: Icon(Icons.lock_outline),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            SizedBox(height: 12),
            TextField(
              controller: _signupEmergencyContactController,
              decoration: const InputDecoration(
                labelText: 'Emergency Contact',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: signupUser,
              child: Text('Sign Up'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Login'),
            Tab(text: 'Sign Up'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          loginForm(context),
          signupForm(),
        ],
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String userEmail;
  final String username;
  final String baseUrl;

  const ChatScreen({
    Key? key,
    required this.userEmail,
    required this.username,
    required this.baseUrl,
  }) : super(key: key);

  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  final List<Map<String, String>> messages = [];
  final TextEditingController _controller = TextEditingController();
  bool isTyping = false;
  bool isRealtimeMode = false;
  bool showTherapistMap = false;
  bool hasSuggestedTherapists = false;
  bool mapWasShown = false;

  bool _isThankYou(String message) {
    final lowerMsg = message.toLowerCase();
    return ['thank you', 'thanks', 'thx', 'appreciate', 'grateful', 'cheers']
        .any((word) => lowerMsg.contains(word));
  }

  void _cleanEmptyMessages() {
    messages.removeWhere((msg) =>
    msg['text'] == null ||
        msg['text'].toString().trim().isEmpty
    );
  }

  @override
  void initState() {
    super.initState();
    messages.add({
      'sender': 'bot',
      'text': "Hi ${widget.username}! I'm here to listen. How are you feeling today?",
    });
    _cleanEmptyMessages(); // ← Add this line to clean any existing empty messages
  }

  void _suggestTherapists() {
    if (hasSuggestedTherapists) return;

    setState(() {
      hasSuggestedTherapists = true;
      mapWasShown = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Professional Help"),
          content: const Text("Would you like me to show nearby therapists?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _onTherapistResponse(false);
              },
              child: Text("No thanks"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _onTherapistResponse(true);
                setState(() {
                  mapWasShown = true;
                });
              },
              child: Text("Yes please"),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _handleEmergencyChoice(String? choice) async {
    if (choice == null) {
      // User chose "Cancel"
      setState(() {
        messages.add({
          'sender': 'bot',
          'text': "I understand that you don’t want to talk to anyone, but I am here if you need me. Please stay safe. 💙",
        });
      });
      return;
    }

    try {
      setState(() => isTyping = true);
      String contactName, contactNumber;

      if (choice == 'helpline') {
        // Call your /get-helpline endpoint
        final response = await http.get(Uri.parse("${widget.baseUrl}/get-helpline"));
        final data = json.decode(response.body);
        contactName = data['helpline']['name'];
        contactNumber = data['helpline']['number'];
      } else {
        // emergency_contact
        final response = await http.post(
          Uri.parse("${widget.baseUrl}/get-emergency-contact"),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'user_id': widget.userEmail}),
        );
        final data = json.decode(response.body);
        contactName = "Your Emergency Contact";
        contactNumber = data['contact'];
      }

      setState(() {
        messages.add({
          'sender': 'bot',
          'text': "🚨 Call $contactName: $contactNumber",
          'phone': contactNumber, // Makes number clickable
        });
        isTyping = false;
      });
    } catch (e) {
      setState(() {
        messages.add({
          'sender': 'bot',
          'text': "Failed to load contacts. Please try again.",
        });
        isTyping = false;
      });
    }
  }

  Future<String?> showConsentDialog() async {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Consent Required"),
          content: Text(
            "We've detected that you might be in distress. Would you like to contact someone?",
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, 'helpline'),
              child: Text("Contact Helpline"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'emergency_contact'),
              child: Text("Emergency Contact"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: Text("Not Now"),
            ),
          ],
        );
      },
    );
  }



  Future<void> sendMessage([String? userInput]) async {
    final input = userInput ?? _controller.text.trim();
    if (input.isEmpty) return;

    // Add to chat UI immediately
    setState(() {
      messages.add({'sender': 'user', 'text': input});
      isTyping = true;
    });
    _controller.clear();

    try {
      final lastBotMsg = messages.reversed.firstWhere(
            (msg) => msg['sender'] == 'bot' &&
            (msg['text']?.startsWith('🚨 Call') == true ||  // Emergency contact pattern
                msg['text']?.startsWith('📞') == true),        // Helpline pattern
        orElse: () => {},
      );

      if (lastBotMsg.isNotEmpty && _isThankYou(input)) {
        setState(() {
          messages.add({
            'sender': 'bot',
            'text': "You're welcome! I'm here if you need me 💙",
          });
          isTyping = false;
        });
        return; // Exit early
      }

      // === 2. ORIGINAL SUICIDE CHECK ===
      final suicideCheck = await http.post(
        Uri.parse("${widget.baseUrl}/predict"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'text': input, 'user_id': widget.userEmail}),
      );

      if (suicideCheck.statusCode != 200) {
        throw Exception('API request failed: ${suicideCheck.statusCode}');
      }

      final suicideData = json.decode(suicideCheck.body);
      print("🔴 FULL SUICIDE CHECK RESPONSE: ${suicideCheck.body}"); // Debug raw JSON
      print("🔴 SUICIDE RISK STATUS: ${suicideData['high_suicide_risk']}");

      // === 3. CRISIS HANDLING (MODIFIED TO ADD FOLLOW-UP) ===
      if (suicideData['high_suicide_risk'] == true && suicideData['show_consent_dialog'] != false) {
        if (!context.mounted) return;

        final choice = await showConsentDialog();
        await _handleEmergencyChoice(choice);

        // Keep your existing follow-up logic unchanged
        setState(() {
          messages.add({
            'sender': 'bot',
            'isFollowUp': true.toString(), // Mark for gratitude detection
          });
        });
        return;
      }
      // === 4. REST OF YOUR ORIGINAL LOGIC ===
      final url = isRealtimeMode
          ? Uri.parse("${widget.baseUrl}/chat")
          : Uri.parse("${widget.baseUrl}/predict");

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          isRealtimeMode ? 'message' : 'text': input,
          'user_id': widget.userEmail,
          'map_was_shown': mapWasShown,
        }),
      );

      final data = json.decode(response.body);

      // === 5. EXISTING MAP & THERAPIST LOGIC ===
      if (mapWasShown && input.toLowerCase().contains('thank')) {
        setState(() {
          messages.add({
            'sender': 'bot',
            'text': "You're welcome! I'm here if you need me 💙",
          });
          isTyping = false;
        });
        return;
      }

      if (data['type'] == 'therapist_prompt') {
        _suggestTherapists();
        return;
      }

      setState(() {
        messages.add({
          'sender': 'bot',
          'text': isRealtimeMode
              ? data['response'] ?? "I didn't understand that"
              : data['recommendation'] ?? data['response'] ?? "I'm here for you",
        });
        isTyping = false;
        if (!isRealtimeMode) isRealtimeMode = true;
      });

    } catch (e) {
      setState(() {
        messages.add({'sender': 'bot', 'text': "Connection error. Please try again."});
        isTyping = false;
      });
    }
  }

  void _handleTherapistRequest() {
    setState(() {
      // First show the prompt message
      messages.add({
        'sender': 'bot',
        'text': "I'll help you find nearby therapists. Searching...",
      });
      isTyping = false;
    });

    // Then show the map after a short delay
    Future.delayed(Duration(seconds: 1), () {
      setState(() {
        showTherapistMap = true;
        mapWasShown = true;
      });
    });
  }

  void _onTherapistResponse(bool response) {
    setState(() {
      messages.add({
        'sender': 'user',
        'text': response ? "Yes, please find therapists" : "No thanks",
      });

      if (response) {
        // First show the "searching" message
        messages.add({
          'sender': 'bot',
          'text': "I'll help you find nearby therapists. Searching...",
        });

        // Then show map after delay
        Future.delayed(Duration(seconds: 1), () {
          setState(() {
            showTherapistMap = true;
            mapWasShown = true;
          });
        });
      } else {
        messages.add({
          'sender': 'bot',
          'text': "No problem! If you want to talk more, I'm always here for you 💙",
        });
        isTyping = false;
      }
    });
  }


  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Navigate to Auth screen and prevent default back behavior
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AuthPage()), // your login/signup widget
        );
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text("Mental Health Chatbot"),
          backgroundColor: Colors.blue[700],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isUser = message['sender'] == 'user';

                  if (message['text']?.trim().isEmpty ?? true) {
                    return SizedBox.shrink();
                  }

                  if (message.containsKey('phone')) {
                    return ListTile(
                      title: Text(message['text'] ?? ''),
                      trailing: IconButton(
                        icon: Icon(Icons.phone, color: Colors.green),
                        onPressed: () async {
                          final url = Uri.parse('tel:${message['phone']}');
                          if (await canLaunchUrl(url)) {
                            await launchUrl(url);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Could not launch phone dialer')),
                            );
                          }
                        },
                      ),
                    );
                  }

                  if (message['text'] == "I'll help you find nearby therapists. Searching...") {
                    return ChatBubble(
                      text: message['text'] ?? '',
                      isUser: false,
                    );
                  }

                  return ChatBubble(
                    text: message['text'] ?? '',
                    isUser: isUser,
                  );
                },
              ),
            ),

            if (showTherapistMap)
              Column(
                children: [
                  ChatBubble(
                    text: "Here's what I found:",
                    isUser: false,
                  ),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            showTherapistMap = false;
                          });
                        },
                        icon: Icon(Icons.close, color: Colors.red),
                        label: Text("Close Map", style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                  Container(
                    height: 300,
                    child: TherapistMap(),
                  ),
                ],
              ),

            if (isTyping)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: AnimatedTextKit(
                  animatedTexts: [
                    TypewriterAnimatedText(
                      "Typing...",
                      textStyle: TextStyle(fontSize: 16, color: Colors.grey),
                      speed: Duration(milliseconds: 100),
                    ),
                  ],
                  totalRepeatCount: 1,
                ),
              ),

            _buildMessageInput(),
          ],
        ),
      ),
    );
  }


  Widget _buildMessageInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: TextStyle(color: Colors.black),
              decoration: InputDecoration(
                hintText: "Type a message...",
                hintStyle: TextStyle(color: Colors.grey[700]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onSubmitted: sendMessage,
            ),
          ),
          IconButton(
            icon: Icon(Icons.send, color: Colors.blue),
            onPressed: () => sendMessage(_controller.text),
          ),
        ],
      ),
    );
  }
}

class TherapistMap extends StatefulWidget {
  @override
  _TherapistMapState createState() => _TherapistMapState();
}

class _TherapistMapState extends State<TherapistMap> {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  Set<Marker> _markers = {};
  bool _loading = true;

  final String apiKey = 'AIzaSyAPmZtqrXUvzm-UFhkCsqP4ByUGvl2eLz8'; // Replace with your real key

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _loading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _loading = false;
      });
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          forceLocationManager: true,
        ));

    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _loading = false;
    });

    _getNearbyTherapists(position.latitude, position.longitude);
  }

  Future<void> _getNearbyTherapists(double lat, double lng) async {
    final String url =
        'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$lat,$lng&radius=2000&type=health&keyword=therapist&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      final data = json.decode(response.body);

      if (data['status'] == 'OK') {
        final List results = data['results'];

        Set<Marker> newMarkers = results.map((place) {
          final lat = place['geometry']['location']['lat'];
          final lng = place['geometry']['location']['lng'];
          final name = place['name'];
          return Marker(
            markerId: MarkerId(place['place_id']),
            position: LatLng(lat, lng),
            infoWindow: InfoWindow(title: name),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            ),
          );
        }).toSet();

        setState(() {
          _markers.addAll(newMarkers);
        });
      }
    } catch (e) {
      print('Error fetching places: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    if (_currentPosition == null) {
      return Center(child: Text("Could not get your location"));
    }

    return GoogleMap(
      initialCameraPosition:
      CameraPosition(target: _currentPosition!, zoom: 14),
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      markers: _markers,
      onMapCreated: (controller) => _mapController = controller,
    );
  }
}

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;

  const ChatBubble({Key? key, required this.text, required this.isUser}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue[600] : Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          text,
          style: TextStyle(color: isUser ? Colors.white : Colors.black),
        ),
      ),
    );
  }


}