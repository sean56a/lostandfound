import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const LostFoundApp());
}

class LostFoundApp extends StatelessWidget {
  const LostFoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF008C45);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: primaryGreen),
        scaffoldBackgroundColor: const Color(0xFFF2F4F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  final nameController = TextEditingController();
  final studentIdController = TextEditingController();
  final contactController = TextEditingController();
  final titleController = TextEditingController();
  final descController = TextEditingController();

  String searchQuery = "";
  String filter = "All";
  String type = "Lost";
  bool loading = false;

  // ================= CREATE POST =================
  Future<void> addPost() async {
    final name = nameController.text.trim();
    final studentId = studentIdController.text.trim();
    final contact = contactController.text.trim();
    final title = titleController.text.trim();
    final desc = descController.text.trim();

    if (title.isEmpty || desc.isEmpty || name.isEmpty) return;

    setState(() => loading = true);

    await FirebaseFirestore.instance.collection("posts").add({
      "title": title,
      "description": desc,
      "type": type,
      "studentName": name,
      "studentId": studentId,
      "contactNumber": contact,
      "status": "active",
      "time": FieldValue.serverTimestamp(),
    });

    nameController.clear();
    studentIdController.clear();
    contactController.clear();
    titleController.clear();
    descController.clear();

    setState(() => loading = false);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Posted successfully")),
    );
  }

  Future<void> markRecovered(String id) async {
    await FirebaseFirestore.instance.collection("posts").doc(id).update({
      "status": "recovered",
    });
  }

  Future<void> claimItem(String postId) async {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Claim Item Verification"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Your Name"),
              ),
              TextField(
                controller: idCtrl,
                decoration: const InputDecoration(labelText: "Student ID"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, {
                  "name": nameCtrl.text.trim(),
                  "id": idCtrl.text.trim(),
                });
              },
              child: const Text("Confirm"),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    final name = result["name"]!;
    final id = result["id"]!;

    await FirebaseFirestore.instance.collection("posts").doc(postId).update({
      "status": "claimed",
      "claimedByName": name,
      "claimedById": id,
    });

    final matches = await FirebaseFirestore.instance
        .collection("posts")
        .where("studentId", isEqualTo: id)
        .get();

    for (var doc in matches.docs) {
      await doc.reference.update({
        "status": "claimed",
        "claimedByName": name,
        "claimedById": id,
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Item claimed & verified")),
    );
  }

  void showContact(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                (data["studentName"] ?? "Unknown").toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text("Student ID: ${data["studentId"] ?? ""}"),
              Text("Contact: ${data["contactNumber"] ?? ""}"),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.call),
                label: const Text("Contact Owner"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF008C45),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color typeColor(String t) =>
      t == "Lost" ? Colors.redAccent : Colors.green;

  IconData typeIcon(String t) =>
      t == "Lost" ? Icons.search_off : Icons.location_on;

  Widget filterChip(String label) {
    final selected = filter == label;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: const Color(0xFF008C45),
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.black87,
        ),
        onSelected: (_) => setState(() => filter = label),
      ),
    );
  }

  Color statusColor(String status) {
    switch (status) {
      case "recovered":
        return Colors.grey;
      case "claimed":
        return Colors.blueGrey;
      default:
        return const Color(0xFF008C45);
    }
  }

  IconData statusIcon(String status) {
    switch (status) {
      case "recovered":
        return Icons.check_circle;
      case "claimed":
        return Icons.handshake;
      default:
        return Icons.access_time;
    }
  }

  // ================= FIXED FEED FILTER (IMPORTANT FIX) =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lost & Found")),

      body: Column(
        children: [

          // INPUT (UNCHANGED)
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 18),
              ],
            ),
            child: Column(
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")),
                TextField(controller: studentIdController, decoration: const InputDecoration(labelText: "Student ID")),
                TextField(controller: contactController, decoration: const InputDecoration(labelText: "Contact")),
                TextField(controller: titleController, decoration: const InputDecoration(labelText: "Item Title")),
                TextField(controller: descController, maxLines: 2, decoration: const InputDecoration(labelText: "Description")),

                const SizedBox(height: 10),

                Row(
                  children: [
                    ChoiceChip(
                      label: const Text("Lost"),
                      selected: type == "Lost",
                      onSelected: (_) => setState(() => type = "Lost"),
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text("Found"),
                      selected: type == "Found",
                      onSelected: (_) => setState(() => type = "Found"),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: loading ? null : addPost,
                    icon: loading
                        ? const CircularProgressIndicator(strokeWidth: 2)
                        : const Icon(Icons.send),
                    label: const Text("Post Item"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008C45),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // SEARCH
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              onChanged: (val) => setState(() => searchQuery = val.toLowerCase()),
              decoration: const InputDecoration(
                hintText: "Search items...",
                border: InputBorder.none,
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),

          const SizedBox(height: 5),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                filterChip("All"),
                filterChip("Lost"),
                filterChip("Found"),
                filterChip("active"),
                filterChip("recovered"),
                filterChip("claimed"),
              ],
            ),
          ),

          const SizedBox(height: 5),

          // ================= FIXED STREAM FILTER =================
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("posts")
                  .orderBy("time", descending: true)
                  .snapshots(),

              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  final title = (data["title"] ?? "").toString().toLowerCase();
                  final desc = (data["description"] ?? "").toString().toLowerCase();
                  final typeVal = data["type"] ?? "Lost";
                  final status = data["status"] ?? "active";

                  final matchesSearch =
                      searchQuery.isEmpty ||
                          title.contains(searchQuery) ||
                          desc.contains(searchQuery);

                  final matchesFilter = switch (filter) {
                    "All" => true,
                    "Lost" => typeVal == "Lost",
                    "Found" => typeVal == "Found",
                    "active" => status == "active",
                    "recovered" => status == "recovered",
                    "claimed" => status == "claimed",
                    _ => true,
                  };

                  return matchesSearch && matchesFilter;
                }).toList();

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final id = docs[i].id;

                    final title = data["title"] ?? "";
                    final desc = data["description"] ?? "";
                    final typeVal = data["type"] ?? "Lost";
                    final status = data["status"] ?? "active";

                    final isDone = status != "active";

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: typeColor(typeVal),
                                child: Icon(typeIcon(typeVal), color: Colors.white),
                              ),
                              const SizedBox(width: 10),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text("By: ${data["studentName"] ?? ""}",
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                  ],
                                ),
                              ),

                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor(status),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(status.toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),
                          Text(desc),

                          const SizedBox(height: 10),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton.icon(
                                onPressed: () => showContact(data),
                                icon: const Icon(Icons.person),
                                label: const Text("Contact"),
                              ),

                              if (!isDone && typeVal == "Lost")
                                TextButton.icon(
                                  onPressed: () => markRecovered(id),
                                  icon: const Icon(Icons.check_circle),
                                  label: const Text("Recovered"),
                                ),

                              if (!isDone && typeVal == "Found")
                                TextButton.icon(
                                  onPressed: () => claimItem(id),
                                  icon: const Icon(Icons.handshake),
                                  label: const Text("Claim"),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}