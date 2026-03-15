import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/sensus_model.dart';
import '../../models/user_model.dart';

class SensusListScreen extends StatefulWidget {
  const SensusListScreen({super.key});

  @override
  State<SensusListScreen> createState() => _SensusListScreenState();
}

class _SensusListScreenState extends State<SensusListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String? _selectedKelompok;
  String? _selectedStatus;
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF6366F1))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('sensus').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Terjadi kesalahan data.'));
          }

          final allMembers = snapshot.data!.docs
                  .map((doc) => Sensus.fromFirestore(doc.data() as Map<String, dynamic>, doc.id))
                  .toList();

          // Filtering logic
          List<Sensus> filteredMembers = allMembers.where((m) {
            final matchesSearch = m.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                                 m.alias.toLowerCase().contains(_searchQuery.toLowerCase());
            
            bool matchesKelompok = true;
            if (_selectedKelompok != null) {
              matchesKelompok = m.kelompok == _selectedKelompok;
            } else if (_currentUser?.status == 3 || _currentUser?.status == 5) {
              matchesKelompok = m.kelompok == _currentUser?.kelompok;
            }

            bool matchesStatus = true;
            if (_selectedStatus != null) {
              if (_selectedStatus == "Duafa") matchesStatus = m.isDuafa;
              if (_selectedStatus == "Binaan") matchesStatus = m.isEducate;
              if (_selectedStatus == "Aktif") matchesStatus = m.isActive && !m.isEducate;
              if (_selectedStatus == "Menikah") matchesStatus = m.marriageStatus == "Menikah";
              if (_selectedStatus == "Janda") matchesStatus = m.marriageStatus == "Janda";
              if (_selectedStatus == "Duda") matchesStatus = m.marriageStatus == "Duda";
            }

            return matchesSearch && matchesKelompok && matchesStatus;
          }).toList();

          // Sort by name
          filteredMembers.sort((a, b) => a.name.compareTo(b.name));

          final kelompokOptions = allMembers.map((m) => m.kelompok).toSet().toList()..sort();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSearchField(),
                      const SizedBox(height: 16),
                      _buildFilterChips(kelompokOptions),
                    ],
                  ),
                ),
              ),
              filteredMembers.isEmpty
                  ? const SliverFillRemaining(
                      child: Center(
                        child: Text(
                          "Data tidak ditemukan",
                          style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 16),
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildMemberCard(filteredMembers[index]),
                          childCount: filteredMembers.length,
                        ),
                      ),
                    ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Form tambah manual
        },
        backgroundColor: const Color(0xFF4F46E5),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      elevation: 0,
      pinned: true,
      stretch: true,
      backgroundColor: const Color(0xFF4F46E5),
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: false,
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: const Text(
          "Data Sensus",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: -0.5,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
                ),
              ),
            ),
            Positioned(
              right: -50,
              top: -20,
              child: Icon(
                Icons.people_alt_rounded,
                size: 200,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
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
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          hintText: "Cari nama atau alias...",
          hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6366F1), size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = "");
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterChips(List<String> kelompokOptions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_currentUser?.status != 3 && _currentUser?.status != 5)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildChip(
                  label: "Semua Kelompok",
                  isSelected: _selectedKelompok == null,
                  onSelected: (_) => setState(() => _selectedKelompok = null),
                ),
                ...kelompokOptions.map((k) => _buildChip(
                  label: k,
                  isSelected: _selectedKelompok == k,
                  onSelected: (_) => setState(() => _selectedKelompok = k),
                )),
              ],
            ),
          ),
        if (_currentUser?.status != 3 && _currentUser?.status != 5)
          const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildChip(
                label: "Semua Status",
                isSelected: _selectedStatus == null,
                onSelected: (_) => setState(() => _selectedStatus = null),
                color: const Color(0xFF6B7280),
              ),
              _buildChip(label: "Aktif", isSelected: _selectedStatus == "Aktif", onSelected: (_) => setState(() => _selectedStatus = "Aktif"), color: const Color(0xFF10B981)),
              _buildChip(label: "Duafa", isSelected: _selectedStatus == "Duafa", onSelected: (_) => setState(() => _selectedStatus = "Duafa"), color: const Color(0xFFF59E0B)),
              _buildChip(label: "Binaan", isSelected: _selectedStatus == "Binaan", onSelected: (_) => setState(() => _selectedStatus = "Binaan"), color: const Color(0xFF8B5CF6)),
              _buildChip(label: "Menikah", isSelected: _selectedStatus == "Menikah", onSelected: (_) => setState(() => _selectedStatus = "Menikah"), color: const Color(0xFF3B82F6)),
              _buildChip(label: "Janda", isSelected: _selectedStatus == "Janda", onSelected: (_) => setState(() => _selectedStatus = "Janda"), color: const Color(0xFFEC4899)),
              _buildChip(label: "Duda", isSelected: _selectedStatus == "Duda", onSelected: (_) => setState(() => _selectedStatus = "Duda"), color: const Color(0xFF6366F1)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChip({required String label, required bool isSelected, required Function(bool) onSelected, Color color = const Color(0xFF6366F1)}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: onSelected,
        backgroundColor: Colors.white,
        selectedColor: color.withOpacity(0.15),
        checkmarkColor: color,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? color : const Color(0xFF6B7280),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isSelected ? color.withOpacity(0.5) : const Color(0xFFE5E7EB),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }

  Widget _buildMemberCard(Sensus member) {
    Color statusColor = const Color(0xFF6B7280);
    String typeLabel = "Anggota";
    
    if (member.isEducate) {
      statusColor = const Color(0xFF8B5CF6);
      typeLabel = "Binaan";
    } else if (member.isDuafa) {
      statusColor = const Color(0xFFF59E0B);
      typeLabel = "Duafa";
    } else if (member.isActive) {
      statusColor = const Color(0xFF10B981);
      typeLabel = "Aktif";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          // TODO: Navigasi ke detail
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: (member.gender == 'Laki - Laki' ? const Color(0xFF3B82F6) : const Color(0xFFEC4899)).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    member.name[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: member.gender == 'Laki - Laki' ? const Color(0xFF3B82F6) : const Color(0xFFEC4899),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            member.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F2937),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _buildStatusBadge(typeLabel, statusColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Kelompok: ${member.kelompok}",
                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          "ID Keluarga: ${member.familyId}",
                          style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                        ),
                        const SizedBox(width: 12),
                        if (member.marriageStatus != "Belum Menikah")
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              member.marriageStatus,
                              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFD1D5DB)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
