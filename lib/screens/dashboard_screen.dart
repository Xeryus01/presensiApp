import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'absen_map_screen.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'activity_screen.dart';
import 'permission_screen.dart';
import 'general_map_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseService _dbService = DatabaseService();
  final AuthService _authService = AuthService();
  
  UserModel? _userModel;
  String _jamMasuk = "--:--";
  String _jamPulang = "--:--";
  
  late StreamSubscription<DocumentSnapshot> _attendanceSubscription;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _subscribeToAttendance();
  }

  @override
  void dispose() {
    _attendanceSubscription.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        final customUID = await _dbService.getCustomUID();
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(customUID)
            .get();
        
        if (userDoc.exists && mounted) {
          final user = UserModel.fromMap(
            userDoc.data() as Map<String, dynamic>,
            customUID,
          );
          setState(() {
            _userModel = user;
          });
          debugPrint('User loaded: ${user.nama} - ${user.role.displayName}');
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  void _subscribeToAttendance() {
    try {
      _attendanceSubscription = _dbService.getTodayAttendanceStream().listen(
        (snapshot) {
          if (snapshot.exists && mounted) {
            final data = snapshot.data() as Map<String, dynamic>;
            setState(() {
              _jamMasuk = data['check_in'] ?? "--:--";
              _jamPulang = data['check_out'] ?? "--:--";
            });
          }
        },
        onError: (error) {
          debugPrint('Error in attendance stream: $error');
        },
      );
    } catch (e) {
      debugPrint('Error subscribing to attendance: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: ListView(
          children: [
            // --- HEADER SECTION ---
            _buildHeader(),
            
            // --- ATTENDANCE STATUS CARD ---
            _buildAttendanceCard(),
            
            // --- ROLE-BASED MENU GRID ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Menu',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuGrid(),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // --- PROFILE ROW ---
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (c) => const ProfileScreen()),
                ),
                child: Hero(
                  tag: 'profile_avatar',
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    backgroundImage: _userModel?.fotoProfil != null
                        ? NetworkImage(_userModel!.fotoProfil!)
                        : null,
                    child: _userModel?.fotoProfil == null
                        ? Icon(
                            Icons.person,
                            size: 28,
                            color: Colors.blue.shade700,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _userModel?.nama ?? "Memuat...",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _userModel?.email ?? "",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getRoleColor(),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _userModel?.role.displayName ?? "User",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showLogoutDialog(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Absensi Hari Ini',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildTimeBox(
                    label: 'Kehadiran',
                    time: _jamMasuk,
                    icon: Icons.login,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTimeBox(
                    label: 'Pulang',
                    time: _jamPulang,
                    icon: Icons.logout,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeBox({
    required String label,
    required String time,
    required IconData icon,
    required Color color,
  }) {
    final isActive = time != "--:--";
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? color : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            time,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuGrid() {
    final isPimpinan = _userModel?.role == UserRole.pimpinan;
    final isAdmin = _userModel?.role == UserRole.admin;
    
    List<Map<String, dynamic>> menuItems = [
      {
        'title': 'Kehadiran',
        'icon': Icons.login,
        'color': const Color(0xFF4CAF50),
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => const AbsenMapScreen(isCheckIn: true),
          ),
        ),
      },
      {
        'title': 'Pulang',
        'icon': Icons.logout,
        'color': const Color(0xFFF44336),
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => const AbsenMapScreen(isCheckIn: false),
          ),
        ),
      },
      {
        'title': 'Riwayat',
        'icon': Icons.history,
        'color': const Color(0xFF009688),
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => const HistoryScreen()),
        ),
      },
      {
        'title': 'Kegiatan',
        'icon': Icons.assignment,
        'color': const Color(0xFFFF9800),
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => const ActivityScreen()),
        ),
      },
      {
        'title': 'Izin',
        'icon': Icons.calendar_today,
        'color': const Color(0xFF9C27B0),
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => const PermissionScreen()),
        ),
      },
      if (!isPimpinan && !isAdmin)
        {
          'title': 'Peta',
          'icon': Icons.map,
          'color': const Color(0xFF3F51B5),
          'onTap': () => Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => const GeneralMapScreen()),
          ),
        },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.95,
      ),
      itemCount: menuItems.length,
      itemBuilder: (context, index) {
        final item = menuItems[index];
        return _buildMenuCard(
          title: item['title'],
          icon: item['icon'],
          color: item['color'],
          onTap: item['onTap'],
        );
      },
    );
  }

  Widget _buildMenuCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getRoleColor() {
    switch (_userModel?.role) {
      case UserRole.pimpinan:
        return Colors.amber.shade600;
      case UserRole.admin:
        return Colors.deepPurple.shade600;
      default:
        return Colors.blue.shade600;
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah Anda yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _authService.logout();
              if (mounted) {
                Navigator.popUntil(context, (route) => route.isFirst);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}