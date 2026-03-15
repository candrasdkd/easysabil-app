import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/sensus_model.dart';
import '../../models/family_model.dart';
import '../../models/user_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _selectedKelompok;
  UserModel? _currentUser;
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _currentUser = UserModel.fromFirestore(doc.data()!, doc.id);
          _isLoadingUser = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF6366F1)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('sensus').snapshots(),
        builder: (context, sensusSnapshot) {
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('families').snapshots(),
            builder: (context, familySnapshot) {
              if (sensusSnapshot.connectionState == ConnectionState.waiting ||
                  familySnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
              }

              final allMembers = sensusSnapshot.data?.docs
                      .map((doc) => Sensus.fromFirestore(doc.data() as Map<String, dynamic>, doc.id))
                      .toList() ??
                  [];

              final allFamilies = familySnapshot.data?.docs
                      .map((doc) => FamilyModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id))
                      .toList() ??
                  [];

              List<Sensus> filteredMembers = allMembers;
              if (_selectedKelompok != null && _selectedKelompok!.isNotEmpty) {
                filteredMembers = allMembers.where((m) => m.kelompok == _selectedKelompok).toList();
              } else if (_currentUser?.status == 3 || _currentUser?.status == 5) {
                filteredMembers = allMembers.where((m) => m.kelompok == _currentUser?.kelompok).toList();
              }

              final activeMembers = filteredMembers.where((m) => m.isActive && !m.isEducate).toList();
              final total = activeMembers.length;
              final totalLaki = activeMembers.where((m) => m.gender == 'Laki - Laki').length;
              final totalPerempuan = activeMembers.where((m) => m.gender == 'Perempuan').length;
              
              final totalKepalaKeluarga = filteredMembers.where((m) => m.marriageStatus == 'Menikah' && m.gender == 'Laki - Laki').length;
              final totalDuafa = filteredMembers.where((m) => m.isDuafa).length;
              final totalJanda = filteredMembers.where((m) => m.marriageStatus == 'Janda').length;
              final totalDuda = filteredMembers.where((m) => m.marriageStatus == 'Duda').length;
              final totalBinaan = filteredMembers.where((m) => m.isEducate).length;

              final Map<String, Map<String, int>> educationStats = {};
              for (var m in activeMembers) {
                final level = m.level.isEmpty ? 'Lainnya' : m.level;
                educationStats.putIfAbsent(level, () => {'total': 0, 'laki': 0, 'perempuan': 0});
                educationStats[level]!['total'] = educationStats[level]!['total']! + 1;
                if (m.gender == 'Laki - Laki') {
                  educationStats[level]!['laki'] = educationStats[level]!['laki']! + 1;
                } else if (m.gender == 'Perempuan') {
                  educationStats[level]!['perempuan'] = educationStats[level]!['perempuan']! + 1;
                }
              }
              final sortedEducationLevels = educationStats.keys.toList()..sort((a, b) => educationStats[b]!['total']!.compareTo(educationStats[a]!['total']!));

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildAppBar(),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFilterSection(allFamilies),
                          const SizedBox(height: 24),
                          _buildHeroCard(total, totalLaki, totalPerempuan),
                          const SizedBox(height: 20),
                          _buildStatsGrid(totalKepalaKeluarga, totalDuafa, totalJanda, totalDuda),
                          const SizedBox(height: 20),
                          _buildBinaanCard(totalBinaan),
                          const SizedBox(height: 32),
                          _buildSectionHeader(Icons.school_rounded, "Distribusi Pendidikan"),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final level = sortedEducationLevels[index];
                          return _buildEducationItem(level, educationStats[level]!);
                        },
                        childCount: sortedEducationLevels.length,
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140.0,
      elevation: 0,
      pinned: true,
      stretch: true,
      backgroundColor: const Color(0xFF4F46E5),
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: false,
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: const Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Ringkasan Data",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              "Statistik Anggota & Keluarga",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFF818CF8)],
                ),
              ),
            ),
            Positioned(
              right: -50,
              top: -20,
              child: Icon(
                Icons.analytics_rounded,
                size: 200,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF4F46E5), size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSection(List<FamilyModel> families) {
    if (_currentUser?.status == 3 || _currentUser?.status == 5) return const SizedBox.shrink();

    final kelompokOptions = families.map((f) => f.kelompok).toSet().toList()..sort();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          canvasColor: Colors.white,
          buttonTheme: ButtonTheme.of(context).copyWith(
            alignedDropdown: true,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectedKelompok,
            hint: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text("Lihat Semua Kelompok", style: TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
            ),
            isExpanded: true,
            icon: const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF9CA3AF)),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text("Semua Kelompok", style: TextStyle(fontWeight: FontWeight.w500)),
                ),
              ),
              ...kelompokOptions.map((k) => DropdownMenuItem(
                value: k,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(k, style: const TextStyle(fontWeight: FontWeight.w500)),
                ),
              )),
            ],
            onChanged: (val) => setState(() => _selectedKelompok = val),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(int total, int laki, int perempuan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Total Anggota Aktif",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                "$total",
                style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Jiwa",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildGenderStat(Icons.male_rounded, "Laki-laki", laki, const Color(0xFF3B82F6)),
              const SizedBox(width: 40),
              _buildGenderStat(Icons.female_rounded, "Perempuan", perempuan, const Color(0xFFEC4899)),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (total > 0)
                    Expanded(
                      flex: laki,
                      child: Container(color: const Color(0xFF3B82F6)),
                    ),
                  if (total > 0)
                    Expanded(
                      flex: perempuan,
                      child: Container(color: const Color(0xFFEC4899)),
                    ),
                  if (total == 0)
                    Expanded(child: Container(color: const Color(0xFFE5E7EB))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderStat(IconData icon, String label, int count, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "$count",
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(int kk, int duafa, int janda, int duda) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        _buildStatCard(
          "Kepala Keluarga",
          "$kk",
          Icons.home_work_rounded,
          const Color(0xFF10B981),
          "KK",
        ),
        _buildStatCard(
          "Kaum Duafa",
          "$duafa",
          Icons.favorite_rounded,
          const Color(0xFFF59E0B),
          "Orang",
        ),
        _buildStatCard(
          "Status Janda",
          "$janda",
          Icons.person_pin_circle_rounded,
          const Color(0xFF8B5CF6),
          "Orang",
        ),
        _buildStatCard(
          "Status Duda",
          "$duda",
          Icons.person_pin_rounded,
          const Color(0xFF6366F1),
          "Orang",
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, String unit) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                  letterSpacing: -1,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBinaanCard(int count) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Anggota Binaan",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "$count Orang",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEducationItem(String level, Map<String, int> data) {
    final int total = data['total']!;
    final int laki = data['laki']!;
    final int perempuan = data['perempuan']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                level,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF374151),
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "$total Orang",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4F46E5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (total > 0)
                    Expanded(
                      flex: laki,
                      child: Container(color: const Color(0xFF3B82F6).withOpacity(0.8)),
                    ),
                  if (total > 0)
                    Expanded(
                      flex: perempuan,
                      child: Container(color: const Color(0xFFEC4899).withOpacity(0.8)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSmallLegend("L", laki, const Color(0xFF3B82F6)),
              _buildSmallLegend("P", perempuan, const Color(0xFFEC4899)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallLegend(String label, int value, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          "$label: $value",
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}
