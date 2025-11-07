import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase before the app starts
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Travel Destination Explorer',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[100],
      ),
      home: const TravelFundScreen(),
    );
  }
}

class TravelFundScreen extends StatefulWidget {
  const TravelFundScreen({super.key});

  @override
  State<TravelFundScreen> createState() => _TravelFundScreenState();
}

class _TravelFundScreenState extends State<TravelFundScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _tripNameController = TextEditingController();
  final TextEditingController _savedAmountController = TextEditingController();

  // Firestore collection reference
  final CollectionReference _travelFunds =
      FirebaseFirestore.instance.collection('travel_funds');

  // Function to add a new trip fund to Firestore
  Future<void> _addTripFund() async {
    if (_formKey.currentState!.validate()) {
      await _travelFunds.add({
        'trip_name': _tripNameController.text,
        'saved_amount': double.parse(_savedAmountController.text),
        'timestamp': FieldValue.serverTimestamp(), // Good practice for sorting
      });

      _tripNameController.clear();
      _savedAmountController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip Fund Added to Firestore!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Travel Fund Tracker (Firestore)"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // INPUT FORM
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _tripNameController,
                    decoration: const InputDecoration(
                      labelText: "Trip Name (e.g., Paris Fund)",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.flight),
                    ),
                    validator: (value) =>
                        value!.isEmpty ? "Enter trip name" : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _savedAmountController,
                    decoration: const InputDecoration(
                      labelText: "Saved Amount (\$)",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.savings),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value!.isEmpty ? "Enter saved amount" : null,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _addTripFund,
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text("Save to Firestore"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // REAL-TIME LIST FROM FIRESTORE
            Expanded(
              child: StreamBuilder(
                stream: _travelFunds
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Calculate total saved for aggregate display
                  double totalSaved = 0;
                  for (var doc in snapshot.data!.docs) {
                    totalSaved += doc['saved_amount'];
                  }

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            final DocumentSnapshot document =
                                snapshot.data!.docs[index];
                            final String name = document['trip_name'];
                            final double amount = document['saved_amount'];

                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              // Highlight if balance is zero 
                              color: amount == 0 ? Colors.red[50] : Colors.white,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: amount == 0
                                      ? Colors.red
                                      : Colors.green,
                                  child: const Icon(Icons.attach_money,
                                      color: Colors.white),
                                ),
                                title: Text(
                                  name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text("Saved: \$${amount.toStringAsFixed(2)}"),
                                trailing: amount == 0
                                    ? const Text(
                                        "Start saving!", // Warning message 
                                        style: TextStyle(
                                            color: Colors.red,
                                            fontWeight: FontWeight.bold),
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
                      // AGGREGATE TOTAL DISPLAY 
                      Container(
                        padding: const EdgeInsets.all(15.0),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: Colors.blueAccent.withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Total Travel Savings:",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              "\$${totalSaved.toStringAsFixed(2)}",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.blueAccent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}