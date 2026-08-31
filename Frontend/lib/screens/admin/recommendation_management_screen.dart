import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ManageRecommendationsScreen extends StatefulWidget {
  final String baseUrl;

  const ManageRecommendationsScreen({Key? key, required this.baseUrl})
      : super(key: key);

  @override
  _ManageRecommendationsScreenState createState() =>
      _ManageRecommendationsScreenState();
}

class _ManageRecommendationsScreenState
    extends State<ManageRecommendationsScreen> {
  Map<String, List<String>> recommendationsData = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchRecommendations();
  }

  Future<void> fetchRecommendations() async {
    try {
      final url = Uri.parse('${widget.baseUrl}/admin/recommendations');
      print("📡 Fetching from: $url");

      final response = await http.get(url);
      print("✅ Response code: ${response.statusCode}");
      print("📦 Response body: ${response.body}");

      if (response.statusCode == 200) {
        setState(() {
          recommendationsData = Map<String, List<String>>.from(
            json.decode(response.body).map(
                  (key, value) => MapEntry(
                key,
                List<String>.from(value),
              ),
            ),
          );
          isLoading = false;
        });
      } else {
        print('❌ Failed to load recommendations: ${response.statusCode}');
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("💥 Error while fetching recommendations: $e");
      setState(() {
        isLoading = false;
      });
    }
  }


  Future<void> addRecommendation(String emotion, String text) async {
    final response = await http.post(
      Uri.parse('${widget.baseUrl}/admin/recommendations/$emotion'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'text': text}),
    );

    if (response.statusCode == 201) {
      fetchRecommendations();
    }
  }

  Future<void> updateRecommendation(String emotion, int index, String text) async {
    final response = await http.put(
      Uri.parse('${widget.baseUrl}/admin/recommendations/$emotion/$index'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'text': text}),
    );

    if (response.statusCode == 200) {
      fetchRecommendations();
    }
  }

  Future<void> deleteRecommendation(String emotion, int index) async {
    final response = await http.delete(
      Uri.parse('${widget.baseUrl}/admin/recommendations/$emotion/$index'),
    );

    if (response.statusCode == 200) {
      fetchRecommendations();
    }
  }

  void showAddDialog(String emotion) {
    String newText = '';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add Recommendation for $emotion'),
        content: TextField(
          onChanged: (value) => newText = value,
          decoration: InputDecoration(hintText: "Enter recommendation text"),
        ),
        actions: [
          TextButton(
            child: Text('Cancel'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: Text('Add'),
            onPressed: () {
              Navigator.pop(context);
              addRecommendation(emotion, newText);
            },
          ),
        ],
      ),
    );
  }

  void showUpdateDialog(String emotion, int index, String currentText) {
    String newText = currentText;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Update Recommendation for $emotion'),
        content: TextField(
          controller: TextEditingController(text: currentText),
          onChanged: (value) => newText = value,
          decoration: InputDecoration(hintText: "Enter new recommendation"),
        ),
        actions: [
          TextButton(
            child: Text('Cancel'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: Text('Update'),
            onPressed: () {
              Navigator.pop(context);
              updateRecommendation(emotion, index, newText);
            },
          ),
        ],
      ),
    );
  }

  void showDeleteDialog(String emotion, int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete Recommendation'),
        content: Text('Are you sure you want to delete this recommendation?'),
        actions: [
          TextButton(
            child: Text('Cancel'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: Text('Delete'),
            onPressed: () {
              Navigator.pop(context);
              deleteRecommendation(emotion, index);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Manage Recommendations"),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context), // ✅ Back navigation
        ),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView(
        children: recommendationsData.entries.map((entry) {
          final emotion = entry.key;
          final recommendations = entry.value;

          return ExpansionTile(
            title: Text(emotion, style: TextStyle(fontWeight: FontWeight.bold)),
            children: [
              ...recommendations.asMap().entries.map((recEntry) {
                final index = recEntry.key;
                final text = recEntry.value;

                return ListTile(
                  title: Text(text),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit),
                        onPressed: () =>
                            showUpdateDialog(emotion, index, text),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete),
                        onPressed: () =>
                            showDeleteDialog(emotion, index),
                      ),
                    ],
                  ),
                );
              }).toList(),
              TextButton.icon(
                icon: Icon(Icons.add),
                label: Text("Add Recommendation"),
                onPressed: () => showAddDialog(emotion),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
