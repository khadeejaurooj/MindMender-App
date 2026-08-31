import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ManageEmergencyScreen extends StatefulWidget {
  final String baseUrl;

  const ManageEmergencyScreen({Key? key, required this.baseUrl}) : super(key: key);

  @override
  State<ManageEmergencyScreen> createState() => _ManageEmergencyScreenState();
}

class _ManageEmergencyScreenState extends State<ManageEmergencyScreen> {
  List<Map<String, String>> emergencyContacts = [];
  List<Map<String, dynamic>> helplines = [];

  final TextEditingController nameController = TextEditingController();
  final TextEditingController numberController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchEmergencyContacts();
    fetchHelplines();
  }

  Future<void> fetchEmergencyContacts() async {
    try {
      final response = await http.get(Uri.parse('${widget.baseUrl}/admin/emergency-contacts'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          emergencyContacts = data.map<Map<String, String>>((e) => {
            "email": e['email']?.toString() ?? '',
            "emergency_contact": e['emergency_contact']?.toString() ?? ''
          }).toList();
        });
      }
    } catch (e) {
      print("Error fetching contacts: $e");
    }
  }

  Future<void> fetchHelplines() async {
    try {
      final response = await http.get(Uri.parse('${widget.baseUrl}/admin/helplines'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          helplines = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print("Error fetching helplines: $e");
    }
  }

  Future<void> addHelpline() async {
    try {
      final response = await http.post(
          Uri.parse('${widget.baseUrl}/admin/helplines'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'name': nameController.text,
            'number': numberController.text
          })
      );
      if (response.statusCode == 201) {
        fetchHelplines();
        nameController.clear();
        numberController.clear();
      }
    } catch (e) {
      print("Error adding helpline: $e");
    }
  }

  Future<void> updateHelpline(String id, String name, String number) async {
    try {
      final response = await http.put(
          Uri.parse('${widget.baseUrl}/admin/helplines/$id'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'name': name, 'number': number})
      );
      if (response.statusCode == 200) {
        fetchHelplines();
      }
    } catch (e) {
      print("Error updating helpline: $e");
    }
  }

  Future<void> deleteHelpline(String id) async {
    try {
      final response = await http.delete(Uri.parse('${widget.baseUrl}/admin/helplines/$id'));
      if (response.statusCode == 200) {
        fetchHelplines();
      }
    } catch (e) {
      print("Error deleting helpline: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Manage Emergency"),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("📋 Emergency Contacts", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ...emergencyContacts.map((e) => ListTile(
              title: Text(e['email'] ?? 'No Email'),
              subtitle: Text("Contact: ${e['emergency_contact'] ?? 'Not provided'}"),
            )),
            Divider(),
            Text("☎️ Manage Helplines", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: "Helpline Name"),
            ),
            TextField(
              controller: numberController,
              decoration: InputDecoration(labelText: "Helpline Number"),
              keyboardType: TextInputType.phone,
            ),
            SizedBox(height: 8),
            ElevatedButton(
              onPressed: addHelpline,
              child: Text("Add Helpline"),
            ),
            Divider(),
            ...helplines.map((helpline) => ListTile(
              title: Text(helpline['name'] ?? ''),
              subtitle: Text(helpline['number'] ?? ''),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text("Update Helpline"),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: nameController..text = helpline['name'],
                              decoration: InputDecoration(labelText: "Name"),
                            ),
                            TextField(
                              controller: numberController..text = helpline['number'],
                              decoration: InputDecoration(labelText: "Number"),
                              keyboardType: TextInputType.phone,
                            )
                          ],
                        ),
                        actions: [
                          TextButton(
                            child: Text("Cancel"),
                            onPressed: () => Navigator.pop(context),
                          ),
                          TextButton(
                            child: Text("Update"),
                            onPressed: () {
                              updateHelpline(
                                helpline['id'],
                                nameController.text,
                                numberController.text,
                              );
                              Navigator.pop(context);
                            },
                          )
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: () => deleteHelpline(helpline['id']),
                  ),
                ],
              ),
            ))
          ],
        ),
      ),
    );
  }
}