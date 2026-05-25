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

// ─────────────────────────── THEME ───────────────────────────
const kGreen = Color(0xFF1A7A45);
const kGreenLight = Color(0xFFE6F4ED);
const kRedLight = Color(0xFFFFECEC);
const kBg = Color(0xFFF0F2F5);

class LostFoundApp extends StatelessWidget {
  const LostFoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: kGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const MainShell(),
    );
  }
}

// ─────────────────────────── SHELL (tabs) ───────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          FeedPage(),
          MyPostsPage(),
          ReportPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: kGreenLight,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(Icons.dynamic_feed, color: kGreen),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: kGreen),
            label: 'My Posts',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle, color: kGreen),
            label: 'Report',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── FEED PAGE ───────────────────────────
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});
  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  String _search = '';
  String _filter = 'All';

  final _filters = ['All', 'Lost', 'Found', 'Active', 'Recovered', 'Claimed'];

  // ── mark recovered ──
  Future<void> _markRecovered(String id) async {
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(id)
        .update({'status': 'recovered'});
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Marked as recovered')));
  }

  // ── claim item ──
  Future<void> _claimItem(String postId) async {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Claim Verification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField('Your Name', nameCtrl),
            const SizedBox(height: 10),
            _dialogField('Student ID', idCtrl),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(
                context, {'name': nameCtrl.text.trim(), 'id': idCtrl.text.trim()}),
            style: ElevatedButton.styleFrom(
                backgroundColor: kGreen, foregroundColor: Colors.white),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (result == null) return;

    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .update({
      'status': 'claimed',
      'claimedByName': result['name'],
      'claimedById': result['id'],
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Item claimed & verified')));
  }

  // ── show contact ──
  void _showContact(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 28,
              backgroundColor: kGreenLight,
              child: Text(
                (data['studentName'] ?? '?')[0].toUpperCase(),
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: kGreen),
              ),
            ),
            const SizedBox(height: 10),
            Text(data['studentName'] ?? 'Unknown',
                style:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Student ID: ${data['studentId'] ?? '—'}',
                style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 2),
            Text('Contact: ${data['contactNumber'] ?? '—'}',
                style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.call),
                label: const Text('Contact Owner'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ──
            Container(
              color: kGreen,
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('OLFU Antipolo',
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 11)),
                            const Text('Lost & Found',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined,
                            color: Colors.white),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Notifications not implemented yet"),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),

                      IconButton(
                        icon: const Icon(Icons.account_circle_outlined,
                            color: Colors.white),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Profile not implemented yet"),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // ── Search ──
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _search = v.toLowerCase()),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search items, descriptions...',
                        hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 13),
                        border: InputBorder.none,
                        icon: Icon(Icons.search,
                            color: Colors.white.withOpacity(0.7)),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Filter chips ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters
                      .map((f) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(f,
                          style: TextStyle(
                              fontSize: 12,
                              color: _filter == f
                                  ? Colors.white
                                  : Colors.black87)),
                      selected: _filter == f,
                      selectedColor: kGreen,
                      backgroundColor: Colors.grey.shade100,
                      checkmarkColor: Colors.white,
                      side: BorderSide.none,
                      onSelected: (_) =>
                          setState(() => _filter = f),
                    ),
                  ))
                      .toList(),
                ),
              ),
            ),

            // ── Feed ──
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .orderBy('time', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(color: kGreen));
                  }

                  final docs = snapshot.data!.docs.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final title =
                    (d['title'] ?? '').toString().toLowerCase();
                    final desc =
                    (d['description'] ?? '').toString().toLowerCase();
                    final typeVal = d['type'] ?? 'Lost';
                    final status =
                    (d['status'] ?? 'active').toString().toLowerCase();

                    final matchSearch = _search.isEmpty ||
                        title.contains(_search) ||
                        desc.contains(_search);

                    final matchFilter = switch (_filter) {
                      'All' => true,
                      'Lost' => typeVal == 'Lost',
                      'Found' => typeVal == 'Found',
                      'Active' => status == 'active',
                      'Recovered' => status == 'recovered',
                      'Claimed' => status == 'claimed',
                      _ => true,
                    };

                    return matchSearch && matchFilter;
                  }).toList();

                  if (docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inbox_outlined,
                              size: 52, color: Colors.grey.shade400),
                          const SizedBox(height: 10),
                          Text('No items found',
                              style: TextStyle(color: Colors.grey.shade500)),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    itemCount: docs.length,
                    itemBuilder: (ctx, i) {
                      final data =
                      docs[i].data() as Map<String, dynamic>;
                      final id = docs[i].id;
                      return _PostCard(
                        data: data,
                        id: id,
                        onContact: () => _showContact(data),
                        onRecover: () => _markRecovered(id),
                        onClaim: () => _claimItem(id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController c) {
    return TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFF6F7F9),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
      ),
    );
  }
}

// ─────────────────────────── POST CARD ───────────────────────────
class _PostCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String id;
  final VoidCallback onContact;
  final VoidCallback onRecover;
  final VoidCallback onClaim;

  const _PostCard({
    required this.data,
    required this.id,
    required this.onContact,
    required this.onRecover,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final typeVal = data['type'] ?? 'Lost';
    final status = (data['status'] ?? 'active').toString().toLowerCase();
    final isLost = typeVal == 'Lost';
    final isDone = status != 'active';
    final location = data['location'] ?? '';

    final badgeBg = isLost ? kRedLight : kGreenLight;
    final badgeColor = isLost ? Colors.red.shade700 : kGreen;
    final tagBg = isLost ? kRedLight : kGreenLight;
    final tagColor = isLost ? const Color(0xFF922B21) : const Color(0xFF0F6E56);

    Color statusColor;
    String statusLabel;
    switch (status) {
      case 'recovered':
        statusColor = Colors.blue.shade600;
        statusLabel = 'Recovered';
        break;
      case 'claimed':
        statusColor = Colors.orange.shade700;
        statusLabel = 'Claimed';
        break;
      default:
        statusColor = kGreen;
        statusLabel = 'Active';
    }

    return Opacity(
      opacity: isDone ? 0.65 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(
                      isLost ? Icons.search_off : Icons.location_on,
                      color: badgeColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['title'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                            overflow: TextOverflow.ellipsis),
                        Text(
                            'By ${data['studentName'] ?? ''} · ${data['studentId'] ?? ''}',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: tagBg,
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(typeVal,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tagColor)),
                  ),
                ],
              ),

              // ── Location ──
              if (location.isNotEmpty) ...[
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(Icons.place_outlined,
                        size: 12, color: Colors.grey.shade400),
                    const SizedBox(width: 3),
                    Text(location,
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade500)),
                  ],
                ),
              ],

              // ── Description ──
              const SizedBox(height: 7),
              Text(data['description'] ?? '',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                      height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),

              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),

              // ── Footer ──
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                        color: statusColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Text(statusLabel,
                      style: TextStyle(
                          fontSize: 10, color: Colors.grey.shade600)),
                  const Spacer(),
                  _footerBtn(
                      label: 'Contact',
                      icon: Icons.person_outline,
                      onTap: onContact,
                      bg: Colors.grey.shade100,
                      fg: Colors.black87),
                  if (!isDone) ...[
                    const SizedBox(width: 6),
                    if (isLost)
                      _footerBtn(
                          label: 'Found it',
                          icon: Icons.check_circle_outline,
                          onTap: onRecover,
                          bg: const Color(0xFFE3F0FB),
                          fg: Colors.blue.shade700),
                    if (!isLost)
                      _footerBtn(
                          label: 'Claim',
                          icon: Icons.handshake_outlined,
                          onTap: onClaim,
                          bg: kGreenLight,
                          fg: kGreen),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerBtn({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required Color bg,
    required Color fg,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration:
        BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500, color: fg)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── MY POSTS PAGE ───────────────────────────
class MyPostsPage extends StatefulWidget {
  const MyPostsPage({super.key});
  @override
  State<MyPostsPage> createState() => _MyPostsPageState();
}

class _MyPostsPageState extends State<MyPostsPage> {
  final _idCtrl = TextEditingController();
  String? _searchId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('My Posts'),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idCtrl,
                    decoration: InputDecoration(
                      hintText: 'Enter your Student ID',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () =>
                      setState(() => _searchId = _idCtrl.text.trim()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Search'),
                ),
              ],
            ),
          ),
          if (_searchId != null && _searchId!.isNotEmpty)
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .where('studentId', isEqualTo: _searchId)
                    .orderBy('time', descending: true)
                    .snapshots(),
                builder: (ctx, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(color: kGreen));
                  }
                  final docs = snap.data!.docs;
                  if (docs.isEmpty) {
                    return Center(
                      child: Text('No posts found for ID: $_searchId',
                          style: TextStyle(color: Colors.grey.shade500)),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: docs.length,
                    itemBuilder: (c, i) {
                      final data =
                      docs[i].data() as Map<String, dynamic>;
                      final id = docs[i].id;
                      return _PostCard(
                        data: data,
                        id: id,
                        onContact: () {},
                        onRecover: () async {
                          await FirebaseFirestore.instance
                              .collection('posts')
                              .doc(id)
                              .update({'status': 'recovered'});
                        },
                        onClaim: () {},
                      );
                    },
                  );
                },
              ),
            )
          else
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.badge_outlined,
                        size: 52, color: Colors.grey.shade300),
                    const SizedBox(height: 10),
                    Text('Enter your Student ID to see your posts',
                        style: TextStyle(color: Colors.grey.shade400)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────── REPORT PAGE ───────────────────────────
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});
  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  String _type = 'Lost';
  bool _loading = false;

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final id = _idCtrl.text.trim();
    final contact = _contactCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final location = _locationCtrl.text.trim();

    if (name.isEmpty || title.isEmpty || desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    setState(() => _loading = true);

    await FirebaseFirestore.instance.collection('posts').add({
      'title': title,
      'description': desc,
      'type': _type,
      'studentName': name,
      'studentId': id,
      'contactNumber': contact,
      'location': location,
      'status': 'active',
      'time': FieldValue.serverTimestamp(),
    });

    _nameCtrl.clear();
    _idCtrl.clear();
    _contactCtrl.clear();
    _titleCtrl.clear();
    _descCtrl.clear();
    _locationCtrl.clear();

    setState(() => _loading = false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Posted successfully!'),
        backgroundColor: kGreen,
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _idCtrl.dispose();
    _contactCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('Report an Item'),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Type selector ──
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  _typeBtn('Lost', Icons.search_off),
                  _typeBtn('Found', Icons.location_on),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Your Info ──
            _sectionLabel('Your Information'),
            const SizedBox(height: 10),
            _card(
              child: Column(
                children: [
                  _field('Full Name *', _nameCtrl, Icons.person_outline),
                  const SizedBox(height: 10),
                  _field('Student ID', _idCtrl, Icons.badge_outlined),
                  const SizedBox(height: 10),
                  _field('Contact Number', _contactCtrl, Icons.phone_outlined),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Item Info ──
            _sectionLabel('Item Details'),
            const SizedBox(height: 10),
            _card(
              child: Column(
                children: [
                  _field('Item Title *', _titleCtrl, Icons.label_outline),
                  const SizedBox(height: 10),
                  _field('Last Known Location', _locationCtrl,
                      Icons.place_outlined),
                  const SizedBox(height: 10),
                  _field('Description *', _descCtrl, Icons.notes,
                      maxLines: 3),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Submit ──
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Icon(Icons.send_rounded),
                label: Text(_loading ? 'Posting...' : 'Post Item'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _typeBtn(String v, IconData icon) {
    final selected = _type == v;
    final color = v == 'Lost' ? Colors.red.shade600 : kGreen;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = v),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: selected ? Colors.white : Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(v,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.black54,
          letterSpacing: 0.5));

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4))
      ],
    ),
    child: child,
  );

  Widget _field(String label, TextEditingController c, IconData icon,
      {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        filled: true,
        fillColor: const Color(0xFFF6F7F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}