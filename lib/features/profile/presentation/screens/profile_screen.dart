import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/auth/domain/entities/app_user.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary), onPressed: () => context.pop()),
        title: const Text('INSTITUTIONAL PROFILE', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 1.2)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.borderLight, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _ProfessionalProfileHeader(user: user),
            _ProfessionalInfoSection(
              title: user.department == 'Citizen' ? 'Citizen Profile' : 'Academic Credentials',
              items: [
                _InfoRow(label: 'Full Legal Name', value: user.fullName, icon: LucideIcons.user),
                if (user.department != 'Citizen')
                  _InfoRow(label: 'Department', value: user.department, icon: LucideIcons.bookOpen),
                if (user.year != 'N/A')
                  _InfoRow(label: 'Academic Year', value: user.year, icon: LucideIcons.calendar),
                _InfoRow(
                  label: user.department == 'Citizen' ? 'Citizen ID / Aadhaar' : 'Institutional ID (USN)',
                  value: user.usn,
                  icon: LucideIcons.badgeCheck,
                ),
                _InfoRow(label: user.department == 'Citizen' ? 'Primary Email' : 'Official Email', value: user.email, icon: LucideIcons.mail),
              ],
            ),
            _ProfessionalInfoSection(
              title: 'Emergency Details',
              items: [
                _InfoRow(label: 'Emergency Contact', value: user.emergencyContact, icon: LucideIcons.phoneCall),
                _InfoRow(label: 'Blood Group', value: user.bloodGroup, icon: LucideIcons.droplet),
                if (user.department != 'Citizen')
                  _InfoRow(label: 'Residence Type', value: user.residenceType.name.toUpperCase(), icon: LucideIcons.home),
              ],
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlinedButton.icon(
                onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
                icon: const Icon(LucideIcons.logOut, size: 18),
                label: const Text('TERMINATE SESSION'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.1),
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

class _ProfessionalProfileHeader extends StatelessWidget {
  final AppUser user;
  const _ProfessionalProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2), shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primary.withValues(alpha: 0.05),
              child: Text(user.fullName[0], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primary)),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                  child: Text(user.studentId, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfessionalInfoSection extends StatelessWidget {
  final String title;
  final List<_InfoRow> items;
  const _ProfessionalInfoSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 12),
          child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 1.1)),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final isLast = i == items.length - 1;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 18, color: AppColors.textSecondary),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                              const SizedBox(height: 2),
                              Text(item.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(height: 1, color: AppColors.borderLight, indent: 50),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  final IconData icon;
  const _InfoRow({required this.label, required this.value, required this.icon});
}
