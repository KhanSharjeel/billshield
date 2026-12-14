import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BillDueReminderWidget extends StatefulWidget {
  const BillDueReminderWidget({super.key});

  @override
  State<BillDueReminderWidget> createState() => _BillDueReminderWidgetState();
}

class _BillDueReminderWidgetState extends State<BillDueReminderWidget> {
  int _dueDay = 15;
  bool _remindersEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _dueDay = prefs.getInt('bill_due_day') ?? 15;
      _remindersEnabled = prefs.getBool('bill_reminders_enabled') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings(int day, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('bill_due_day', day);
    await prefs.setBool('bill_reminders_enabled', enabled);
  }

  void _showEditDialog() {
    int tempDay = _dueDay;
    bool tempEnabled = _remindersEnabled;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.alarm_rounded, color: Colors.teal),
              SizedBox(width: 10),
              Text('Configure Bill Due Reminder'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select the day of the month your utility bill is typically due:'),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                value: tempDay,
                decoration: const InputDecoration(
                  labelText: 'Due Day of Month',
                  border: OutlineInputBorder(),
                ),
                items: List.generate(31, (i) => i + 1).map((d) {
                  return DropdownMenuItem(
                    value: d,
                    child: Text('Day $d of every month'),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => tempDay = val);
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Monthly Push Reminders'),
                subtitle: const Text('Notify 3 days prior to due date'),
                value: tempEnabled,
                activeColor: Colors.teal,
                onChanged: (val) => setDialogState(() => tempEnabled = val),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                await _saveSettings(tempDay, tempEnabled);
                setState(() {
                  _dueDay = tempDay;
                  _remindersEnabled = tempEnabled;
                });
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Bill due reminder settings updated successfully!')),
                  );
                }
              },
              child: const Text('Save Reminder'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const SizedBox.shrink();

    final now = DateTime.now();
    DateTime dueDate = DateTime(now.year, now.month, _dueDay);
    if (now.isAfter(dueDate)) {
      dueDate = DateTime(now.year, now.month + 1, _dueDay);
    }

    final daysRemaining = dueDate.difference(now).inDays;

    Color badgeColor;
    String statusText;
    IconData statusIcon;

    if (daysRemaining <= 0) {
      badgeColor = Colors.red.shade700;
      statusText = 'Due Today / Overdue!';
      statusIcon = Icons.warning_rounded;
    } else if (daysRemaining <= 5) {
      badgeColor = Colors.amber.shade800;
      statusText = 'Due in $daysRemaining days';
      statusIcon = Icons.access_time_filled_rounded;
    } else {
      badgeColor = Colors.teal.shade700;
      statusText = '$daysRemaining days remaining';
      statusIcon = Icons.check_circle_rounded;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _showEditDialog,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: badgeColor.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: badgeColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Monthly Bill Due Reminder',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Due Date: Day $_dueDay of every month • $statusText',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: badgeColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _remindersEnabled ? 'Notifications active (3-day warning)' : 'Reminders paused',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_calendar_rounded, color: Colors.teal),
            ],
          ),
        ),
      ),
    );
  }
}
