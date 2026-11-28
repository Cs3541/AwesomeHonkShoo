import 'package:awesome_honk_shoo_app/models/account_info.dart';
import 'package:flutter/material.dart';
import '../presenters/auth_presenter.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthPresenter _presenter = AuthPresenter();
  late Future<AccountInfo?> _accountInfoFuture;

  void initState() {
    super.initState();
    _accountInfoFuture = _presenter.getAccountInfo();
  }

  void _refreshProfile() {
    setState(() {
      _accountInfoFuture = _presenter.getAccountInfo();
    });
  }

  void _logout() async {
    final navigator = Navigator.of(context);
    await _presenter.logout();
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _showEditDialog(AccountInfo? currentInfo) async{
    final nameController = TextEditingController(text: currentInfo?.name ?? '');
    DateTime birthday = currentInfo?.birthday ?? DateTime(2000);
    TimeOfDay sleepStart =
        currentInfo?.sleepStart ?? const TimeOfDay(hour: 22, minute: 0);
    TimeOfDay sleepEnd =
        currentInfo?.sleepEnd ?? const TimeOfDay(hour: 7, minute: 0);

        final updatedInfo = await showDialog<AccountInfo>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final ready = nameController.text.trim().isNotEmpty;

            return AlertDialog(
              title: const Text('Edit Profile'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Name'),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Birthday'),
                      subtitle: Text(
                          '${birthday.month}/${birthday.day}/${birthday.year}'),
                      trailing: const Icon(Icons.calendar_today, size: 18),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: birthday,
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => birthday = picked);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bedtime'),
                      subtitle: Text(sleepStart.format(context)),
                      trailing: const Icon(Icons.access_time, size: 18),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: sleepStart,
                        );
                        if (picked != null) {
                          setDialogState(() => sleepStart = picked);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Wake time'),
                      subtitle: Text(sleepEnd.format(context)),
                      trailing: const Icon(Icons.access_time, size: 18),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: sleepEnd,
                        );
                        if (picked != null) {
                          setDialogState(() => sleepEnd = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: ready
                      ? () => Navigator.pop(
                            dialogContext,
                            AccountInfo(
                              name: nameController.text.trim(),
                              birthday: birthday,
                              sleepStart: sleepStart,
                              sleepEnd: sleepEnd,
                            ),
                          )
                      : null,
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (updatedInfo == null || !mounted) return;

    final error = await _presenter.updateAccountInfo(updatedInfo);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      _refreshProfile();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated!')),
      );
    }
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: onTap != null ? const Icon(Icons.edit, size: 18) : null,
        onTap: onTap
      ),
    );
  }

  @override
   Widget build(BuildContext context) {
    final email = _presenter.getCurrentUserEmail() ?? 'Unknown User';

    return FutureBuilder<AccountInfo?>(
      future: _accountInfoFuture,
      builder: (context, snapshot) {
        final info = snapshot.data;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.blue,
            automaticallyImplyLeading: true,
            title: const Row(
              children: [
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              if (snapshot.connectionState != ConnectionState.waiting)
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.white),
                  tooltip: 'Edit Profile',
                  onPressed: () => _showEditDialog(info),
                ),
            ],
          ),
          body: snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.blue,
                        child:
                            Icon(Icons.person, size: 50, color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      _buildInfoCard(
                        icon: Icons.person_outline,
                        title: 'Name',
                        subtitle: info?.name.isNotEmpty == true
                            ? info!.name
                            : 'Not set',
                        onTap: () => _showEditDialog(info),
                      ),
                      _buildInfoCard(
                        icon: Icons.email,
                        title: 'Email',
                        subtitle: email,
                      ),
                      _buildInfoCard(
                        icon: Icons.cake_outlined,
                        title: 'Birthday',
                        subtitle: info != null
                            ? '${info.birthday.month}/${info.birthday.day}/${info.birthday.year}'
                            : 'Not set',
                        onTap: () => _showEditDialog(info),
                      ),
                      _buildInfoCard(
                        icon: Icons.bedtime_outlined,
                        title: 'Bedtime',
                        subtitle: info != null
                            ? info.sleepStart.format(context)
                            : 'Not set',
                        onTap: () => _showEditDialog(info),
                      ),
                      _buildInfoCard(
                        icon: Icons.wb_sunny_outlined,
                        title: 'Wake time',
                        subtitle: info != null
                            ? info.sleepEnd.format(context)
                            : 'Not set',
                        onTap: () => _showEditDialog(info),
                      ),
                      const SizedBox(height: 28),
                      ElevatedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Logout'),
                        style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}