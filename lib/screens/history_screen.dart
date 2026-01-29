import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DatabaseService _dbService = DatabaseService();
  final AuthService _authService = AuthService();
  
  // Local cache for data
  List<QueryDocumentSnapshot> _attendanceData = [];
  List<QueryDocumentSnapshot> _activityData = [];
  List<QueryDocumentSnapshot> _permissionData = [];
  List<QueryDocumentSnapshot> _allPermissionData = [];
  Map<String, dynamic> _recapData = {};
  
  UserModel? _currentUser;
  late int _tabCount = 3;  // Default to 3 tabs (pegawai)
  
  // Stream subscriptions
  late StreamSubscription<List<QueryDocumentSnapshot>> _attendanceSubscription;
  late StreamSubscription<List<QueryDocumentSnapshot>> _activitySubscription;
  late StreamSubscription<List<QueryDocumentSnapshot>> _permissionSubscription;
  late StreamSubscription<List<QueryDocumentSnapshot>> _allPermissionSubscription;
  late StreamSubscription<Map<String, dynamic>> _recapSubscription;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _subscribeToStreams();
  }

  @override
  void dispose() {
    // Cancel all subscriptions
    _attendanceSubscription.cancel();
    _activitySubscription.cancel();
    _permissionSubscription.cancel();
    _allPermissionSubscription.cancel();
    _recapSubscription.cancel();
    super.dispose();
  }

  void _subscribeToStreams() {
    try {
      // Subscribe to attendance stream and cache data
      _attendanceSubscription = _dbService.getAttendanceHistory().listen(
        (data) {
          if (mounted) {
            setState(() {
              _attendanceData = data;
            });
          }
        },
        onError: (error) {
          debugPrint('Error in attendance stream: $error');
        },
      );

      // Subscribe to activity stream and cache data
      _activitySubscription = _dbService.getActivityHistory().listen(
        (data) {
          if (mounted) {
            setState(() {
              _activityData = data;
            });
          }
        },
        onError: (error) {
          debugPrint('Error in activity stream: $error');
        },
      );

      // Subscribe to permission stream and cache data
      _permissionSubscription = _dbService.getPermissionHistory().listen(
        (data) {
          if (mounted) {
            setState(() {
              _permissionData = data;
            });
          }
        },
        onError: (error) {
          debugPrint('Error in permission stream: $error');
        },
      );

      // Subscribe to all permissions stream (for pimpinan recap izin) and cache data
      _allPermissionSubscription = _dbService.getAllPermissionsForApproval().listen(
        (data) {
          if (mounted) {
            setState(() {
              _allPermissionData = data;
            });
          }
        },
        onError: (error) {
          debugPrint('Error in all permissions stream: $error');
        },
      );

      // Subscribe to employee recap stream and cache data
      _recapSubscription = _dbService.getEmployeeRecapStreamByOffice().listen(
        (data) {
          if (mounted) {
            setState(() {
              _recapData = data;
            });
          }
        },
        onError: (error) {
          debugPrint('Error in recap stream: $error');
        },
      );
    } catch (e) {
      debugPrint('Error subscribing to streams: $e');
    }
  }

  Future<void> _loadCurrentUser() async {
    try {
      final firebaseUser = _authService.currentUser;
      if (firebaseUser != null) {
        final customUID = await _dbService.getCustomUID();
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(customUID)
            .get();
        if (userDoc.exists) {
          setState(() {
            _currentUser = UserModel.fromMap(
                userDoc.data() as Map<String, dynamic>, customUID);
            _tabCount = _currentUser?.role == UserRole.pimpinan ? 4 : 3;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading current user: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPimpinan = _currentUser?.role == UserRole.pimpinan;
    
    return DefaultTabController(
      length: _tabCount,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Riwayat & Laporan"),
          bottom: TabBar(
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue,
            tabs: [
              const Tab(icon: Icon(Icons.access_time), text: "Absensi"),
              const Tab(icon: Icon(Icons.work_history), text: "Kegiatan"),
              const Tab(icon: Icon(Icons.mail), text: "Izin"),
              if (isPimpinan)
                const Tab(icon: Icon(Icons.people), text: "Recap"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDataList(
              data: _attendanceData,
              itemBuilder: (data) => _buildAttendanceItem(data),
              emptyMessage: "Belum ada riwayat absensi.",
            ),
            _buildDataList(
              data: _activityData,
              itemBuilder: (data) => _buildActivityItem(data),
              emptyMessage: "Belum ada laporan kegiatan.",
            ),
            if (isPimpinan)
              _buildDataList(
                data: _allPermissionData,
                itemBuilder: (data) => _buildPermissionItemForApproval(data),
                emptyMessage: "Belum ada pengajuan izin.",
              )
            else
              _buildDataList(
                data: _permissionData,
                itemBuilder: (data) => _buildPermissionItem(data),
                emptyMessage: "Belum ada pengajuan izin.",
              ),
            if (isPimpinan)
              _buildEmployeeRecap(),
          ],
        ),
      ),
    );
  }

  Widget _buildDataList({
    required List<QueryDocumentSnapshot> data,
    required Widget Function(Map<String, dynamic>) itemBuilder,
    required String emptyMessage,
  }) {
    if (data.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.folder_off, size: 50, color: Colors.grey),
            const SizedBox(height: 10),
            Text(emptyMessage, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: data.length,
      padding: const EdgeInsets.all(10),
      itemBuilder: (context, index) {
        var doc = data[index];
        Map<String, dynamic> docData = doc.data() as Map<String, dynamic>;
        // Add doc ID for approval operations
        docData['doc_id'] = doc.id;
        return itemBuilder(docData);
      },
    );
  }

  Widget _buildAttendanceItem(Map<String, dynamic> data) {
    String dateStr = data['date'] ?? '-';
    try {
      DateTime dt = DateTime.parse(dateStr);
      dateStr = DateFormat('yyyy-MM-dd').format(dt);
    } catch (e) {
      /* ignore */
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.blue[50], shape: BoxShape.circle),
          child: const Icon(Icons.fingerprint, color: Colors.blue),
        ),
        title: Text(dateStr, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Row(
          children: [
            Icon(Icons.login, size: 14, color: Colors.green[700]),
            const SizedBox(width: 4),
            Text(data['check_in'] ?? '--:--'),
            const SizedBox(width: 15),
            Icon(Icons.logout, size: 14, color: Colors.red[700]),
            const SizedBox(width: 4),
            Text(data['check_out'] ?? '--:--'),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.green[100],
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            data['status'] ?? 'Hadir',
            style: TextStyle(fontSize: 12, color: Colors.green[800], fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> data) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(data['date'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text(data['time'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 5),
            Text(data['title'] ?? 'Tanpa Judul', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Text(data['description'] ?? '-', style: TextStyle(color: Colors.grey[800])),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionItem(Map<String, dynamic> data) {
    Color statusColor = Colors.orange;
    Color statusBgColor = Colors.orange[100]!;
    IconData statusIcon = Icons.schedule;
    
    if (data['status'] == 'Disetujui') {
      statusColor = Colors.green;
      statusBgColor = Colors.green[100]!;
      statusIcon = Icons.check_circle;
    } else if (data['status'] == 'Ditolak') {
      statusColor = Colors.red;
      statusBgColor = Colors.red[100]!;
      statusIcon = Icons.cancel;
    }

    final typeIcons = {
      'Sakit': Icons.local_hospital,
      'Cuti': Icons.beach_access,
      'Dinas Luar': Icons.business_center,
    };

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Type dan Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      typeIcons[data['type']] ?? Icons.assignment_ind,
                      color: Colors.blue.shade600,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      data['type'] ?? 'Izin',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        data['status'] ?? 'Proses',
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Tanggal
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  "${data['start_date'] ?? '-'} s/d ${data['end_date'] ?? '-'}",
                  style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Alasan
            Row(
              children: [
                Icon(Icons.description, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    data['reason'] ?? 'Tidak ada alasan',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionItemForApproval(Map<String, dynamic> data) {
    final typeIcons = {
      'Sakit': Icons.local_hospital,
      'Cuti': Icons.beach_access,
      'Dinas Luar': Icons.business_center,
    };

    // Safe null checks
    final type = data['type'] ?? 'Izin';
    final nama = data['nama_pegawai'] ?? data['nama'] ?? 'Pegawai';
    final startDate = data['start_date'] ?? '-';
    final endDate = data['end_date'] ?? '-';
    final reason = data['reason'] ?? 'Tidak ada alasan';
    final status = data['status'] ?? 'Menunggu Persetujuan';
    final isPending = status == 'Menunggu Persetujuan';

    // Status colors
    Color statusColor = Colors.orange;
    Color statusBgColor = Colors.orange[100]!;
    IconData statusIcon = Icons.schedule;
    
    if (status == 'Disetujui') {
      statusColor = Colors.green;
      statusBgColor = Colors.green[100]!;
      statusIcon = Icons.check_circle;
    } else if (status == 'Ditolak') {
      statusColor = Colors.red;
      statusBgColor = Colors.red[100]!;
      statusIcon = Icons.cancel;
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: isPending ? 3 : 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Type, Applicant, dan Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        typeIcons[type] ?? Icons.assignment_ind,
                        color: Colors.blue.shade600,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              nama,
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Tanggal
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "$startDate s/d $endDate",
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Alasan
            Row(
              children: [
                Icon(Icons.description, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    reason,
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            // Show notes/reason jika sudah diproses
            if (!isPending) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (status == 'Disetujui' && data['approval_notes'] != null && (data['approval_notes'] as String).isNotEmpty) ...[
                      Text(
                        'Catatan Persetujuan:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['approval_notes'],
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                        ),
                      ),
                    ] else if (status == 'Ditolak' && data['rejection_reason'] != null) ...[
                      Text(
                        'Alasan Penolakan:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['rejection_reason'],
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            // Action Buttons - hanya tampil jika pending
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showApprovalDialog(data),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Setujui'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showRejectionDialog(data),
                      icon: const Icon(Icons.cancel),
                      label: const Text('Tolak'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showApprovalDialog(Map<String, dynamic> data) {
    final notesController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Setujui Pengajuan Izin'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tipe: ${data['type'] ?? 'Izin'}'),
              const SizedBox(height: 8),
              Text('Tanggal: ${data['start_date'] ?? '-'} s/d ${data['end_date'] ?? '-'}'),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Catatan Persetujuan (Opsional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _dbService.approvePermission(
                  data['doc_id'] ?? '',
                  notesController.text,
                );
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Izin telah disetujui')),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
  }

  void _showRejectionDialog(Map<String, dynamic> data) {
    final reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tolak Pengajuan Izin'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tipe: ${data['type']}'),
              const SizedBox(height: 8),
              Text('Tanggal: ${data['start_date']} s/d ${data['end_date']}'),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Alasan Penolakan',
                  border: OutlineInputBorder(),
                  hintText: 'Jelaskan alasan penolakan...',
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alasan penolakan harus diisi')),
                );
                return;
              }
              
              try {
                await _dbService.rejectPermission(
                  data['doc_id'] ?? '',
                  reasonController.text,
                );
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Izin telah ditolak')),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeRecap() {
    final recap = _recapData;
    final employees = (recap['employees'] as List<dynamic>?) ?? [];

    if (employees.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.folder_off, size: 50, color: Colors.grey),
            const SizedBox(height: 10),
            const Text('Tidak ada data pegawai', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Summary Card
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Ringkasan Hari Ini',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          '${recap['total_employees'] ?? 0}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        const Text('Total Pegawai'),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '${recap['checked_in_today'] ?? 0}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const Text('Sudah Absen'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Employee List
        Text(
          'Detail Pegawai',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...employees.map((employee) {
          final emp = employee as Map<String, dynamic>;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              emp['nama'] ?? 'N/A',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              emp['email'] ?? 'N/A',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: emp['checked_in']
                              ? Colors.green[100]
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          emp['attendance_status'] ?? 'Belum Absen',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: emp['checked_in']
                                ? Colors.green[700]
                                : Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.login,
                                size: 14, color: Colors.green[700]),
                            const SizedBox(width: 4),
                            Text(
                              emp['check_in_time'] ?? '--:--',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.logout,
                                size: 14, color: Colors.red[700]),
                            const SizedBox(width: 4),
                            Text(
                              emp['check_out_time'] ?? '--:--',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (emp['pending_permissions'] > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${emp['pending_permissions']} izin',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.orange[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ],
    );
  }
}