import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:campulse/core/theme/app_colors.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() => setState(() => _query = _searchController.text.toLowerCase()));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Search Bar ────────────────────────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by name, USN, email...',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(LucideIcons.x, size: 16),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.emergencyNavy, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TabBar(
                controller: _tabController,
                labelColor: AppColors.emergencyNavy,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.emergencyNavy,
                indicatorWeight: 2.5,
                tabs: const [
                  Tab(text: '🎓  CAMPUS MEMBERS'),
                  Tab(text: '🛡️  RESPONSE TEAM'),
                ],
              ),
            ],
          ),
        ),

        // ── Tab Content ───────────────────────────────────────────────────
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _UsersListView(roleFilter: 'student', query: _query),
              _UsersListView(roleFilter: 'security', query: _query),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stream-driven list for a given role
// ─────────────────────────────────────────────────────────────────────────────
class _UsersListView extends StatelessWidget {
  final String roleFilter;
  final String query;
  const _UsersListView({required this.roleFilter, required this.query});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: roleFilter)
          .orderBy('fullName')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.emergencyNavy));
        }
        if (snapshot.hasError) {
          return _FallbackUsersListView(roleFilter: roleFilter, query: query);
        }

        final docs = snapshot.data?.docs ?? [];
        final filtered = docs.where((d) {
          if (query.isEmpty) return true;
          final data = d.data() as Map<String, dynamic>;
          final name = (data['fullName'] ?? '').toString().toLowerCase();
          final usn = (data['usn'] ?? '').toString().toLowerCase();
          final email = (data['email'] ?? '').toString().toLowerCase();
          final dept = (data['department'] ?? '').toString().toLowerCase();
          return name.contains(query) || usn.contains(query) || email.contains(query) || dept.contains(query);
        }).toList();

        if (filtered.isEmpty) {
          return _EmptyState(roleFilter: roleFilter, hasQuery: query.isNotEmpty);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final doc = filtered[i];
            final data = doc.data() as Map<String, dynamic>;
            return _UserCard(docId: doc.id, data: data, roleFilter: roleFilter)
                .animate(delay: Duration(milliseconds: i * 40))
                .fadeIn()
                .slideX(begin: 0.08);
          },
        );
      },
    );
  }
}

// Fallback without orderBy in case the composite index doesn't exist
class _FallbackUsersListView extends StatelessWidget {
  final String roleFilter;
  final String query;
  const _FallbackUsersListView({required this.roleFilter, required this.query});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: roleFilter)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.emergencyNavy));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}', style: const TextStyle(color: AppColors.sosRed)),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final filtered = docs.where((d) {
          if (query.isEmpty) return true;
          final data = d.data() as Map<String, dynamic>;
          final name = (data['fullName'] ?? '').toString().toLowerCase();
          final usn = (data['usn'] ?? '').toString().toLowerCase();
          final email = (data['email'] ?? '').toString().toLowerCase();
          final dept = (data['department'] ?? '').toString().toLowerCase();
          return name.contains(query) || usn.contains(query) || email.contains(query) || dept.contains(query);
        }).toList();

        if (filtered.isEmpty) {
          return _EmptyState(roleFilter: roleFilter, hasQuery: query.isNotEmpty);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final doc = filtered[i];
            final data = doc.data() as Map<String, dynamic>;
            return _UserCard(docId: doc.id, data: data, roleFilter: roleFilter)
                .animate(delay: Duration(milliseconds: i * 40))
                .fadeIn()
                .slideX(begin: 0.08);
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual User Card
// ─────────────────────────────────────────────────────────────────────────────
class _UserCard extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;
  final String roleFilter;
  const _UserCard({required this.docId, required this.data, required this.roleFilter});

  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  bool _expanded = false;
  bool _deleting = false;

  Future<void> _confirmDelete(BuildContext context, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.sosRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.trash2, color: AppColors.sosRed, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Remove from System',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ],
        ),
        content: RichText(
          text: TextSpan(
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5),
            children: [
              const TextSpan(text: 'Are you sure you want to permanently remove '),
              TextSpan(
                text: name,
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
              ),
              const TextSpan(text: ' from the system?\n\n'),
              const TextSpan(
                text: 'This will delete their profile data from Firestore. Their Firebase Auth account will remain unless revoked manually.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.sosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(LucideIcons.trash2, size: 15),
            label: const Text('YES, REMOVE', style: TextStyle(fontWeight: FontWeight.w900)),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      setState(() => _deleting = true);
      try {
        await FirebaseFirestore.instance.collection('users').doc(widget.docId).delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name has been removed from the system.'),
              backgroundColor: AppColors.sosRed,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          setState(() => _deleting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to remove: $e'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final isStudent = widget.roleFilter == 'student';

    final name = d['fullName'] ?? 'Unknown';
    final email = d['email'] ?? '—';
    final usn = d['usn'] ?? '—';
    final dept = d['department'] ?? '—';
    final year = d['year'] ?? '—';
    final blood = d['bloodGroup'] ?? '—';
    final phone = d['emergencyContact'] ?? '—';
    final uid = d['uid'] ?? '—';
    final profileDone = d['profileCompleted'] == true;
    final verified = d['verificationCompleted'] == true;

    // Avatar initials
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase()
        : '?';

    final Color accentColor = isStudent
        ? const Color(0xFF6366F1)   // indigo for students
        : const Color(0xFF0F766E);  // teal for security

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _expanded ? accentColor.withOpacity(0.4) : const Color(0xFFE2E8F0),
            width: _expanded ? 1.5 : 1,
          ),
          boxShadow: [
            if (_expanded)
              BoxShadow(color: accentColor.withOpacity(0.08), blurRadius: 20, spreadRadius: 2),
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            // ── Header Row ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accentColor, accentColor.withOpacity(0.7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Name & USN
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isStudent ? 'USN: $usn' : 'ID: $usn',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _StatusBadge(label: isStudent ? dept : 'Security Officer', color: accentColor),
                            if (isStudent) ...[
                              const SizedBox(width: 6),
                              _StatusBadge(label: 'Year $year', color: const Color(0xFF64748B)),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Expand chevron + verification dots
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        _expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _MiniDot(active: profileDone, label: 'Profile'),
                          const SizedBox(width: 4),
                          _MiniDot(active: verified, label: 'Verified'),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Expanded Details ─────────────────────────────────────────
            if (_expanded) ...[
              Divider(height: 1, color: Colors.grey.shade100),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _DetailRow(icon: LucideIcons.mail, label: 'Email', value: email),
                    _DetailRow(icon: LucideIcons.phone, label: 'Emergency Contact', value: phone),
                    _DetailRow(icon: LucideIcons.droplets, label: 'Blood Group', value: blood),
                    _DetailRow(icon: LucideIcons.building2, label: 'Department', value: dept),
                    if (isStudent) _DetailRow(icon: LucideIcons.graduationCap, label: 'Year', value: year),
                    _DetailRow(icon: LucideIcons.fingerprint, label: 'UID', value: uid, monospace: true),
                    const SizedBox(height: 12),
                    // Verification status row
                    Row(
                      children: [
                        Expanded(
                          child: _StatusTile(
                            icon: LucideIcons.userCheck,
                            label: 'Profile',
                            active: profileDone,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatusTile(
                            icon: LucideIcons.shieldCheck,
                            label: 'Verified',
                            active: verified,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // ── Delete Button ─────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _deleting ? null : () => _confirmDelete(context, name),
                        icon: _deleting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.sosRed),
                              )
                            : const Icon(LucideIcons.trash2, size: 15),
                        label: Text(
                          _deleting ? 'REMOVING...' : 'REMOVE FROM SYSTEM',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.sosRed,
                          side: BorderSide(color: AppColors.sosRed.withOpacity(0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool monospace;
  const _DetailRow({required this.icon, required this.label, required this.value, this.monospace = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _MiniDot extends StatelessWidget {
  final bool active;
  final String label;
  const _MiniDot({required this.active, required this.label});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: active ? AppColors.sosSuccess : Colors.grey.shade300,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  const _StatusTile({required this.icon, required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.sosSuccess : const Color(0xFF94A3B8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: (active ? AppColors.sosSuccess : Colors.grey).withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(active ? LucideIcons.checkCircle2 : LucideIcons.xCircle, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String roleFilter;
  final bool hasQuery;
  const _EmptyState({required this.roleFilter, required this.hasQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasQuery ? LucideIcons.searchX : LucideIcons.users,
            size: 52,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            hasQuery ? 'No results found' : 'No ${roleFilter == 'student' ? 'students' : 'officers'} registered yet',
            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 14),
          ),
          if (hasQuery) ...[
            const SizedBox(height: 6),
            const Text(
              'Try a different name, USN, or email',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
