import 'package:awesome_honk_shoo_app/views/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:awesome_honk_shoo_app/views/caffeine_log_screen.dart';
import '../presenters/sleep_log_presenter.dart';
import '../presenters/nap_log_presenter.dart';
import 'package:audioplayers/audioplayers.dart';

class HomeScreen extends StatefulWidget {
  final bool isSleeping;
  final ValueChanged<bool> onSleepStatusChanged;
  final bool isNapping;
  final ValueChanged<bool> onNapStatusChanged;
  const HomeScreen({super.key,
    required this.isSleeping,
    required this.onSleepStatusChanged,
    required this.isNapping,
    required this.onNapStatusChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SleepLogPresenter _sleepPresenter =
      SleepLogPresenter();
  final NapLogPresenter _napPresenter =
    NapLogPresenter();

  final AudioPlayer _audioPlayer = AudioPlayer();
    String? _currentSound;

  Future<void> _toggleSleepStatus() async {
    if (!widget.isSleeping) {
      try {
        await _sleepPresenter.startSleep();

        if (!mounted) return;

        widget.onSleepStatusChanged(true);
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not start sleep session: $e'),
          ),
        );
      }
    } else {
      // User is ending the sleep session
      try {
        await _sleepPresenter.endSleep();
        await _audioPlayer.stop();

        if (!mounted) return;

        widget.onSleepStatusChanged(false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sleep session saved'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save sleep session: $e'),
          ),
        );
      }
    }
  }
    Future<void> _toggleNapStatus() async {
      if (!widget.isNapping) {
        _napPresenter.startNap();

        widget.onNapStatusChanged(true);
      } else {
        try {
          await _napPresenter.endNap();

          if (!mounted) return;

          widget.onNapStatusChanged(false);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nap session saved'),
            ),
          );
        } catch (e) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not save nap session: $e'),
            ),
          );
        }
      }
    }

  Future<void> _addJournalNote() async {
    final controller = TextEditingController();

    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sleep Journal'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Dreams, thoughts, interruptions...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (note == null || note.isEmpty) return;

    try {
      await _sleepPresenter.saveJournalNote(note);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Journal note saved'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save journal note: $e'),
        ),
      );
    }
  }

  Future<void> _playSound(String file) async {
    await _audioPlayer.stop();

    await _audioPlayer.setReleaseMode(ReleaseMode.loop,
      );

    await _audioPlayer.play(
      AssetSource('audio/$file'),
    );

    if (!mounted) return;

    setState(() {
      _currentSound = file;
    });
  }

  Future<void> _pauseSound() async {
    await _audioPlayer.pause();
  }

  Future<void> _resumeSound() async {
    await _audioPlayer.resume();
  }

  void _showSleepMusic() {
    showDialog(
      context: context,
      builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Sleep Music'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_currentSound != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Playing: ${_currentSound!.replaceAll('.mp3', '')}',
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.water_drop),
                title: const Text('Rain'),
                onTap: () => _playSound('rain.mp3'),
              ),

              ListTile(
                leading: const Icon(Icons.waves),
                title: const Text('Ocean'),
                onTap: () => _playSound('ocean.mp3'),
              ),

              ListTile(
                leading: const Icon(Icons.graphic_eq),
                title: const Text('White Noise'),
                onTap: () => _playSound('white_noise.mp3'),
              ),

              ListTile(
                leading: const Icon(Icons.pause),
                title: const Text('Pause'),
                onTap: _pauseSound,
              ),

              ListTile(
                leading: const Icon(Icons.play_arrow),
                title: const Text('Resume'),
                onTap: _resumeSound,
            ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.isSleeping||widget.isNapping ? const Color(0xFF151326) : Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56.0),
        child: AppBar(
          backgroundColor:
            widget.isSleeping || widget.isNapping
                  ? const Color.fromARGB(255, 34, 32, 57) : Colors.blueAccent,
          automaticallyImplyLeading: false, // Removes default back button
          title: Row(
            children: [
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Awesome HonkShoo',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProfileScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.account_circle), color: Colors.white,
              )
            ],
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Current Sleep Status:',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: widget.isSleeping || widget.isNapping ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 20),

            Text(
              widget.isSleeping ? 'Sleeping' : widget.isNapping ? 'Napping' : 'Awake',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: widget.isSleeping || widget.isNapping ? const Color.fromARGB(255, 33, 40, 243) : Colors.orange,
              ),
            ),
            const SizedBox(height: 30),


            if (widget.isSleeping)...[
              ElevatedButton(
                onPressed: _toggleSleepStatus,
                child: Text('Wake up',),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: _addJournalNote,
                icon: const Icon(Icons.edit_note),
                label: const Text('Add Journal Note'),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: _showSleepMusic,
                icon: const Icon(Icons.music_note),
                label: const Text('Sleep Music'),
              ),

            ] else if (widget.isNapping)...[

              ElevatedButton(
                onPressed: _toggleNapStatus,
                child: const Text('End Nap'),
              ),

            ] else ...[
              // User is awake and not napping

              ElevatedButton(
                onPressed: _toggleSleepStatus,
                child: const Text('Go to Sleep'),
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _toggleNapStatus,
                child: const Text('Start Nap'),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CaffeineLogScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.local_cafe),
                label: const Text('Create Caffeine Log'),
              ),

              const SizedBox(height: 20),

              /*ElevatedButton.icon(
                onPressed: _addJournalNote,
                icon: const Icon(Icons.edit_note),
                label: const Text('Add Journal Note'),
              ),
              */
            ],
          ],
        ),
      ),
    );
  }
}