import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

class SystemMonitoringScreen extends StatefulWidget {
  const SystemMonitoringScreen({Key? key}) : super(key: key);

  @override
  SystemMonitoringScreenState createState() => SystemMonitoringScreenState();
}

class SystemMonitoringScreenState extends State<SystemMonitoringScreen> {
  int userCount = 0;
  int totalPredictions = 0;
  Map<String, int> emotionDistribution = {};
  bool isLoading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    fetchMonitoringData();
  }

  Future<void> fetchMonitoringData() async {
    final url = Uri.parse('http://10.0.2.2:5001/admin/monitoring');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          userCount = data['user_count'];
          totalPredictions = data['total_predictions'];
          emotionDistribution = Map<String, int>.from(data['emotion_distribution']);
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Failed to load data';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error: $e';
        isLoading = false;
      });
    }
  }

  Color _getEmotionColor(String emotion) {
    final emotionColors = {
      'anger': Colors.red[700]!,
      'annoyance': Colors.red[400]!,
      'confusion': Colors.orange[700]!,
      'disappointment': Colors.brown[500]!,
      'disapproval': Colors.brown[700]!,
      'disgust': Colors.deepPurple[400]!,
      'embarrassment': Colors.pink[300]!,
      'fear': Colors.purple[700]!,
      'gratitude': Colors.green[600]!,
      'grief': Colors.blueGrey[800]!,
      'joy': Colors.yellow[600]!,
      'nervousness': Colors.indigo[300]!,
      'neutral': Colors.grey[500]!,
      'remorse': Colors.deepOrange[400]!,
      'sadness': Colors.blue[600]!,
    };
    return emotionColors[emotion.toLowerCase()] ?? Colors.teal;
  }

  double _calculateMaxY() {
    final maxCount = emotionDistribution.values.reduce((a, b) => a > b ? a : b).toDouble() * 1.2; // 20%
    // Add 20% padding to the max value
    return maxCount * 1.2;
  }

  List<BarChartGroupData> buildBarChartData() {
    final keys = emotionDistribution.keys.toList();
    return List.generate(keys.length, (index) {
      final emotion = keys[index];
      final count = emotionDistribution[emotion] ?? 0;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: count.toDouble(),
            color: _getEmotionColor(emotion),
            width: 16,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final emotions = emotionDistribution.keys.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('System Monitoring')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
          ? Center(child: Text(error))
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('👤 Total Users: $userCount',
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 10),
              Text('📊 Total Predictions: $totalPredictions',
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 30),
              const Text('🧠 Emotion Distribution:',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 50),
              SizedBox(
                height: 300, // Fixed height for chart
                child: BarChart(
                  BarChartData(
                    maxY: _calculateMaxY(),
                    barGroups: buildBarChartData(),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: _calculateMaxY() / 5,
                          getTitlesWidget: (value, meta) {
                            return Text(value.toInt().toString());
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index >= 0 && index < emotions.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  emotions[index],
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _getEmotionColor(emotions[index]),
                                  ),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(),
                      topTitles: const AxisTitles(),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}