import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:async';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Daily Reminder App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: ReminderApp(),
    );
  }
}

class ReminderApp extends StatefulWidget {
  @override
  _ReminderAppState createState() => _ReminderAppState();
}

class _ReminderAppState extends State<ReminderApp> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _timer;

  String selectedDay = 'Monday';
  TimeOfDay selectedTime = TimeOfDay.now();
  String selectedActivity = 'Wake up';

  List<Reminder> reminders = [];

  final List<String> daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final List<String> activities = [
    'Wake up',
    'Go to gym',
    'Breakfast',
    'Meetings',
    'Lunch',
    'Quick nap',
    'Go to library',
    'Dinner',
    'Go to sleep',
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      _checkReminders();
    });
  }

  void _checkReminders() {
    print('Timer tick: checking reminders...');
    if (!mounted) return; // Check if widget is still mounted

    final now = DateTime.now();
    final currentDay = _getDayOfWeek(now.weekday);
    final currentTime = TimeOfDay.now();

    print('Current: ' + currentDay + ' ' + currentTime.format(context));
    for (var reminder in reminders) {
      print(
        'Reminder: ' +
            reminder.day +
            ' ' +
            reminder.time.format(context) +
            ' - Triggered: ' +
            reminder.isTriggered.toString(),
      );
    }

    for (var reminder in reminders) {
      // Allow a 1-minute window for matching
      if (reminder.day == currentDay &&
          reminder.time.hour == currentTime.hour &&
          (reminder.time.minute == currentTime.minute) &&
          !reminder.isTriggered) {
        print(
          'Reminder triggered: ${reminder.activity} at ${reminder.time.format(context)}',
        ); // Debug

        // Mark as triggered immediately to prevent multiple calls
        reminder.isTriggered = true;

        // Play sound and show dialog
        _playChime();
        _showReminderDialog(reminder);

        // Reset after 1 minute
        Timer(Duration(minutes: 1), () {
          if (mounted) {
            reminder.isTriggered = false;
          }
        });
      }
    }
  }

  String _getDayOfWeek(int weekday) {
    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return 'Monday';
    }
  }

  void _playChime() async {
    try {
      // Try to play from assets first
      await _audioPlayer.play(AssetSource('chime.mp3'));
    } catch (e) {
      print('Error playing sound from assets: $e');

      // Fallback: Try to play a system sound or show notification
      try {
        // You can also try using a URL source for testing
        // await _audioPlayer.play(UrlSource('https://www.soundjay.com/misc/sounds/bell-ringing-05.wav'));

        // For now, just show a snackbar with sound icon
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.volume_up, color: Colors.white),
                  SizedBox(width: 8),
                  Text('🔔 Reminder Alert! (Sound not available)'),
                ],
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e2) {
        print('Fallback sound also failed: $e2');
      }
    }
  }

  void _showReminderDialog(Reminder reminder) {
    if (!mounted) return; // Check if widget is still mounted

    // Use SchedulerBinding to ensure the dialog is shown after the current frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false, // Prevent dismissing by tapping outside
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Row(
                children: [
                  Icon(Icons.alarm, color: Colors.orange, size: 28),
                  SizedBox(width: 8),
                  Text('⏰ Reminder'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'It\'s time for:',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                  SizedBox(height: 8),
                  Text(
                    reminder.activity,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '${reminder.day} - ${reminder.time.format(context)}',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Snooze (5 min)',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    _snoozeReminder(reminder);
                  },
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text('OK', style: TextStyle(color: Colors.white)),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
              ],
            );
          },
        );
      }
    });
  }

  void _snoozeReminder(Reminder reminder) {
    // Add a snooze reminder for 5 minutes later
    final snoozeTime = TimeOfDay(
      hour: reminder.time.hour,
      minute: (reminder.time.minute + 5) % 60,
    );

    final snoozeReminder = Reminder(
      day: reminder.day,
      time: snoozeTime,
      activity: '${reminder.activity} (Snoozed)',
      isTriggered: false,
    );

    setState(() {
      reminders.add(snoozeReminder);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reminder snoozed for 5 minutes'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );
    if (picked != null && picked != selectedTime) {
      setState(() {
        selectedTime = picked;
      });
    }
  }

  void _addReminder() {
    if (_isReminderExists()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reminder already exists for this time and day!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      reminders.add(
        Reminder(
          day: selectedDay,
          time: selectedTime,
          activity: selectedActivity,
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reminder added successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  bool _isReminderExists() {
    return reminders.any(
      (reminder) =>
          reminder.day == selectedDay &&
          reminder.time.hour == selectedTime.hour &&
          reminder.time.minute == selectedTime.minute &&
          reminder.activity == selectedActivity,
    );
  }

  void _deleteReminder(int index) {
    setState(() {
      reminders.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Reminder deleted!'), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daily Reminder App',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            color: Colors.blue.shade500,
            // gradient: LinearGradient(
            //   colors: [Colors.blue, Colors.purple],
            //   begin: Alignment.topLeft,
            //   end: Alignment.bottomRight,
            // ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade50, Colors.purple.shade50],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            children: [
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set New Reminder',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                      SizedBox(height: 20),

                      // Day Selection
                      Text(
                        'Select Day:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedDay,
                            isExpanded: true,
                            items:
                                daysOfWeek.map((String day) {
                                  return DropdownMenuItem<String>(
                                    value: day,
                                    child: Text(day),
                                  );
                                }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                selectedDay = newValue!;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Time Selection
                      Text(
                        'Select Time:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8),
                      InkWell(
                        onTap: _selectTime,
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                selectedTime.format(context),
                                style: TextStyle(fontSize: 16),
                              ),
                              Icon(Icons.access_time, color: Colors.blue),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      Text(
                        'Select Activity:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedActivity,
                            isExpanded: true,
                            items:
                                activities.map((String activity) {
                                  return DropdownMenuItem<String>(
                                    value: activity,
                                    child: Text(activity),
                                  );
                                }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                selectedActivity = newValue!;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 24),

                      // Add Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _addReminder,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Add Reminder',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),

              // Reminders List
              Expanded(
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                        ),
                        child: Text(
                          'Active Reminders (${reminders.length})',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                      Expanded(
                        child:
                            reminders.isEmpty
                                ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.alarm_off,
                                        size: 64,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'No reminders set',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                : ListView.builder(
                                  itemCount: reminders.length,
                                  itemBuilder: (context, index) {
                                    final reminder = reminders[index];
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.blue.shade100,
                                        child: Icon(
                                          Icons.alarm,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      title: Text(
                                        reminder.activity,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${reminder.day} at ${reminder.time.format(context)}',
                                      ),
                                      trailing: IconButton(
                                        icon: Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _deleteReminder(index),
                                      ),
                                    );
                                  },
                                ),
                      ),
                    ],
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

class Reminder {
  final String day;
  final TimeOfDay time;
  final String activity;
  bool isTriggered;

  Reminder({
    required this.day,
    required this.time,
    required this.activity,
    this.isTriggered = false,
  });
}
