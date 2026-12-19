import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportWidget extends StatefulWidget {
  final String postId;

  const ReportWidget({Key? key, required this.postId}) : super(key: key);

  @override
  _ReportWidgetState createState() => _ReportWidgetState();
}

class _ReportWidgetState extends State<ReportWidget> {
  String? _selectedReason;

  Future<void> _submitReport() async {
    if (_selectedReason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a reason for reporting')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('reports').add({
        'postId': widget.postId,
        'reason': _selectedReason,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending', // Add the status field
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted successfully')),
      );

      Navigator.pop(context); // Close the bottom sheet
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit report. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Report',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Why are you reporting this confession?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('Suicidal or self-injury'),
            leading: Radio<String>(
              value: 'Suicidal or self-injury',
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() => _selectedReason = value);
              },
            ),
          ),
          ListTile(
            title: const Text('Violence, hate or exploitation'),
            leading: Radio<String>(
              value: 'Violence, hate or exploitation',
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() => _selectedReason = value);
              },
            ),
          ),
          ListTile(
            title: const Text('Personal beef with the confessor'),
            leading: Radio<String>(
              value: 'Personal beef with the confessor',
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() => _selectedReason = value);
              },
            ),
          ),

          ListTile(
            title: const Text(
                'Bored and got nothing to do, evrythings a mess makan tak kenyang, tido tak lena, assignment x siap, lawak x klakar, baju dry x kering, member tanak kawan, qr xleh scan, internet slow...etc'),
            leading: Radio<String>(
              value:
                  'Bored and got nothing to do, evrythings a mess makan tak kenyang, tido tak lena, assignment x siap, lawak x klakar, baju dry x kering, member tanak kawan, qr xleh scan, internet slow...etc',
              groupValue: _selectedReason,
              onChanged: (value) {
                setState(() => _selectedReason = value);
              },
            ),
          ),

          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _submitReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00928F),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            ),
            child: const Text(
              'Submit',
              style: TextStyle(color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}
